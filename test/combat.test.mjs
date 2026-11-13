import { test } from "node:test";
import assert from "node:assert/strict";
import { AABB } from "../src/core/aabb.js";
import { applyDamage, resolveHit, tickDamageTimers } from "../src/combat/combat.js";

function dummy(x, y, hp = 3) {
  return {
    x, y, w: 10, h: 10, hp, maxHp: hp, iFrames: 0, dead: false,
    knockbackX: 0, knockbackT: 0,
    hurtbox() { return new AABB(this.x, this.y, this.w, this.h); },
  };
}

test("applyDamage reduces hp and sets i-frames", () => {
  const e = dummy(0, 0, 3);
  assert.ok(applyDamage(e, 1, -50, 0.2, 100));
  assert.equal(e.hp, 2);
  assert.ok(e.iFrames > 0);
  assert.ok(e.knockbackX > 0, "knocked away from attacker on the left");
});

test("i-frames block subsequent hits", () => {
  const e = dummy(0, 0, 3);
  applyDamage(e, 1, 0, 0.2, 0);
  const second = applyDamage(e, 1, 0, 0.2, 0);
  assert.equal(second, false);
  assert.equal(e.hp, 2);
});

test("death flips dead flag and clamps hp", () => {
  const e = dummy(0, 0, 1);
  applyDamage(e, 5, 0, 0.2, 0);
  assert.equal(e.hp, 0);
  assert.ok(e.dead);
});

test("resolveHit only hits overlapping, living targets", () => {
  const near = dummy(12, 0);
  const far = dummy(200, 0);
  const hitbox = new AABB(0, 0, 20, 10); // overlaps `near` only
  const hits = resolveHit(hitbox, [near, far], { damage: 1, iFrameTime: 0.1, knockback: 0, fromX: 0 });
  assert.equal(hits.length, 1);
  assert.equal(hits[0], near);
});

test("tickDamageTimers counts i-frames down", () => {
  const e = dummy(0, 0);
  e.iFrames = 0.1;
  tickDamageTimers(e, 0.05);
  assert.ok(Math.abs(e.iFrames - 0.05) < 1e-9);
  tickDamageTimers(e, 0.2);
  assert.equal(e.iFrames, 0);
});
