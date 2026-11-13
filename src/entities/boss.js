// Boss: "The Hollow Warden". A telegraphed, multi-phase fight.
//
// Design: every attack has a clear WINDUP (telegraph) the player can read,
// an ACTIVE window that can hit, and a RECOVERY the player can punish. As HP
// drops, the boss advances phases: patterns get faster and gain new moves.
// The whole FSM is browser-free and unit-testable.
import { AABB } from "../core/aabb.js";
import { clamp, sign, rand, chance } from "../core/math.js";
import { tickDamageTimers } from "../combat/combat.js";
import { Projectile } from "./projectile.js";

export const BState = {
  INTRO: "intro", IDLE: "idle", WINDUP: "windup", LUNGE: "lunge",
  SLAM: "slam", VOLLEY: "volley", RECOVER: "recover", DEAD: "dead",
};

export class Boss {
  constructor(x, y) {
    this.x = x; this.y = y; this.w = 26; this.h = 30;
    this.vx = 0; this.vy = 0;
    this.maxHp = 30; this.hp = 30;
    this.iFrames = 0; this.knockbackX = 0; this.knockbackT = 0;
    this.dead = false;
    this.contactDamage = 1;

    this.state = BState.INTRO;
    this.timer = 1.2;             // intro roar
    this.phase = 1;
    this.facing = -1;
    this.flash = 0;
    this.active = false;          // whether the current attack's hitbox is live
    this.attackBox = null;
    this.onGround = false;
    this._introDone = false;
    this.type = "boss";
  }

  hurtbox() { return new AABB(this.x, this.y, this.w, this.h); }
  onHurt() { this.flash = 0.08; }

  // Phase thresholds (fraction of max HP).
  _phaseFor(hp) {
    const f = hp / this.maxHp;
    if (f <= 0.33) return 3;
    if (f <= 0.66) return 2;
    return 1;
  }

  update(dt, world) {
    if (this.dead) { this.state = BState.DEAD; return; }
    tickDamageTimers(this, dt);
    if (this.flash > 0) this.flash -= dt;

    // phase transitions (only forward)
    const ph = this._phaseFor(this.hp);
    if (ph > this.phase) {
      this.phase = ph;
      world.camera?.shake(6, 0.3);
      // brief stagger window on phase change
      this.state = BState.RECOVER;
      this.timer = 0.6;
      this.active = false;
    }

    const p = world.player;
    if (p) this.facing = sign(p.box().cx - this.hurtbox().cx) || this.facing;

    // gravity / floor
    this.vy = Math.min(this.vy + 900 * dt, 600);

    this._fsm(dt, world);

    // integrate with collision
    const b = this.hurtbox();
    const flags = world.map.move(b, this.vx * dt, this.vy * dt);
    this.x = b.x; this.y = b.y;
    if (flags.down) { this.vy = 0; this.onGround = true; } else this.onGround = false;
    if (flags.left || flags.right) this.vx = 0;

    // contact damage when its body touches the player
    if (p && !p.dead && !p.invuln && _ov(this.hurtbox(), p.hurtbox())) {
      p.hurt(this.contactDamage, this.hurtbox().cx, world);
    }
    // active attack hitbox
    if (this.active && this.attackBox && p && !p.dead && !p.invuln && _ov(this.attackBox, p.hurtbox())) {
      p.hurt(1, this.attackBox.cx, world);
    }
  }

  _fsm(dt, world) {
    this.timer -= dt;
    const p = world.player;
    const speedMul = this.phase === 3 ? 1.5 : this.phase === 2 ? 1.2 : 1;

    switch (this.state) {
      case BState.INTRO:
        this.vx = 0;
        if (this.timer <= 0) { this.state = BState.IDLE; this.timer = 0.6; this._introDone = true; }
        break;

      case BState.IDLE: {
        // reposition slowly toward the player, then choose an attack
        this.vx = this.facing * 26 * speedMul;
        if (this.timer <= 0) {
          this._chooseAttack(world);
        }
        break;
      }

      case BState.WINDUP:
        // telegraph: stand still, flash handled in render via this.active=false
        this.vx = 0;
        if (this.timer <= 0) this._beginChosen(world);
        break;

      case BState.LUNGE:
        // dash across the arena; hitbox is the body front
        this.vx = this.facing * 230 * speedMul;
        this.attackBox = this._frontBox(10);
        this.active = true;
        if (this.timer <= 0) { this.active = false; this.state = BState.RECOVER; this.timer = 0.5 / speedMul; }
        break;

      case BState.SLAM:
        // jump then crash down; shockwave on land
        if (!this._slammed) {
          this.vy = -260; this._slammed = true; this.active = false;
        } else if (this.onGround && this.vy >= 0 && this.timer < 0.5) {
          // landed
          if (!this._shock) {
            this._shock = true;
            world.camera?.shake(7, 0.3);
            this._spawnShock(world);
          }
          this.vx = 0;
          if (this.timer <= 0) { this.state = BState.RECOVER; this.timer = 0.6 / speedMul; this._slammed = false; this._shock = false; }
        }
        break;

      case BState.VOLLEY:
        // fire a fan of projectiles (phase 2+)
        this.vx = 0;
        if (!this._fired) {
          this._fired = true;
          this._spawnVolley(world);
        }
        if (this.timer <= 0) { this.state = BState.RECOVER; this.timer = 0.5 / speedMul; this._fired = false; }
        break;

      case BState.RECOVER:
        this.vx = 0; this.active = false;
        if (this.timer <= 0) { this.state = BState.IDLE; this.timer = rand(0.4, 0.9) / speedMul; }
        break;
    }
  }

