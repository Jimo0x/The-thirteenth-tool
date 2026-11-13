// The player: nervous platforming + melee combat.
// update(dt, input, world) takes a plain input snapshot and a world providing
// { map, enemies, particles?, audio? }. No browser APIs here, so the whole
// movement/combat state machine is unit-testable in Node.
import { PHYS, COMBAT, TILE } from "../config.js";
import { AABB } from "../core/aabb.js";
import { approach, clamp, sign } from "../core/math.js";
import { resolveHit, tickDamageTimers } from "../combat/combat.js";

export const PState = {
  IDLE: "idle", RUN: "run", JUMP: "jump", FALL: "fall",
  DASH: "dash", WALL: "wall", HURT: "hurt", HEAL: "heal", DEAD: "dead",
};

export class Player {
  constructor(x, y) {
    this.x = x; this.y = y;
    this.w = 10; this.h = 14;
    this.vx = 0; this.vy = 0;
    this.facing = 1;
    this.state = PState.FALL;
    this.onGround = false;

    // timers
    this.coyote = 0;
    this.jumpBuffer = 0;
    this.dashT = 0;
    this.dashCd = 0;
    this.wallStick = 0;
    this.attackT = 0;
    this.attackCd = 0;
    this.healT = 0;
    this.invuln = false;

    // combat
    this.maxHp = COMBAT.playerMaxHp;
    this.hp = this.maxHp;
    this.soul = 0;
    this.iFrames = 0;
    this.knockbackX = 0; this.knockbackT = 0;
    this.dead = false;

    this._attackHitDone = false;
  }

  box() { return new AABB(this.x, this.y, this.w, this.h); }
  hurtbox() { return new AABB(this.x, this.y, this.w, this.h); }

  // Active attack hitbox in front of the player (only meaningful while attacking).
  attackHitbox() {
    const reach = COMBAT.playerAttackReach;
    const wdt = COMBAT.playerAttackWidth;
    const bx = this.box();
    if (this.facing >= 0) return new AABB(bx.right, bx.cy - wdt / 2, reach, wdt);
    return new AABB(bx.left - reach, bx.cy - wdt / 2, reach, wdt);
  }

  get attacking() { return this.attackT > 0; }

  gainSoul(n) { this.soul = clamp(this.soul + n, 0, COMBAT.soulMax); }

  update(dt, input, world) {
    if (this.dead) { this.state = PState.DEAD; return; }
    tickDamageTimers(this, dt);

    // timers down
    this.dashCd = Math.max(0, this.dashCd - dt);
    this.attackCd = Math.max(0, this.attackCd - dt);
    if (this.attackT > 0) this.attackT = Math.max(0, this.attackT - dt);

    const map = world.map;

    // ---------- Attack (independent of movement, like Hollow Knight) ----------
    if (input.attackPressed && this.attackCd <= 0 && this.state !== PState.HEAL) {
      this.attackT = COMBAT.playerAttackTime;
      this.attackCd = COMBAT.playerAttackCooldown;
      this._attackHitDone = false;
      world.audio?.attack();
    }
    if (this.attacking && !this._attackHitDone) {
      this._resolveAttack(world);
    }

    // ---------- Heal (hold down + not moving, costs soul) ----------
    if (this.state !== PState.DASH) this._handleHeal(dt, input, world);

    // ---------- Branch by movement state ----------
    if (this.state === PState.HEAL) {
      // locked in place while healing
      this.vx = 0;
    } else if (this.dashT > 0) {
      this._updateDash(dt);
    } else {
      this._updateNormal(dt, input, map, world);
    }

    // invulnerability reflects this frame's dash/i-frame state
    this.invuln = this.iFrames > 0 || (this.dashT > 0 && this._dashInvuln);

    // ---------- Integrate + collide ----------
    this._integrate(dt, map, world);

    // ---------- Environmental hazards ----------
    if (!this.invuln && map.hazardOverlap(this.box())) {
      this.hurt(1, this.x + (this.facing > 0 ? -20 : 20), world, true);
    }
  }

