// Tile grid + collision resolution. Moves an entity's AABB through solid tiles
// one axis at a time (stable, tunneling-resistant at normal speeds) and reports
// contact flags. Pure logic — no canvas — so it is unit-testable.
import { TILE } from "../config.js";
import { AABB } from "../core/aabb.js";

// Tile codes
export const T = { EMPTY: 0, SOLID: 1, HAZARD: 2, ONEWAY: 3 };

export class TileMap {
  constructor(cols, rows, data) {
    this.cols = cols;
    this.rows = rows;
    this.data = data || new Array(cols * rows).fill(0);
    this.pixelW = cols * TILE;
    this.pixelH = rows * TILE;
  }

  static fromStrings(rows) {
    // Each char: '#'=solid, '^'=hazard, '-'=oneway, '.'/' '=empty
    const map = { "#": T.SOLID, "^": T.HAZARD, "-": T.ONEWAY };
    const h = rows.length, w = rows[0].length;
    const data = new Array(w * h).fill(0);
    for (let y = 0; y < h; y++)
      for (let x = 0; x < w; x++)
        data[y * w + x] = map[rows[y][x]] ?? 0;
    return new TileMap(w, h, data);
  }

  at(cx, cy) {
    if (cx < 0 || cy < 0 || cx >= this.cols || cy >= this.rows) return T.SOLID; // walls around
    return this.data[cy * this.cols + cx];
  }

  isSolid(cx, cy) { return this.at(cx, cy) === T.SOLID; }

  // Return list of hazard tiles overlapping an AABB (for damage checks).
  hazardOverlap(box) {
    const x0 = Math.floor(box.left / TILE), x1 = Math.floor((box.right - 0.01) / TILE);
    const y0 = Math.floor(box.top / TILE), y1 = Math.floor((box.bottom - 0.01) / TILE);
    for (let cy = y0; cy <= y1; cy++)
      for (let cx = x0; cx <= x1; cx++)
        if (this.at(cx, cy) === T.HAZARD) return true;
    return false;
  }

  // Move `box` by (dx, dy), resolving against solids. Mutates box.x/box.y.
  // Returns contact flags {left,right,up,down}. Sub-steps so that a single
  // large move (fast fall, dash) can never tunnel through a tile.
  move(box, dx, dy, opts = {}) {
    const flags = { left: false, right: false, up: false, down: false };
    const steps = Math.max(1, Math.ceil(Math.max(Math.abs(dx), Math.abs(dy)) / (TILE - 1)));
    const sx = dx / steps, sy = dy / steps;
    for (let i = 0; i < steps; i++) {
      const f = this._step(box, sx, sy, opts);
      flags.left = flags.left || f.left;
      flags.right = flags.right || f.right;
      flags.up = flags.up || f.up;
      flags.down = flags.down || f.down;
    }
    return flags;
  }

  // Resolve a single sub-tile move on each axis independently.
  _step(box, dx, dy, opts = {}) {
    const flags = { left: false, right: false, up: false, down: false };

    // Horizontal
    box.x += dx;
    if (dx !== 0) {
      const dir = dx > 0 ? 1 : -1;
      const edge = dir > 0 ? box.right : box.left;
      const col = Math.floor(edge / TILE);
      const y0 = Math.floor(box.top / TILE);
      const y1 = Math.floor((box.bottom - 0.01) / TILE);
      for (let cy = y0; cy <= y1; cy++) {
        if (this.isSolid(col, cy)) {
          if (dir > 0) { box.x = col * TILE - box.w; flags.right = true; }
          else { box.x = (col + 1) * TILE; flags.left = true; }
          break;
        }
      }
    }

    // Vertical
    box.y += dy;
    if (dy !== 0) {
      const dir = dy > 0 ? 1 : -1;
      const edge = dir > 0 ? box.bottom : box.top;
      const row = Math.floor(edge / TILE);
      const x0 = Math.floor(box.left / TILE);
      const x1 = Math.floor((box.right - 0.01) / TILE);
      for (let cx = x0; cx <= x1; cx++) {
        const tile = this.at(cx, row);
        const solid = tile === T.SOLID;
        // One-way platforms only stop a downward move whose previous bottom was above.
        const oneway = tile === T.ONEWAY && dir > 0 &&
          !opts.dropThrough &&
          (box.bottom - dy) <= row * TILE + 1;
        if (solid || oneway) {
          if (dir > 0) { box.y = row * TILE - box.h; flags.down = true; }
          else { box.y = (row + 1) * TILE; flags.up = true; }
          break;
        }
      }
    }
    return flags;
  }

  // Is there solid ground within `dist` px below the box? (ledge detection)
  groundBelow(box, dist = 2) {
    const probe = new AABB(box.x, box.bottom, box.w, dist);
    const x0 = Math.floor(probe.left / TILE), x1 = Math.floor((probe.right - 0.01) / TILE);
    const y = Math.floor(probe.bottom / TILE);
    for (let cx = x0; cx <= x1; cx++) if (this.isSolid(cx, y)) return true;
    return false;
  }

  // Touching a wall on a side? dir -1 = left, +1 = right.
  touchingWall(box, dir) {
    const col = dir > 0 ? Math.floor((box.right + 1) / TILE) : Math.floor((box.left - 1) / TILE);
    const y0 = Math.floor(box.top / TILE), y1 = Math.floor((box.bottom - 0.01) / TILE);
    for (let cy = y0; cy <= y1; cy++) if (this.isSolid(col, cy)) return true;
    return false;
  }
}
