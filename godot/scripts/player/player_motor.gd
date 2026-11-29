class_name PlayerMotor
extends RefCounted
# Pure movement logic (no nodes): the body calls step(), then move_and_slide() with velocity.

var velocity := Vector2.ZERO
var facing := 1
var state := &"fall"
## The Griffes du sonneur: she grips a wall, barely sliding, and jumps off it. Without them a
## wall is only a wall.
var climbs := false
var roll_invulnerable := false
## Pas de l'ombre stretches the invulnerable part of a roll.
var roll_iframes_multiplier := 1.0
## Set by the body while a swing locks the feet (ground combo, crouch slash).
var rooted := false
## Set from the worn Gigans.
var run_multiplier := 1.0
var roll_cooldown_multiplier := 1.0
## Jumps in the air before touching the floor or a wall again: none before the Ailes de cire,
## then one (Second envol and the Gigan de la Plume add one each).
var max_air_jumps := 1
var air_jumps_left := 0
## Dashes in the air before landing (Élan du vent adds one).
var air_dashes := 1
## Set on the frame of a jump in mid-air, for the body's wings; the body clears it.
var air_jumped := false
## The Bailli's iron ball: down and Roulade in the air, she plunges straight down like a stone.
var plunges := false
## Set on the frame a plunge strikes the floor, for the body's impact; the body clears it.
var plunge_landed := false
## Which way the current roll travels: forward for a slide, backward for a tumble.
var roll_dir := 1

var _coyote := 0.0
var _jump_buffer := 0.0
var _roll_time := 0.0
var _roll_cooldown := 0.0
## From a back hop until the feet touch down again.
var _hopping := false
var _hop_iframes := 0.0
var _hop_left := 0.0
var _dash_time := 0.0
var _air_dashes_left := 1