  _updateNormal(dt, input, map, world) {
    const want = (input.right ? 1 : 0) - (input.left ? 1 : 0);
    if (want !== 0 && this.state !== PState.HURT) this.facing = want;

    // horizontal accel
    const accel = this.onGround ? (want !== 0 ? PHYS.runAccel : PHYS.runDecel) : PHYS.airAccel;
    const targetVx = want * PHYS.runSpeed;
    if (this.knockbackT <= 0) {
      this.vx = approach(this.vx, targetVx, accel * dt);
    }

    // gravity
    this.vy = Math.min(this.vy + PHYS.gravity * dt, PHYS.maxFall);

    // wall slide
    const onWall = !this.onGround &&
      ((input.left && map.touchingWall(this.box(), -1)) ||
       (input.right && map.touchingWall(this.box(), 1)));
    if (onWall && this.vy > 0) {
      this.vy = Math.min(this.vy, PHYS.wallSlideSpeed);
      this.state = PState.WALL;
      this.wallStick = PHYS.wallStickTime;
      this.wallDir = map.touchingWall(this.box(), 1) ? 1 : -1;
    }

    // coyote + buffer bookkeeping
    if (this.onGround) this.coyote = PHYS.coyoteTime;
    else this.coyote = Math.max(0, this.coyote - dt);
    if (input.jumpPressed) this.jumpBuffer = PHYS.jumpBuffer;
    else this.jumpBuffer = Math.max(0, this.jumpBuffer - dt);

    // jump (ground/coyote)
    if (this.jumpBuffer > 0 && (this.onGround || this.coyote > 0)) {
      this.vy = -PHYS.jumpSpeed;
      this.jumpBuffer = 0; this.coyote = 0; this.onGround = false;
      world.audio?.jump();
      world.particles?.emit(this.box().cx, this.box().bottom, { count: 6, color: "#9fb0d0", vy: 40 });
    } else if (this.state === PState.WALL && this.jumpBuffer > 0) {
      // wall jump: push away from wall
      this.vy = -PHYS.wallJumpY;
      this.vx = -this.wallDir * PHYS.wallJumpX;
      this.facing = -this.wallDir;
      this.jumpBuffer = 0; this.state = PState.JUMP;
      world.audio?.jump();
    }

    // variable jump height (cut when released rising)
    if (!input.jumpHeld && this.vy < 0) this.vy *= PHYS.jumpCutMul;

    // dash
    if (input.dashPressed && this.dashCd <= 0) {
      this.dashT = PHYS.dashTime;
      this.dashCd = PHYS.dashCooldown;
      this._dashInvuln = true;
      this.vy = 0;
      this.vx = this.facing * PHYS.dashSpeed;
      this.state = PState.DASH;
      world.audio?.dash();
      return;
    }

    // resolve movement state label
    if (this.state !== PState.WALL) {
      if (!this.onGround) this.state = this.vy < 0 ? PState.JUMP : PState.FALL;
      else this.state = want !== 0 ? PState.RUN : PState.IDLE;
    }
  }

  _updateDash(dt) {
    this.dashT -= dt;
    this.vx = this.facing * PHYS.dashSpeed;
    this.vy = 0;
    if (this.dashT <= 0) {
      this._dashInvuln = false;
      this.vx *= 0.4;
      this.state = PState.FALL;
    }
  }

  _handleHeal(dt, input, world) {
    if (this.state === PState.HEAL) {
      if (!input.down || !this.onGround) { this.state = PState.IDLE; this.healT = 0; return; }
      this.healT += dt;
      if (this.healT >= COMBAT.healTime) {
        this.hp = clamp(this.hp + COMBAT.healAmount, 0, this.maxHp);
        this.soul = clamp(this.soul - COMBAT.healCost, 0, COMBAT.soulMax);
        this.healT = 0;
        this.state = PState.IDLE;
        world.audio?.heal();
        world.particles?.emit(this.box().cx, this.box().cy, { count: 14, color: "#8fe3ff", speedMax: 60, gravity: -30 });
      }
    } else if (this.onGround && input.down && Math.abs(this.vx) < 6 &&
               this.soul >= COMBAT.healCost && this.hp < this.maxHp) {
      this.state = PState.HEAL;
      this.healT = 0;
    }
  }

  _resolveAttack(world) {
    const targets = (world.enemies || []).concat(world.boss ? [world.boss] : []);
    const hits = resolveHit(this.attackHitbox(), targets, {
      damage: COMBAT.playerAttackDamage,
      iFrameTime: 0.12,
      knockback: 60,
      fromX: this.box().cx,
    });
    if (hits.length) {
      this._attackHitDone = true;
      this.gainSoul(COMBAT.soulPerHit);
      // small upward pogo feel is intentionally omitted for brevity
      for (const e of hits) {
        world.particles?.emit(e.hurtbox().cx, e.hurtbox().cy,
          { count: 10, color: "#fff6c2", speedMax: 150 });
        world.audio?.hit();
      }
      world.onHitStop?.(0.05);
    }
  }

  _integrate(dt, map, world) {
    let dx = (this.vx + (this.knockbackT > 0 ? this.knockbackX : 0)) * dt;
    let dy = this.vy * dt;
    const box = this.box();
    const flags = map.move(box, dx, dy, { dropThrough: false });
    this.x = box.x; this.y = box.y;

    if (flags.down) { this.vy = 0; this.onGround = true; }
    else this.onGround = map.groundBelow(this.box(), 1);
    if (flags.up) this.vy = Math.max(this.vy, 0);
    if (flags.left || flags.right) this.vx = 0;
  }

  hurt(amount, fromX, world, isHazard = false) {
    if (this.dead || this.iFrames > 0 || this.invuln) return false;
    this.hp -= amount;
    this.iFrames = COMBAT.hurtIFrames;
    const dir = sign(this.box().cx - fromX) || -this.facing;
    this.knockbackX = dir * COMBAT.knockback;
    this.knockbackT = 0.16;
    this.vy = -140;
    this.state = PState.HURT;
    world?.audio?.hurt();
    world?.camera?.shake(4, 0.2);
    world?.particles?.emit(this.box().cx, this.box().cy, { count: 12, color: "#ff5d73", speedMax: 160 });
    if (this.hp <= 0) { this.hp = 0; this.dead = true; this.state = PState.DEAD; }
    return true;
  }
}
