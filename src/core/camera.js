// Smooth follow camera with a dead-zone, look-ahead, screen-shake, and clamping
// to level bounds. Pure logic (no canvas), so it can be reasoned about/tested.
import { clamp, lerp } from "./math.js";
import { VIEW } from "../config.js";

export class Camera {
  constructor(bounds) {
    this.x = 0; this.y = 0;
    this.bounds = bounds || { w: VIEW.w, h: VIEW.h };
    this.shakeT = 0; this.shakeMag = 0;
    this.lookAhead = 0;
  }

  setBounds(w, h) { this.bounds = { w, h }; }

  shake(mag, time) {
    this.shakeMag = Math.max(this.shakeMag, mag);
    this.shakeT = Math.max(this.shakeT, time);
  }

  follow(target, dt, facing = 1) {
    // Look-ahead eases the camera toward the direction the player faces.
    this.lookAhead = lerp(this.lookAhead, facing * 36, 1 - Math.pow(0.001, dt));
    const tx = target.cx + this.lookAhead - VIEW.w / 2;
    const ty = target.cy - VIEW.h / 2 - 8;
    const k = 1 - Math.pow(0.0001, dt);
    this.x = lerp(this.x, tx, k);
    this.y = lerp(this.y, ty, k);
    this.x = clamp(this.x, 0, Math.max(0, this.bounds.w - VIEW.w));
    this.y = clamp(this.y, 0, Math.max(0, this.bounds.h - VIEW.h));
    if (this.shakeT > 0) this.shakeT -= dt;
  }

  // Offset applied at render time (includes shake).
  offset() {
    let sx = 0, sy = 0;
    if (this.shakeT > 0) {
      const m = this.shakeMag * (this.shakeT > 0 ? 1 : 0);
      sx = (Math.random() * 2 - 1) * m;
      sy = (Math.random() * 2 - 1) * m;
    }
    return { x: Math.round(this.x + sx), y: Math.round(this.y + sy) };
  }
}
