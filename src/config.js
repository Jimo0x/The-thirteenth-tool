// Central tuning constants. Game "feel" lives here — tweak freely.
export const VIEW = { w: 480, h: 270 };        // internal resolution (scaled up)
export const TILE = 16;                          // tile size in pixels
export const FIXED_DT = 1 / 60;                  // simulation step (seconds)

export const PHYS = {
  gravity: 900,              // px/s^2
  maxFall: 560,
  // Horizontal movement
  runSpeed: 132,
  runAccel: 1300,
  runDecel: 1700,
  airAccel: 900,
  // Jump
  jumpSpeed: 300,            // initial upward velocity
  jumpCutMul: 0.45,          // velocity kept when jump released early (variable height)
  coyoteTime: 0.09,          // grace after leaving ledge
  jumpBuffer: 0.10,          // grace pressing jump before landing
  // Dash
  dashSpeed: 320,
  dashTime: 0.16,
  dashCooldown: 0.42,
  dashIFrames: 0.16,
  // Wall
  wallSlideSpeed: 70,
  wallJumpX: 180,
  wallJumpY: 285,
  wallStickTime: 0.12,
};

export const COMBAT = {
  playerMaxHp: 5,
  playerAttackDamage: 1,
  playerAttackTime: 0.18,     // active-hitbox duration
  playerAttackReach: 26,
  playerAttackWidth: 22,
  playerAttackCooldown: 0.26,
  hurtIFrames: 0.9,           // invulnerability after taking a hit
  knockback: 180,
  // Focus / heal (spend soul to recover a mask)
  soulMax: 9,
  soulPerHit: 2,
  healCost: 3,
  healTime: 0.6,
  healAmount: 1,
};

export const COLORS = {
  bgFar: "#0a0c16",
  bgNear: "#11172a",
  tile: "#2a3350",
  tileEdge: "#445072",
  player: "#8fe3ff",
  playerDash: "#d7f6ff",
  enemy: "#e77d8e",
  boss: "#c86bf0",
  soul: "#8fe3ff",
  hp: "#ff5d73",
  hazard: "#ff784f",
  spark: "#fff6c2",
};
