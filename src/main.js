// Bootstrap: set up canvas scaling, input, audio, the game, and the loop.
import { VIEW } from "./config.js";
import { Input } from "./core/input.js";
import { Audio } from "./core/audio.js";
import { Loop } from "./core/loop.js";
import { Game } from "./game.js";

const canvas = document.getElementById("game");
const ctx = canvas.getContext("2d");
ctx.imageSmoothingEnabled = false;

// Scale the internal VIEW resolution up to the window, keeping aspect + crisp pixels.
function resize() {
  const scale = Math.max(1, Math.floor(Math.min(window.innerWidth / VIEW.w, window.innerHeight / VIEW.h)));
  canvas.style.width = `${VIEW.w * scale}px`;
  canvas.style.height = `${VIEW.h * scale}px`;
}
window.addEventListener("resize", resize);
resize();

const input = new Input();
input.attach(window);
const audio = new Audio();
// resume audio context on first interaction (browser autoplay policy)
window.addEventListener("keydown", () => audio._ensure()?.resume?.(), { once: true });

const game = new Game(ctx, audio);

const loop = new Loop(
  (dt) => {
    input.pollGamepad();
    const snap = input.snapshot();
    game.update(dt, snap);
    input.lateUpdate();
  },
  () => game.render()
);
loop.start();

// expose for debugging in the console
window.__umbral = { game, loop, input };
