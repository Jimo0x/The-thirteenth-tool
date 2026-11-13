// Lightweight particle system for hits, dust, dash trails, deaths.
import { rand } from "./math.js";

export class Particles {
  constructor(max = 400) {
    this.list = [];
    this.max = max;
  }

  emit(x, y, opts = {}) {
    const n = opts.count ?? 8;
    for (let i = 0; i < n; i++) {
      if (this.list.length >= this.max) break;
      const ang = opts.angle ?? rand(0, Math.PI * 2);
      const spd = rand(opts.speedMin ?? 30, opts.speedMax ?? 140);
      this.list.push({
        x, y,
        vx: Math.cos(ang) * spd + (opts.vx ?? 0),
        vy: Math.sin(ang) * spd + (opts.vy ?? 0),
        life: rand(opts.lifeMin ?? 0.2, opts.lifeMax ?? 0.5),
        maxLife: 0,
        size: rand(opts.sizeMin ?? 1, opts.sizeMax ?? 3),
        color: opts.color ?? "#fff6c2",
        gravity: opts.gravity ?? 220,
      });
      const p = this.list[this.list.length - 1];
      p.maxLife = p.life;
    }
  }

  update(dt) {
    for (let i = this.list.length - 1; i >= 0; i--) {
      const p = this.list[i];
      p.life -= dt;
      if (p.life <= 0) { this.list.splice(i, 1); continue; }
      p.vy += p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
  }

  render(ctx, cam) {
    for (const p of this.list) {
      ctx.globalAlpha = Math.max(0, p.life / p.maxLife);
      ctx.fillStyle = p.color;
      const s = p.size;
      ctx.fillRect(Math.round(p.x - cam.x - s / 2), Math.round(p.y - cam.y - s / 2), s, s);
    }
    ctx.globalAlpha = 1;
  }
}
