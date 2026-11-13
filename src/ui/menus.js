// Title, pause, and death overlays.
import { VIEW } from "../config.js";
import { centerText, text } from "./hud.js";

function dim(ctx, a = 0.6) {
  ctx.fillStyle = `rgba(5,6,12,${a})`;
  ctx.fillRect(0, 0, VIEW.w, VIEW.h);
}

export function drawTitle(ctx, t) {
  ctx.fillStyle = "#07080d";
  ctx.fillRect(0, 0, VIEW.w, VIEW.h);
  centerText(ctx, "UMBRAL  HOLLOW", VIEW.h / 2 - 34, "#8fe3ff", 20);
  const blink = Math.floor(t * 2) % 2 === 0;
  if (blink) centerText(ctx, "press  Z  to  descend", VIEW.h / 2 + 6, "#9aa6c0", 10);
  centerText(ctx, "The Sunken Reliquary — Zone I", VIEW.h / 2 + 26, "#4a5368", 8);
}

export function drawPause(ctx) {
  dim(ctx, 0.55);
  centerText(ctx, "PAUSED", VIEW.h / 2 - 16, "#e6ecf7", 16);
  centerText(ctx, "Esc resume   ·   R restart checkpoint", VIEW.h / 2 + 8, "#9aa6c0", 9);
}

export function drawDeath(ctx, t) {
  dim(ctx, Math.min(0.75, t));
  centerText(ctx, "YOU  FELL", VIEW.h / 2 - 16, "#ff6b7f", 16);
  centerText(ctx, "Z  —  rise at the last bench", VIEW.h / 2 + 8, "#9aa6c0", 9);
}

export function drawVictory(ctx) {
  dim(ctx, 0.6);
  centerText(ctx, "THE WARDEN FALLS", VIEW.h / 2 - 16, "#c8a6e0", 16);
  centerText(ctx, "the way deeper opens…", VIEW.h / 2 + 8, "#9aa6c0", 9);
}
