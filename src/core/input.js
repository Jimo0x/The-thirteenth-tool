// Keyboard + gamepad input. Browser APIs are only touched inside attach(),
// so this module is safe to import in a non-browser (test) environment.
const KEYMAP = {
  ArrowLeft: "left", KeyA: "left",
  ArrowRight: "right", KeyD: "right",
  ArrowUp: "up", KeyW: "up",
  ArrowDown: "down", KeyS: "down",
  KeyZ: "jump", Space: "jump",
  KeyX: "attack", KeyJ: "attack",
  KeyC: "dash", KeyK: "dash",
  Escape: "pause", Enter: "confirm",
};

export class Input {
  constructor() {
    this.down = new Set();     // actions currently held
    this.pressed = new Set();  // actions that went down this frame
    this.released = new Set();
    this._attached = false;
  }

  attach(target) {
    if (this._attached || typeof window === "undefined") return;
    this._attached = true;
    const el = target || window;
    el.addEventListener("keydown", (e) => {
      const a = KEYMAP[e.code];
      if (!a) return;
      e.preventDefault();
      if (!this.down.has(a)) this.pressed.add(a);
      this.down.add(a);
    });
    el.addEventListener("keyup", (e) => {
      const a = KEYMAP[e.code];
      if (!a) return;
      this.down.delete(a);
      this.released.add(a);
    });
  }

  pollGamepad() {
    if (typeof navigator === "undefined" || !navigator.getGamepads) return;
    const gp = navigator.getGamepads()[0];
    if (!gp) return;
    const set = (a, on) => {
      if (on && !this.down.has(a)) this.pressed.add(a);
      if (on) this.down.add(a); else this.down.delete(a);
    };
    const ax = gp.axes[0] || 0;
    set("left", ax < -0.4 || gp.buttons[14]?.pressed);
    set("right", ax > 0.4 || gp.buttons[15]?.pressed);
    set("up", (gp.axes[1] || 0) < -0.5 || gp.buttons[12]?.pressed);
    set("down", (gp.axes[1] || 0) > 0.5 || gp.buttons[13]?.pressed);
    set("jump", gp.buttons[0]?.pressed);
    set("attack", gp.buttons[2]?.pressed);
    set("dash", gp.buttons[1]?.pressed || gp.buttons[5]?.pressed);
    set("pause", gp.buttons[9]?.pressed);
  }

  // Produce an immutable snapshot the simulation reads (keeps player testable).
  snapshot() {
    const has = (a) => this.down.has(a);
    const hit = (a) => this.pressed.has(a);
    return {
      left: has("left"), right: has("right"), up: has("up"), down: has("down"),
      jumpHeld: has("jump"), jumpPressed: hit("jump"),
      attackPressed: hit("attack"), dashPressed: hit("dash"),
      pausePressed: hit("pause"), confirmPressed: hit("confirm"),
    };
  }

  // Clear per-frame edges. Call at end of each frame.
  lateUpdate() {
    this.pressed.clear();
    this.released.clear();
  }
}
