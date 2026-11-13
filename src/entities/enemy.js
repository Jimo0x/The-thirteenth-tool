// Enemies: a ground "walker" that patrols and turns at ledges/walls, and a
// "flyer" that bobs and drifts toward the player. Both deal contact damage and
// are damageable via the shared combat helpers. Logic is browser-free.
import { TILE, COLORS } from "../config.js";
import { AABB } from "../core/aabb.js";
import { approach, sign, clamp } from "../core/math.js";
import { tickDamageTimers } from "../combat/combat.js";

export class Walker {
  constructor(x, y) {
    this.x = x; this.y = y; this.w = 14; this.h = 12;
    this.vx = -24; this.vy = 0;
    this.maxHp = 3; this.hp = 3;
    this.iFrames = 0; this.knockbackX = 0; this.knockbackT = 0;
    this.dead = false;
    this.contactDamage = 1;
    this.flash = 0;
    this.type = "walker";
  }
  hurtbox() { return new AABB(this.x, this.y, this.w, this.h); }
  onHurt() { this.flash = 0.12; }

  update(dt, world) {
    if (this.dead) return;
    tickDamageTimers(this, dt);
    if (this.flash > 0) this.flash -= dt;
    const map = world.map;

    // gravity
    this.vy = Math.min(this.vy + 900 * dt, 540);

    // patrol: turn at wall or ledge
    const dir = sign(this.vx) || 1;
    const box = this.hurtbox();
    const aheadWall = map.touchingWall(box, dir);
    const aheadFloor = map.groundBelow(new AABB(this.x + dir * (this.w / 2 + 2), this.y, this.w, this.h), 2);
    if (aheadWall || !aheadFloor) this.vx = -this.vx;

    let vx = this.vx + (this.knockbackT > 0 ? this.knockbackX : 0);
    const b = this.hurtbox();
    const flags = map.move(b, vx * dt, this.vy * dt);
    this.x = b.x; this.y = b.y;
    if (flags.down) this.vy = 0;
    if (flags.left || flags.right) this.vx = Math.abs(this.vx) * (flags.left ? 1 : -1);

    this._contact(world);
  }

  _contact(world) {
    const p = world.player;
    if (p && !p.dead && !p.invuln && this.hurtbox && _overlap(this.hurtbox(), p.hurtbox())) {
      p.hurt(this.contactDamage, this.hurtbox().cx, world);
    }
  }

  render(ctx, cam) {
    ctx.fillStyle = this.flash > 0 ? "#ffffff" : COLORS.enemy;
    const x = Math.round(this.x - cam.x), y = Math.round(this.y - cam.y);
    ctx.fillRect(x, y, this.w, this.h);
    // simple eye
    ctx.fillStyle = "#1a1020";
    const ex = sign(this.vx) > 0 ? x + this.w - 4 : x + 2;
    ctx.fillRect(ex, y + 3, 2, 2);
  }
}

export class Flyer {
  constructor(x, y) {
    this.x = x; this.y = y; this.w = 12; this.h = 10;
    this.homeY = y;
    this.vx = 0; this.vy = 0;
    this.maxHp = 2; this.hp = 2;
    this.iFrames = 0; this.knockbackX = 0; this.knockbackT = 0;
    this.dead = false;
    this.contactDamage = 1;
    this.flash = 0; this.t = Math.random() * 6;
    this.type = "flyer";
  }
  hurtbox() { return new AABB(this.x, this.y, this.w, this.h); }
  onHurt() { this.flash = 0.12; }

  update(dt, world) {
    if (this.dead) return;
    tickDamageTimers(this, dt);
    if (this.flash > 0) this.flash -= dt;
    this.t += dt;
    const p = world.player;
    // drift horizontally toward the player within a range, bob vertically
    const targetVx = p ? clamp((p.box().cx - this.hurtbox().cx), -40, 40) : 0;
    this.vx = approach(this.vx, targetVx, 60 * dt);
    this.x += (this.vx + (this.knockbackT > 0 ? this.knockbackX : 0)) * dt;
    this.y = this.homeY + Math.sin(this.t * 2.2) * 10;
    this._contact(world);
  }

  _contact(world) {
    const p = world.player;
    if (p && !p.dead && !p.invuln && _overlap(this.hurtbox(), p.hurtbox())) {
      p.hurt(this.contactDamage, this.hurtbox().cx, world);
    }
  }

  render(ctx, cam) {
    ctx.fillStyle = this.flash > 0 ? "#ffffff" : "#d98cff";
    const x = Math.round(this.x - cam.x), y = Math.round(this.y - cam.y);
    ctx.fillRect(x, y, this.w, this.h);
    ctx.fillStyle = "#2a1040";
    ctx.fillRect(x + 3, y + 3, 2, 2); ctx.fillRect(x + this.w - 5, y + 3, 2, 2);
  }
}

function _overlap(a, b) {
  return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
}

export function makeEnemy(spec) {
  if (spec.type === "flyer") return new Flyer(spec.x, spec.y);
  return new Walker(spec.x, spec.y);
}
