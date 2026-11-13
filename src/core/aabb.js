// Axis-aligned bounding boxes + overlap tests. Pure and unit-testable.
export class AABB {
  constructor(x, y, w, h) {
    this.x = x; this.y = y; this.w = w; this.h = h;
  }
  get left() { return this.x; }
  get right() { return this.x + this.w; }
  get top() { return this.y; }
  get bottom() { return this.y + this.h; }
  get cx() { return this.x + this.w / 2; }
  get cy() { return this.y + this.h / 2; }

  clone() { return new AABB(this.x, this.y, this.w, this.h); }
}

export function overlaps(a, b) {
  return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
}

// Overlap amount; returns {dx, dy} minimal translation to separate a from b,
// or null if not overlapping. Used for resolving entity-vs-tile collisions.
export function penetration(a, b) {
  if (!overlaps(a, b)) return null;
  const left = b.right - a.left;      // push a right
  const right = a.right - b.left;     // push a left
  const top = b.bottom - a.top;       // push a down
  const bottom = a.bottom - b.top;    // push a up
  const minX = Math.min(left, right);
  const minY = Math.min(top, bottom);
  if (minX < minY) {
    return { dx: left < right ? left : -right, dy: 0 };
  }
  return { dx: 0, dy: top < bottom ? top : -bottom };
}
