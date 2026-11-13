// "The Sunken Reliquary" — Zone I. Built programmatically for reliability.
// The critical path is a continuous floor left→right; spikes are jumped over,
// and the wall-jump nook is an optional detour. The arena gate (col 51) is
// open until the boss fight starts, then seals, then opens again on victory.
import { TILE } from "../config.js";
import { TileMap, T } from "./tilemap.js";

const W = 72, H = 34;
export const GATE_COL = 51;
export const GATE_ROWS = [10, 27];  // inclusive rows sealed during the fight

export function buildLevel1() {
  const data = new Array(W * H).fill(T.EMPTY);
  const idx = (x, y) => y * W + x;
  const set = (x, y, v) => { if (x >= 0 && y >= 0 && x < W && y < H) data[idx(x, y)] = v; };
  const rect = (x0, y0, x1, y1, v = T.SOLID) => {
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) set(x, y, v);
  };

  // Border
  rect(0, 0, W - 1, 0); rect(0, H - 1, W - 1, H - 1);
  rect(0, 0, 0, H - 1); rect(W - 1, 0, W - 1, H - 1);

  // Continuous floor (thick) — guarantees a walkable path across the whole zone.
  rect(1, 28, W - 2, H - 2);

  // Spike strips to jump over (sit just above the floor).
  for (let x = 20; x <= 23; x++) set(x, 27, T.HAZARD);
  for (let x = 37; x <= 38; x++) set(x, 27, T.HAZARD);

  // Stepping platforms (verticality + flyer perch).
  rect(5, 24, 8, 24);
  rect(11, 21, 14, 21);
  rect(28, 23, 33, 23);
  for (let x = 34; x <= 36; x++) set(x, 24, T.ONEWAY);

  // Optional wall-jump nook with a reward ledge up top.
  rect(43, 10, 44, 27);
  rect(48, 10, 49, 27);
  rect(45, 9, 47, 9);       // top reward ledge

  // Boss arena is the right room; floor already continuous. Ceiling pillars.
  set(58, 10, T.SOLID); set(64, 10, T.SOLID);

  const map = new TileMap(W, H, data);
  const px = (cx, cy) => ({ x: cx * TILE, y: cy * TILE });

  return {
    map,
    bounds: { w: W * TILE, h: H * TILE },
    spawns: {
      player: px(3, 25),
      bench: px(30, 22),               // checkpoint on the mid platform
      exit: px(W - 3, 25),
      enemies: [
        { type: "walker", ...px(14, 26) },
        { type: "walker", ...px(31, 21) },
        { type: "flyer", ...px(30, 16) },
        { type: "walker", ...px(40, 26) },
      ],
      boss: px(62, 24),
      bossTriggerX: 54 * TILE,
    },
  };
}