## wall_dir: -1 / 0 / 1 = side of the wall being touched.
func step(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void:
	_roll_cooldown = maxf(0.0, _roll_cooldown - dt)
	if state == &"plunge":
		_step_plunge(on_floor)
	elif _dash_time > 0.0:
		_step_dash(dt)
	elif _roll_time > 0.0:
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
	_hop_iframes = maxf(0.0, _hop_iframes - dt)
	_hop_left = maxf(0.0, _hop_left - dt)
	roll_invulnerable = _hop_iframes > 0.0
	if _hopping and (_hop_left <= 0.0 or on_floor and velocity.y >= 0.0):
		_hopping = false
	if turn != 0 and not rooted and not _hopping:
		facing = turn

	var accel: float = (phys.runAccel if want != 0 else phys.runDecel) if on_floor else phys.airAccel
	if not _hopping:
		velocity.x = move_toward(velocity.x, want * phys.runSpeed * run_multiplier, accel * dt)
	var hanging: bool = not on_floor and input.jump_held and absf(velocity.y) < phys.apexSpeed
	# Down held while falling: she drops like a stone, faster than she would fall.
	var diving: bool = not on_floor and input.down and velocity.y > 0.0
	var gravity_mul: float = phys.apexGravityMul if hanging else (phys.diveGravityMul if diving else 1.0)
	velocity.y = minf(velocity.y + phys.gravity * gravity_mul * dt, phys.maxFall * (phys.diveFallMul if diving else 1.0))

	var on_wall := climbs and not on_floor and wall_dir != 0 and want == wall_dir
	if on_wall and velocity.y > 0.0:
		velocity.y = minf(velocity.y, phys.wallClingSpeed)

	_coyote = phys.coyoteTime if on_floor else maxf(0.0, _coyote - dt)
	if on_floor or on_wall:
		air_jumps_left = max_air_jumps
		_air_dashes_left = air_dashes
	_jump_buffer = phys.jumpBuffer if input.jump_pressed else maxf(0.0, _jump_buffer - dt)

	var wall_sliding := on_wall and velocity.y > 0.0
	if _jump_buffer > 0.0 and _coyote > 0.0 and not input.blocked_above and not rooted:
		velocity.y = -phys.jumpSpeed
		_jump_buffer = 0.0
		_coyote = 0.0
		crouching = false
	elif _jump_buffer > 0.0 and wall_sliding:
		velocity = Vector2(-wall_dir * phys.wallJumpX, -phys.wallJumpY)
		facing = -wall_dir
		_jump_buffer = 0.0
		wall_sliding = false
	elif input.jump_pressed and air_jumps_left > 0 and not on_floor and not wall_sliding:
		velocity.y = -phys.doubleJumpSpeed
		air_jumps_left -= 1
		air_jumped = true
		_jump_buffer = 0.0

	if not input.jump_held and velocity.y < 0.0 and not _hopping:
		velocity.y *= phys.jumpCutMul

	if input.roll_pressed and _hopping:
		_start_roll(-facing)  # a second press turns the hop into a tumble
		return
	if input.roll_pressed and _roll_cooldown <= 0.0:
		if not on_floor:
			if plunges and input.down:
				_start_plunge()
				return
			if _air_dashes_left > 0:
				_start_dash(turn if turn != 0 else facing)
				return
		elif turn == 0:
			_start_backhop()
		else:
			facing = turn
			_start_roll(turn)
			return

	if _hopping:
		state = &"backhop"
	elif wall_sliding:
		state = &"wall"
	elif not on_floor:
		state = &"jump" if velocity.y < 0.0 else &"fall"
	elif crouching:
		state = &"crouch"
	else:
		state = &"run" if want != 0 else &"idle"


func _start_roll(direction: int) -> void:
	var phys := Tuning.PHYS
	roll_dir = direction
	_hopping = false
	_roll_time = phys.rollTime
	_roll_cooldown = maxf(phys.rollCooldown, phys.rollTime + phys.dodgeRest) * roll_cooldown_multiplier
	roll_invulnerable = true
	rooted = false
	velocity = Vector2(roll_dir * phys.rollSpeed, maxf(velocity.y, 0.0))
	state = &"roll"


func _start_backhop() -> void:
	var phys := Tuning.PHYS
	_hopping = true
	_hop_iframes = phys.backhopIFrames
	_hop_left = phys.backhopTime
	_roll_cooldown = phys.rollCooldown * roll_cooldown_multiplier
	roll_invulnerable = true
	rooted = false
	velocity = Vector2(-facing * phys.backhopX, -phys.backhopY)
	state = &"backhop"


func _start_dash(direction: int) -> void:
	facing = direction
	_air_dashes_left -= 1
	_hopping = false
	_dash_time = Tuning.PHYS.airDashTime
	_roll_cooldown = (Tuning.PHYS.airDashTime + Tuning.PHYS.dodgeRest) * roll_cooldown_multiplier
	velocity = Vector2(direction * Tuning.PHYS.airDashSpeed, 0.0)
	state = &"dash"


func _start_plunge() -> void:
	_hopping = false
	_roll_cooldown = Tuning.PHYS.dodgeRest * roll_cooldown_multiplier
	velocity = Vector2(0.0, Tuning.PHYS.plungeSpeed)
	state = &"plunge"


## Straight down, nothing steers it, until the floor.
func _step_plunge(on_floor: bool) -> void:
	velocity = Vector2(0.0, Tuning.PHYS.plungeSpeed)
	if not on_floor:
		return
	plunge_landed = true
	velocity = Vector2.ZERO
	state = &"idle"


## A dash flies flat, then hands back to the fall with part of its speed.
func _step_dash(dt: float) -> void:
	_dash_time -= dt
	velocity = Vector2(facing * Tuning.PHYS.airDashSpeed, 0.0)
	if _dash_time > 0.0:
		return
	_dash_time = 0.0
	velocity.x *= 0.5
	state = &"fall"


## An attack out of a slide: the slide stops, its speed carries into the blow.
func end_roll() -> void:
	_roll_time = 0.0
	roll_invulnerable = false
	state = &"run"


func is_sliding() -> bool:
	return state == &"roll" and roll_dir == facing


## A roll keeps falling (it never floats) and only ends where there is room to stand.
func _step_roll(input: MotorInput, on_floor: bool, dt: float) -> void:
	var phys := Tuning.PHYS
	_roll_time -= dt
	velocity.x = roll_dir * phys.rollSpeed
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
