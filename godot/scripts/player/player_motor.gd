class_name PlayerMotor
extends RefCounted
# Pure movement logic (no nodes): the body calls step(), then move_and_slide() with velocity.

var velocity := Vector2.ZERO
var facing := 1
var state := &"fall"
var wall_jump_unlocked := false
var dash_invulnerable := false

var _coyote := 0.0
var _jump_buffer := 0.0
var _dash_time := 0.0
var _dash_cooldown := 0.0


## wall_dir: -1 / 0 / 1 = side of the wall being touched.
func step(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void:
	_dash_cooldown = maxf(0.0, _dash_cooldown - dt)
	if _dash_time > 0.0:
		_step_dash(dt)
	else:
		_step_normal(input, on_floor, wall_dir, dt)


func _step_normal(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void:
	var phys := Tuning.PHYS
	var want := int(input.right) - int(input.left)
	if want != 0:
		facing = want

	var accel: float = (phys.runAccel if want != 0 else phys.runDecel) if on_floor else phys.airAccel
	velocity.x = move_toward(velocity.x, want * phys.runSpeed, accel * dt)
	velocity.y = minf(velocity.y + phys.gravity * dt, phys.maxFall)

	var on_wall := not on_floor and wall_dir != 0 and want == wall_dir
	if on_wall and velocity.y > 0.0:
		velocity.y = minf(velocity.y, phys.wallSlideSpeed)

	_coyote = phys.coyoteTime if on_floor else maxf(0.0, _coyote - dt)
	_jump_buffer = phys.jumpBuffer if input.jump_pressed else maxf(0.0, _jump_buffer - dt)

	var wall_sliding := on_wall and velocity.y > 0.0
	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = -phys.jumpSpeed
		_jump_buffer = 0.0
		_coyote = 0.0
	elif _jump_buffer > 0.0 and wall_sliding and wall_jump_unlocked:
		velocity = Vector2(-wall_dir * phys.wallJumpX, -phys.wallJumpY)
		facing = -wall_dir
		_jump_buffer = 0.0
		wall_sliding = false

	if not input.jump_held and velocity.y < 0.0:
		velocity.y *= phys.jumpCutMul

	if input.dash_pressed and _dash_cooldown <= 0.0:
		_dash_time = phys.dashTime
		_dash_cooldown = phys.dashCooldown
		dash_invulnerable = true
		velocity = Vector2(facing * phys.dashSpeed, 0.0)
		state = &"dash"
		return

	if wall_sliding:
		state = &"wall"
	elif not on_floor:
		state = &"jump" if velocity.y < 0.0 else &"fall"
	else:
		state = &"run" if want != 0 else &"idle"


func _step_dash(dt: float) -> void:
	_dash_time -= dt
	velocity = Vector2(facing * Tuning.PHYS.dashSpeed, 0.0)
	if _dash_time > 0.0:
		return
	dash_invulnerable = false
	velocity.x *= 0.4
	state = &"fall"
