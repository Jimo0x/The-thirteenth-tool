extends RefCounted

var t

const DT := 1.0 / 60.0
var P: Dictionary = Tuning.PHYS


func _step(motor: PlayerMotor, input: MotorInput, on_floor: bool, wall_dir := 0, count := 1) -> void:
	for i in count:
		motor.step(input, on_floor, wall_dir, DT)
		input.jump_pressed = false
		input.dash_pressed = false


func test_gravity_accelerates_fall() -> void:
	var motor := PlayerMotor.new()
	_step(motor, MotorInput.new(), false, 0, 10)
	t.ok(motor.velocity.y > 0.0, "falls downward")
	t.ok(motor.velocity.y <= P.maxFall, "capped at maxFall")


func test_run_accelerates_and_sets_facing() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.left = true
	_step(motor, input, true, 0, 30)
	t.near(motor.velocity.x, -P.runSpeed, 1.0, "reaches run speed")
	t.eq(motor.facing, -1, "faces left")


func test_jump_from_ground() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.jump_held = true
	input.jump_pressed = true
	_step(motor, input, true)
	t.eq(motor.velocity.y, -P.jumpSpeed, "jump impulse")


func test_coyote_jump() -> void:
	var inside := PlayerMotor.new()
	var input := MotorInput.new()
	input.jump_held = true
	_step(inside, input, true)
	_step(inside, input, false, 0, 3)
	input.jump_pressed = true
	_step(inside, input, false)
	t.ok(inside.velocity.y < 0.0, "jumps within coyote time")

	var outside := PlayerMotor.new()
	_step(outside, input, true)
	_step(outside, input, false, 0, 8)
	input.jump_pressed = true
	_step(outside, input, false)
	t.ok(outside.velocity.y > 0.0, "no jump after coyote time")


func test_jump_buffer() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.jump_held = true
	input.jump_pressed = true
	_step(motor, input, false)
	_step(motor, input, false, 0, 2)
	_step(motor, input, true)
	t.ok(motor.velocity.y < 0.0, "buffered jump fires on landing")


func test_variable_jump_cut() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.jump_held = true
	input.jump_pressed = true
	_step(motor, input, true)
	input.jump_held = false
	_step(motor, input, false)
	t.near(motor.velocity.y, -P.jumpSpeed * P.jumpCutMul, 20.0, "cut on release")


func test_dash_speed_and_invulnerability() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.dash_pressed = true
	_step(motor, input, true)
	t.eq(motor.velocity.x, motor.facing * P.dashSpeed, "dash speed")
	t.ok(motor.dash_invulnerable, "invulnerable while dashing")
	t.eq(motor.state, &"dash", "dash state")
	_step(motor, input, true, 0, 10)
	t.ok(not motor.dash_invulnerable, "invulnerability ends with dash")


func test_wall_slide_caps_fall() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true
	_step(motor, input, false, 1, 60)
	t.ok(motor.velocity.y <= P.wallSlideSpeed, "slide speed capped")
	t.eq(motor.state, &"wall", "wall state")


func test_wall_jump_locked_by_default() -> void:
	var locked := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true
	input.jump_held = true
	_step(locked, input, false, 1, 10)
	input.jump_pressed = true
	_step(locked, input, false, 1)
	t.ok(locked.velocity.y > -P.wallJumpY, "no wall jump when locked")

	var unlocked: PlayerMotor = PlayerMotor.new()
	unlocked.wall_jump_unlocked = true
	_step(unlocked, input, false, 1, 10)
	input.jump_pressed = true
	_step(unlocked, input, false, 1)
	t.eq(unlocked.velocity, Vector2(-P.wallJumpX, -P.wallJumpY), "wall jump pushes away")
