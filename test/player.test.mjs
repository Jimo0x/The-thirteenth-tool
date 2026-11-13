import { test } from "node:test";
import assert from "node:assert/strict";
import { TileMap } from "../src/world/tilemap.js";
import { Player, PState } from "../src/entities/player.js";
import { Walker } from "../src/entities/enemy.js";

function floorMap() {
  return TileMap.fromStrings([
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "....................",
    "####################",
  ]);
}
function inp(over = {}) {
  return Object.assign({
    left: false, right: false, up: false, down: false,
    jumpHeld: false, jumpPressed: false, attackPressed: false,
    dashPressed: false, pausePressed: false, confirmPressed: false,
  }, over);
}
function mkWorld(map, enemies = []) {
  return {
    map, enemies, boss: null,
    particles: { emit() {} },
    audio: { jump() {}, attack() {}, dash() {}, hit() {}, hurt() {}, heal() {} },
    camera: { shake() {} },
    onHitStop() {}, spawnProjectile() {},
  };
}
function settle(p, world, steps = 40) {
  for (let i = 0; i < steps; i++) p.update(1 / 60, inp(), world);
}

test("gravity makes the player fall and land on the floor", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  settle(p, mkWorld(map));
  assert.ok(p.onGround, "should be grounded");
  assert.equal(p.box().bottom, 7 * 16, "should rest on floor top");
});

test("running accelerates horizontally and sets facing", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  for (let i = 0; i < 10; i++) p.update(1 / 60, inp({ right: true }), w);
  assert.ok(p.vx > 40, `expected rightward speed, got ${p.vx}`);
  assert.equal(p.facing, 1);
});

test("jump launches upward from the ground", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  p.update(1 / 60, inp({ jumpPressed: true, jumpHeld: true }), w);
  assert.ok(p.vy < 0, "vy should be negative after jumping");
  assert.ok(!p.onGround);
});

test("variable jump height: releasing cuts upward velocity", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  p.update(1 / 60, inp({ jumpPressed: true, jumpHeld: true }), w);
  const vyHeld = p.vy;
  p.update(1 / 60, inp({ jumpHeld: false }), w); // release while rising
  assert.ok(p.vy > vyHeld, "releasing should make vy less negative (cut)");
});

test("dash grants i-frames and a burst of speed", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  p.update(1 / 60, inp({ dashPressed: true }), w);
  assert.ok(p.dashT > 0, "dash timer active");
  assert.ok(p.invuln, "invulnerable during dash");
  assert.ok(Math.abs(p.vx) > 200, "dash speed burst");
});

test("attack damages an enemy in front and grants soul", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  const bx = p.box();
  const enemy = new Walker(bx.right + 4, bx.top);
  w.enemies.push(enemy);
  const before = enemy.hp;
  p.facing = 1;
  p.update(1 / 60, inp({ attackPressed: true }), w);
  assert.ok(enemy.hp < before, "enemy should take damage");
  assert.ok(p.soul > 0, "player should gain soul on hit");
});

test("taking a hit reduces hp and grants temporary invulnerability", () => {
  const map = floorMap();
  const p = new Player(32, 20);
  const w = mkWorld(map);
  settle(p, w);
  const ok = p.hurt(1, p.box().cx + 30, w);
  assert.ok(ok);
  assert.equal(p.hp, p.maxHp - 1);
  assert.ok(p.iFrames > 0);
  const again = p.hurt(1, p.box().cx + 30, w);
  assert.equal(again, false, "cannot be hit again during i-frames");
});
