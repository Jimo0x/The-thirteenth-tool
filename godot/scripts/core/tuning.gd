class_name Tuning
# Feel constants, copied from src/config.js.
# Feel constants, copied from src/config.js. Darkness/steal tuning is added with their systems.

const PHYS := {
	gravity = 900.0,
	maxFall = 560.0,
	runSpeed = 132.0,
	runAccel = 1300.0,
	runDecel = 1700.0,
	airAccel = 900.0,
	jumpSpeed = 300.0,
	jumpCutMul = 0.45,
	coyoteTime = 0.09,
	jumpBuffer = 0.10,
	dashSpeed = 320.0,
	dashTime = 0.16,
	dashCooldown = 0.42,
	dashIFrames = 0.16,
	wallSlideSpeed = 70.0,
	wallJumpX = 180.0,
	wallJumpY = 285.0,
	wallStickTime = 0.12,
}

const COMBAT := {
	playerMaxHp = 5,
	playerAttackDamage = 1,
	playerAttackTime = 0.18,
	playerAttackReach = 26.0,
	playerAttackWidth = 22.0,
	playerAttackCooldown = 0.26,
	hurtIFrames = 0.9,
	knockback = 180.0,
}

const DARKNESS := {
	max = 9,
	per_hit = 2,
	dark_gain_per_s = 0.5,
	light_drain_per_s = 2.0,
	light_damage_interval = 1.5,
	heal_cost = 3,
	heal_time = 0.6,
	heal_amount = 1,
}

const STEAL := {
	stun_time = 1.5,
	charges = 3,
	flash_radius = 64.0,
	flash_stun = 1.0,
}
