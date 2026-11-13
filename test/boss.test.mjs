import { test } from "node:test";
import assert from "node:assert/strict";
import { AABB } from "../src/core/aabb.js";
import { TileMap } from "../src/world/tilemap.js";
import { Boss, BState } from "../src/entities/boss.js";
import { applyDamage } from "../src/combat/combat.js";

function arena() {
  const rows = [];
  for (let i = 0; i < 7; i++) rows.push("#" + ".".repeat(38) + "#");
  rows.push("#".repeat(40));
  return TileMap.fromStrings(rows);
}
function mkWorld(map) {
  const farBox = new AABB(-200, -200, 10, 10);
  return {
    map,
    player: { dead: false, invuln: true, box: () => farBox, hurtbox: () => farBox, hurt() {} },
    camera: { shake() {} },
    particles: { emit() {} },
    spawnProjectile() {},
  };
}

test("boss starts in intro and transitions to idle", () => {
  const map = arena();
  const b = new Boss(100, 50);
  const w = mkWorld(map);
  assert.equal(b.state, BState.INTRO);
  for (let i = 0; i < 20; i++) b.update(0.1, w); // 2s
  assert.ok(b._introDone, "intro should complete");
  assert.notEqual(b.state, BState.INTRO);
});

test("phase advances as HP drops", () => {
  const map = arena();
  const b = new Boss(100, 50);
  const w = mkWorld(map);
  assert.equal(b.phase, 1);
  b.hp = b.maxHp * 0.5;        // -> phase 2 band
  b.update(0.016, w);
  assert.equal(b.phase, 2);
  b.hp = b.maxHp * 0.2;        // -> phase 3 band
  b.update(0.016, w);
  assert.equal(b.phase, 3);
});

test("attacks are always preceded by a telegraph (windup)", () => {
  const map = arena();
  const b = new Boss(100, 50);
  const w = mkWorld(map);
  b._introDone = true;
  b.state = BState.IDLE; b.timer = 0;
  b.update(0.016, w);
  assert.equal(b.state, BState.WINDUP, "idle should choose an attack via windup");
  b.timer = 0;
  b.update(0.016, w);
  assert.ok([BState.LUNGE, BState.SLAM, BState.VOLLEY].includes(b.state),
    `windup should start an attack, got ${b.state}`);
});

test("boss takes damage and dies at zero hp", () => {
  const b = new Boss(100, 50);
  assert.ok(applyDamage(b, 5, 0, 0, 0));   // iFrameTime 0 so the next blow lands
  assert.equal(b.hp, b.maxHp - 5);
  applyDamage(b, 999, 0, 0, 0);
  assert.ok(b.dead);
  assert.equal(b.hp, 0);
});
