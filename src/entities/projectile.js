// Simple projectile (boss orbs). Pure logic + a draw helper.
import { AABB } from "../core/aabb.js";

export class Projectile {
  constructor(x, y, vx, vy, opts = {}) {
    this.x = x; this.y = y; this.vx = vx; this.vy = vy;
    this.r = opts.r ?? 4;
    this.life = opts.life ?? 4;
    this.damage = opts.damage ?? 1;
    this.color = opts.color ?? "#c86bf0";
    this.dead = false;
    this.gravity = opts.gravity ?? 0;
  }

  hurtbox() { return new AABB(this.x - this.r, this.y - this.r, this.r * 2, this.r * 2); }

  update(dt, map) {
    this.vy += this.gravity * dt;
    this.x += this.vx * dt;
    this.y += this.vy * dt;
    this.life -= dt;
    if (this.life <= 0) this.dead = true;
    // die on solid tiles
    const cx = Math.floor(this.x / 16), cy = Math.floor(this.y / 16);
    if (map && map.isSolid(cx, cy)) this.dead = true;
  }

  render(ctx, cam) {
    ctx.fillStyle = this.color;
    ctx.beginPath();
    ctx.arc(Math.round(this.x - cam.x), Math.round(this.y - cam.y), this.r, 0, Math.PI * 2);
    ctx.fill();
  }
}
