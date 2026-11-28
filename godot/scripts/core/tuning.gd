class_name Tuning
# Feel constants. Scaled from the JS version for a hero about 40 px tall (was 20).

const PHYS := {
	gravity = 1050.0,
	maxFall = 600.0,
	## Down held while falling.
	diveGravityMul = 1.8,
	diveFallMul = 1.4,
	runSpeed = 150.0,
	runAccel = 1500.0,
	runDecel = 1900.0,
	airAccel = 1000.0,
	jumpSpeed = 380.0,
	doubleJumpSpeed = 330.0,
	jumpCutMul = 0.45,
	## Near the top of a held jump gravity eases off for a beat of hang time.
	apexSpeed = 45.0,
	apexGravityMul = 0.55,
	coyoteTime = 0.09,
	jumpBuffer = 0.10,
	rollSpeed = 250.0,
	rollTime = 0.32,
	rollCooldown = 0.35,
	## After any dodge (roll, dash) ends, a breath before the next one.
	dodgeRest = 0.18,
	rollIFrames = 0.26,
	## Dodge with no direction: a quick hop backwards, still facing the foe.
	backhopX = 170.0,
	backhopY = 200.0,
	backhopIFrames = 0.2,
	## The hop gives her back the stick after this long, landed or not (a hop off a ledge).
	backhopTime = 0.4,
	## Dodge in the air: a flat dash, once per jump.
	airDashSpeed = 290.0,
	airDashTime = 0.16,
	wallSlideSpeed = 80.0,
	## Sliding with the Griffes du sonneur.
	wallClingSpeed = 15.0,
	wallJumpX = 200.0,
	wallJumpY = 340.0,
	wallStickTime = 0.12,
}

const COMBAT := {
	playerMaxHp = 100,
	## Per hit of the ground combo; the last one is the finisher.
	comboDamage = [10, 10, 18],
	comboTime = [0.30, 0.30, 0.42],
	## The next hit is queued if attack is pressed this long before the swing ends.
	comboBuffer = 0.18,
	## Past the end of a swing, pressing attack still continues the combo.
	comboGrace = 0.22,
	airDamage = 12,
	airTime = 0.34,
	crouchDamage = 9,
	crouchTime = 0.24,
	## Part of a swing (0..1) during which the hitbox is live.
	activeFrom = 0.25,
	activeTo = 0.65,
	hurtIFrames = 0.9,
	knockback = 180.0,
}
