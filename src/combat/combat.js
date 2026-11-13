// Pure combat resolution. Entities expose a hurtbox (AABB) and damage state;
// this module decides hits and applies damage/knockback/i-frames without any
// knowledge of rendering or input — which makes it straightforward to test.
import { overlaps } from "../core/aabb.js";
import { sign } from "../core/math.js";

// A damageable mixin shape:
//   { hp, maxHp, iFrames (sec remaining), dead, hurtbox(): AABB,
//     onHurt?(amount, fromX) }
export function applyDamage(entity, amount, fromX, iFrameTime, knockback = 0) {
  if (entity.dead || entity.iFrames > 0 || entity.invuln) return false;
  entity.hp -= amount;
  entity.iFrames = iFrameTime;
  if (knockback) {
    const dir = sign(entity.hurtbox().cx - fromX) || 1;
    entity.knockbackX = dir * knockback;
    entity.knockbackT = 0.12;
  }
  if (entity.hp <= 0) {
    entity.hp = 0;
    entity.dead = true;
  }
  if (typeof entity.onHurt === "function") entity.onHurt(amount, fromX);
  return true;
}

// Test an attacker's active hitbox against a list of targets, applying damage
// to each eligible one. Returns the list of targets actually hit.
export function resolveHit(hitbox, targets, { damage, iFrameTime, knockback, fromX }) {
  const hits = [];
  for (const t of targets) {
    if (t.dead) continue;
    if (overlaps(hitbox, t.hurtbox())) {
      if (applyDamage(t, damage, fromX ?? hitbox.cx, iFrameTime, knockback)) {
        hits.push(t);
      }
    }
  }
  return hits;
}

// Decrement timers shared by damageable entities. Call once per fixed step.
export function tickDamageTimers(entity, dt) {
  if (entity.iFrames > 0) entity.iFrames = Math.max(0, entity.iFrames - dt);
  if (entity.knockbackT > 0) {
    entity.knockbackT -= dt;
    if (entity.knockbackT <= 0) entity.knockbackX = 0;
  }
}
