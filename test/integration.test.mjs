// Headless smoke test: run the whole Game with a stub 2D context so the full
// update+render path (game.js, entities, HUD, menus) is exercised without a
// browser. Catches integration/runtime errors the unit tests can't.
import { test } from "node:test";
import assert from "node:assert/strict";
import { Game, GState } from "../src/game.js";

// Minimal stub of CanvasRenderingContext2D (every call is a no-op).
function stubCtx() {
  const noop = () => {};
  return new Proxy({
    createLinearGradient: () => ({ addColorStop: noop }),
  }, {
    get(target, prop) {
      if (prop in target) return target[prop];
      // return a no-op function for any method; allow property assignment
      return typeof prop === "string" ? noop : undefined;
    },
    set() { return true; },  // swallow fillStyle/font/etc. assignments
  });
}

function inp(over = {}) {
  return Object.assign({
    left: false, right: false, up: false, down: false,
    jumpHeld: false, jumpPressed: false, attackPressed: false,
    dashPressed: false, pausePressed: false, confirmPressed: false,
  }, over);
}

test("game boots, enters play, and runs many frames without throwing", () => {
  const g = new Game(stubCtx(), null);
  assert.equal(g.state, GState.TITLE);

  // Title -> Play
  g.update(1 / 60, inp({ jumpPressed: true }));
  g.render();
  assert.equal(g.state, GState.PLAY);

  const startX = g.player.x;
  for (let i = 0; i < 600; i++) {
    const jump = i % 24 === 0;
    const attack = i % 15 === 0;
    g.update(1 / 60, inp({ right: true, jumpPressed: jump, jumpHeld: true, attackPressed: attack }));
    g.render();
    // if the player died on spikes, respawn so the sim keeps going
    if (g.state === GState.DEATH) g.update(1 / 60, inp({ confirmPressed: true }));
  }
  assert.ok(Number.isFinite(g.player.x) && Number.isFinite(g.player.y), "player coords stay finite");
  assert.ok(g.player.x > startX, "player should make rightward progress");
});

test("boss fight activates, seals the gate, and can be won", () => {
  const g = new Game(stubCtx(), null);
  g.update(1 / 60, inp({ jumpPressed: true }));   // -> play

  // Teleport the player into the arena trigger and let the fight start.
  g.player.x = g.spawns.bossTriggerX + 8;
  for (let i = 0; i < 120; i++) { g.update(1 / 60, inp()); g.render(); }
  assert.ok(g.boss.activated, "crossing the trigger should activate the boss");
  assert.ok(g.bossSealed, "arena gate should seal during the fight");

  // Kill the boss directly and verify victory + gate reopen.
  g.boss.hp = 0; g.boss.dead = true;
  g.update(1 / 60, inp());
  g.render();
  assert.ok(g.bossDefeated, "boss should be marked defeated");
  assert.ok(!g.bossSealed, "gate should reopen after victory");
  assert.equal(g.state, GState.VICTORY);
});

test("death sends the player back to the checkpoint on respawn", () => {
  const g = new Game(stubCtx(), null);
  g.update(1 / 60, inp({ jumpPressed: true }));
  g.checkpoint = { x: g.spawns.bench.x, y: g.spawns.bench.y - 2 };
  // kill the player
  g.player.hp = 1;
  g.player.hurt(5, g.player.x + 10, g.world);
  g.update(1 / 60, inp());
  assert.equal(g.state, GState.DEATH);
  g.deathT = 1;
  g.update(1 / 60, inp({ confirmPressed: true }));
  assert.equal(g.state, GState.PLAY);
  assert.ok(Math.abs(g.player.x - g.checkpoint.x) < 20, "respawn near checkpoint");
});
