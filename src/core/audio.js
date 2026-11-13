// Procedural sound effects via the Web Audio API — no asset files shipped.
// Safe to import outside a browser; the context is created lazily on first use.
export class Audio {
  constructor() {
    this.ctx = null;
    this.muted = false;
  }

  _ensure() {
    if (this.ctx || typeof window === "undefined") return this.ctx;
    const AC = window.AudioContext || window.webkitAudioContext;
    if (AC) this.ctx = new AC();
    return this.ctx;
  }

  // One-shot oscillator blip with a quick decay envelope.
  blip(freq = 440, dur = 0.08, type = "square", gain = 0.05) {
    const ctx = this._ensure();
    if (!ctx || this.muted) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, t);
    g.gain.setValueAtTime(gain, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    osc.connect(g).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + dur);
  }

  sweep(f0, f1, dur = 0.15, type = "sawtooth", gain = 0.05) {
    const ctx = this._ensure();
    if (!ctx || this.muted) return;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(f0, t);
    osc.frequency.exponentialRampToValueAtTime(Math.max(1, f1), t + dur);
    g.gain.setValueAtTime(gain, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    osc.connect(g).connect(ctx.destination);
    osc.start(t);
    osc.stop(t + dur);
  }

  jump()   { this.sweep(260, 520, 0.12, "square", 0.045); }
  attack() { this.sweep(620, 180, 0.09, "sawtooth", 0.04); }
  hit()    { this.blip(140, 0.12, "square", 0.06); }
  hurt()   { this.sweep(380, 90, 0.22, "sawtooth", 0.06); }
  dash()   { this.sweep(180, 540, 0.14, "triangle", 0.045); }
  heal()   { this.sweep(300, 760, 0.4, "sine", 0.05); }
  bossHit(){ this.blip(90, 0.16, "square", 0.07); }
}
