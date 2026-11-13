// Fixed-timestep game loop with an accumulator, so physics is deterministic
// regardless of display refresh rate. Rendering is interpolation-free (snap)
// for crisp pixel movement. Browser-only (uses requestAnimationFrame).
import { FIXED_DT } from "../config.js";

export class Loop {
  constructor(update, render) {
    this.update = update;     // (dt) => void   fixed step
    this.render = render;     // (alpha) => void
    this.acc = 0;
    this.last = 0;
    this.running = false;
    this._raf = this._raf.bind(this);
    this.maxSteps = 5;        // avoid spiral of death
  }

  start() {
    if (this.running) return;
    this.running = true;
    this.last = performance.now();
    requestAnimationFrame(this._raf);
  }

  stop() { this.running = false; }

  _raf(now) {
    if (!this.running) return;
    let frame = (now - this.last) / 1000;
    this.last = now;
    if (frame > 0.25) frame = 0.25; // clamp big stalls (tab switch)
    this.acc += frame;
    let steps = 0;
    while (this.acc >= FIXED_DT && steps < this.maxSteps) {
      this.update(FIXED_DT);
      this.acc -= FIXED_DT;
      steps++;
    }
    this.render(this.acc / FIXED_DT);
    requestAnimationFrame(this._raf);
  }
}
