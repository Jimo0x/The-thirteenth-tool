class_name PlayerMotor
extends RefCounted
# Pure movement logic (no nodes): the body calls step(), then move_and_slide() with velocity.

var velocity := Vector2.ZERO
var facing := 1
var state := &"fall"
var wall_jump_unlocked := false
var roll_invulnerable := false
## Pas de l'ombre stretches the invulnerable part of a roll.
var roll_iframes_multiplier := 1.0
## Set by the body while a swing locks the feet (ground combo, crouch slash).
var rooted := false
## Set from the worn Gigans.
var run_multiplier := 1.0
var roll_cooldown_multiplier := 1.0
## Jumps left before touching the floor or a wall again (the wings).
var air_jumps_left := 0
## Set on the frame of a jump in mid-air, for the body's wings; the body clears it.
var air_jumped := false

const AIR_JUMPS := 1

var _coyote := 0.0
var _jump_buffer := 0.0
var _roll_time := 0.0
var _roll_cooldown := 0.0


## wall_dir: -1 / 0 / 1 = side of the wall being touched.
func step(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void:
	_roll_cooldown = maxf(0.0, _roll_cooldown - dt)
	if _roll_time > 0.0:
		_step_roll(input, on_floor, dt)
	else:
		_step_normal(input, on_floor, wall_dir, dt)


## 0 at the start of a roll, 1 at its end.
func roll_progress() -> float:
	return clampf(1.0 - _roll_time / Tuning.PHYS.rollTime, 0.0, 1.0)


## True while the body must use its short collision shape.
func is_low() -> bool:
	return state == &"roll" or state == &"crouch"


func _step_normal(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void:
	var phys := Tuning.PHYS
	var crouching := on_floor and (input.down or input.blocked_above)
	var turn := int(input.right) - int(input.left)
	var want := 0 if crouching or rooted else turn
	if turn != 0 and not rooted:
		facing = turn

	var accel: float = (phys.runAccel if want != 0 else phys.runDecel) if on_floor else phys.airAccel
	velocity.x = move_toward(velocity.x, want * phys.runSpeed * run_multiplier, accel * dt)
	var hanging: bool = not on_floor and input.jump_held and absf(velocity.y) < phys.apexSpeed
	velocity.y = minf(velocity.y + phys.gravity * (phys.apexGravityMul if hanging else 1.0) * dt, phys.maxFall)

	var on_wall := not on_floor and wall_dir != 0 and want == wall_dir
	if on_wall and velocity.y > 0.0:
		velocity.y = minf(velocity.y, phys.wallSlideSpeed)

	_coyote = phys.coyoteTime if on_floor else maxf(0.0, _coyote - dt)
	if on_floor or on_wall:
		air_jumps_left = AIR_JUMPS
	_jump_buffer = phys.jumpBuffer if input.jump_pressed else maxf(0.0, _jump_buffer - dt)

	var wall_sliding := on_wall and velocity.y > 0.0
	if _jump_buffer > 0.0 and _coyote > 0.0 and not input.blocked_above and not rooted:
		velocity.y = -phys.jumpSpeed
		_jump_buffer = 0.0
		_coyote = 0.0
		crouching = false
	elif _jump_buffer > 0.0 and wall_sliding and wall_jump_unlocked:
		velocity = Vector2(-wall_dir * phys.wallJumpX, -phys.wallJumpY)
		facing = -wall_dir
		_jump_buffer = 0.0
		wall_sliding = false
	elif input.jump_pressed and air_jumps_left > 0 and not on_floor and not wall_sliding:
		velocity.y = -phys.doubleJumpSpeed
		air_jumps_left -= 1
		air_jumped = true
		_jump_buffer = 0.0

	if not input.jump_held and velocity.y < 0.0:
		velocity.y *= phys.jumpCutMul

	if input.roll_pressed and _roll_cooldown <= 0.0:
		_start_roll(input)
		return

	if wall_sliding:
		state = &"wall"
	elif not on_floor:
		state = &"jump" if velocity.y < 0.0 else &"fall"
	elif crouching:
		state = &"crouch"
	else:
		state = &"run" if want != 0 else &"idle"


func _start_roll(input: MotorInput) -> void:
	var phys := Tuning.PHYS
	var want := int(input.right) - int(input.left)
	if want != 0:
		facing = want
	_roll_time = phys.rollTime
	_roll_cooldown = phys.rollCooldown * roll_cooldown_multiplier
	roll_invulnerable = true
	rooted = false
	velocity = Vector2(facing * phys.rollSpeed, maxf(velocity.y, 0.0))
	state = &"roll"


## A roll keeps falling (it never floats) and only ends where there is room to stand.
func _step_roll(input: MotorInput, on_floor: bool, dt: float) -> void:
	var phys := Tuning.PHYS
	_roll_time -= dt
	velocity.x = facing * phys.rollSpeed
	velocity.y = 0.0 if on_floor else minf(velocity.y + phys.gravity * dt, phys.maxFall)
	roll_invulnerable = _roll_time > phys.rollTime - phys.rollIFrames * roll_iframes_multiplier
	if _roll_time > 0.0:
		return
	if input.blocked_above and on_floor:
		_roll_time = dt  # tunnel through: keep rolling until there is headroom
		return
	roll_invulnerable = false
	velocity.x *= 0.4
	state = &"fall"