  _chooseAttack(world) {
    // Weighted choice by phase; always telegraph via WINDUP first.
    const roll = Math.random();
    let next;
    if (this.phase === 1) {
      next = roll < 0.6 ? BState.LUNGE : BState.SLAM;
    } else if (this.phase === 2) {
      next = roll < 0.4 ? BState.LUNGE : roll < 0.75 ? BState.SLAM : BState.VOLLEY;
    } else {
      next = roll < 0.4 ? BState.LUNGE : roll < 0.7 ? BState.VOLLEY : BState.SLAM;
    }
    this._chosen = next;
    this.state = BState.WINDUP;
    this.timer = (this.phase === 3 ? 0.28 : 0.45);   // shorter telegraph when enraged
    this.active = false;
  }

  _beginChosen(world) {
    const speedMul = this.phase === 3 ? 1.5 : this.phase === 2 ? 1.2 : 1;
    this.state = this._chosen;
    this._slammed = false; this._shock = false; this._fired = false;
    if (this._chosen === BState.LUNGE) this.timer = 0.45 / speedMul;
    else if (this._chosen === BState.SLAM) this.timer = 1.1;
    else if (this._chosen === BState.VOLLEY) this.timer = 0.5;
  }

  _frontBox(reach) {
    const b = this.hurtbox();
    if (this.facing >= 0) return new AABB(b.right, b.top + 6, reach, b.h - 10);
    return new AABB(b.left - reach, b.top + 6, reach, b.h - 10);
  }

  _spawnShock(world) {
    // two ground shock projectiles traveling outward
    const b = this.hurtbox();
    const y = b.bottom - 6;
    world.spawnProjectile?.(new Projectile(b.cx, y, -160, 0, { r: 5, color: "#f0a66b", life: 2.4 }));
    world.spawnProjectile?.(new Projectile(b.cx, y, 160, 0, { r: 5, color: "#f0a66b", life: 2.4 }));
  }

  _spawnVolley(world) {
    const b = this.hurtbox();
    const n = this.phase === 3 ? 6 : 4;
    for (let i = 0; i < n; i++) {
      const ang = Math.PI + (i / (n - 1) - 0.5) * 1.4; // fan toward player side-ish
      const dir = this.facing;
      const a = dir >= 0 ? -(i / (n - 1) - 0.5) * 1.4 : ang;
      const speed = 120;
      world.spawnProjectile?.(new Projectile(b.cx, b.cy, Math.cos(a) * speed * dir, Math.sin(a) * speed,
        { r: 4, color: "#c86bf0", life: 3 }));
    }
  }

  render(ctx, cam) {
    const x = Math.round(this.x - cam.x), y = Math.round(this.y - cam.y);
    // body
    const base = this.phase === 3 ? "#e36bf0" : this.phase === 2 ? "#c86bf0" : "#9d6bf0";
    ctx.fillStyle = this.flash > 0 ? "#ffffff" : base;
    ctx.fillRect(x, y, this.w, this.h);
    // telegraph flash during windup
    if (this.state === BState.WINDUP) {
      ctx.fillStyle = "rgba(255,180,80," + (0.4 + 0.3 * Math.sin(performance_now() * 0.03)) + ")";
      ctx.fillRect(x - 2, y - 2, this.w + 4, this.h + 4);
    }
    // eyes
    ctx.fillStyle = "#1a0820";
    const ex = this.facing > 0 ? x + this.w - 8 : x + 4;
    ctx.fillRect(ex, y + 8, 3, 3); ctx.fillRect(ex + (this.facing > 0 ? -5 : 5), y + 8, 3, 3);
    // active attack hitbox hint
    if (this.active && this.attackBox) {
      ctx.fillStyle = "rgba(255,120,80,0.35)";
      ctx.fillRect(Math.round(this.attackBox.x - cam.x), Math.round(this.attackBox.y - cam.y),
        this.attackBox.w, this.attackBox.h);
    }
  }
}

// performance.now guard for non-browser render (never called in tests)
function performance_now() {
  return (typeof performance !== "undefined" ? performance.now() : Date.now());
}

function _ov(a, b) {
  return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
}
