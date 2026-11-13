// HUD: health masks, soul meter, boss health bar, and lightweight text.
import { COMBAT, COLORS, VIEW } from "../config.js";

export function drawHUD(ctx, player, boss) {
  // Health masks (top-left)
  for (let i = 0; i < player.maxHp; i++) {
    const x = 8 + i * 12, y = 8;
    ctx.fillStyle = i < player.hp ? COLORS.hp : "#3a2230";
    ctx.fillRect(x, y, 9, 9);
    ctx.fillStyle = i < player.hp ? "#ff93a3" : "#4a2e3c";
    ctx.fillRect(x + 1, y + 1, 3, 3);
  }

  // Soul meter (vertical gauge, left)
  const gx = 10, gy = 22, gh = 40;
  ctx.fillStyle = "#16203a";
  ctx.fillRect(gx, gy, 6, gh);
  const fill = Math.round(gh * (player.soul / COMBAT.soulMax));
  ctx.fillStyle = COLORS.soul;
  ctx.fillRect(gx, gy + (gh - fill), 6, fill);
  ctx.strokeStyle = "#2b3a60";
  ctx.strokeRect(gx + 0.5, gy + 0.5, 6, gh);

  // Boss bar (bottom center) when engaged
  if (boss && !boss.dead && boss._introDone) {
    const bw = VIEW.w - 80, bx = 40, by = VIEW.h - 16;
    ctx.fillStyle = "#1a1020";
    ctx.fillRect(bx, by, bw, 6);
    ctx.fillStyle = COLORS.boss;
    ctx.fillRect(bx, by, Math.round(bw * (boss.hp / boss.maxHp)), 6);
    ctx.strokeStyle = "#3a2250";
    ctx.strokeRect(bx + 0.5, by + 0.5, bw, 6);
    text(ctx, "THE HOLLOW WARDEN", bx, by - 9, "#c8a6e0");
  }
}

// Tiny bitmap-ish text via the canvas default font (kept minimal, crisp).
export function text(ctx, str, x, y, color = "#cfd6e4", size = 8) {
  ctx.font = `${size}px monospace`;
  ctx.textBaseline = "top";
  ctx.fillStyle = color;
  ctx.fillText(str, x, y);
}

export function centerText(ctx, str, y, color = "#e6ecf7", size = 14) {
  ctx.font = `${size}px monospace`;
  ctx.textBaseline = "top";
  ctx.textAlign = "center";
  ctx.fillStyle = color;
  ctx.fillText(str, VIEW.w / 2, y);
  ctx.textAlign = "left";
}
