import { test } from "node:test";
import assert from "node:assert/strict";
import { AABB, overlaps, penetration } from "../src/core/aabb.js";
import { TileMap, T } from "../src/world/tilemap.js";

test("AABB edges and center", () => {
  const b = new AABB(10, 20, 10, 10);
  assert.equal(b.right, 20);
  assert.equal(b.bottom, 30);
  assert.equal(b.cx, 15);
  assert.equal(b.cy, 25);
});

test("overlaps detects intersection and separation", () => {
  const a = new AABB(0, 0, 10, 10);
  assert.ok(overlaps(a, new AABB(5, 5, 10, 10)));
  assert.ok(!overlaps(a, new AABB(10, 0, 10, 10)));  // touching edge is not overlap
});

test("penetration returns minimal separation axis", () => {
  const a = new AABB(0, 0, 10, 10);
  const p = penetration(a, new AABB(8, 0, 10, 10)); // a overlaps b's left by 2
  assert.equal(p.dy, 0);
  assert.equal(p.dx, -2, "push a left (negative) to separate it from b");
});

test("tilemap stops horizontal movement into a wall", () => {
  // floor + a wall column at x=3
  const map = TileMap.fromStrings([
    "....",
    "...#",
    "####",
  ]);
  const box = new AABB(1 * 16, 1 * 16, 8, 8);
  const flags = map.move(box, 40, 0); // try to move right into wall at col 3
  assert.ok(flags.right, "should register right contact");
  assert.ok(box.right <= 3 * 16 + 0.001, "should be stopped before the wall");
});

test("tilemap lands entity on the floor", () => {
  const map = TileMap.fromStrings([
    "....",
    "....",
    "####",
  ]);
  const box = new AABB(16, 0, 8, 8);
  const flags = map.move(box, 0, 100);
  assert.ok(flags.down, "should hit the floor");
  assert.equal(box.bottom, 2 * 16);
});

test("hazard overlap detected", () => {
  const map = TileMap.fromStrings([
    "....",
    ".^..",
    "####",
  ]);
  assert.ok(map.hazardOverlap(new AABB(16, 16, 8, 8)));
  assert.ok(!map.hazardOverlap(new AABB(0, 0, 8, 8)));
});
