extends RefCounted

var t

const DT := 1.0 / 60.0
var P: Dictionary = Tuning.PHYS


func _step(motor: PlayerMotor, input: MotorInput, on_floor: bool, wall_dir := 0, count := 1) -> void:
	for i in count:
		motor.step(input, on_floor, wall_dir, DT)
		input.jump_pressed = false
		input.roll_pressed = false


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
	t.eq(outside.velocity.y, -P.doubleJumpSpeed, "after coyote time the press is the double jump")
	t.eq(outside.air_jumps_left, 0, "which spends the wings")
	_step(outside, input, false)
	t.ok(outside.velocity.y > -P.doubleJumpSpeed, "no third jump")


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


func test_roll_speed_and_invulnerability() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true  # a dodge with a direction is a slide
	input.roll_pressed = true
	_step(motor, input, true)
	t.eq(motor.velocity.x, motor.facing * P.rollSpeed, "roll speed")
	t.ok(motor.roll_invulnerable, "invulnerable at the start of a roll")
	t.eq(motor.state, &"roll", "roll state")
	t.ok(motor.is_low(), "a roll is low")
	_step(motor, input, true, 0, int(P.rollTime / DT) + 1)
	t.ok(not motor.roll_invulnerable, "invulnerability ends with the roll")
	t.ok(motor.state != &"roll", "the roll ends")


func test_roll_continues_under_a_low_ceiling() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true  # a dodge with a direction is a slide
	input.roll_pressed = true
	_step(motor, input, true)
	input.blocked_above = true
	_step(motor, input, true, 0, int(P.rollTime / DT) + 10)
	t.eq(motor.state, &"roll", "no room to stand: still rolling")
	input.blocked_above = false
	_step(motor, input, true, 0, 2)
	t.ok(motor.state != &"roll", "stands up once there is headroom")


func test_crouch_stops_and_turns_without_moving() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.down = true
	input.left = true
	_step(motor, input, true, 0, 30)
	t.eq(motor.state, &"crouch", "down on the floor crouches")
	t.eq(motor.velocity.x, 0.0, "no walking while crouched")
	t.eq(motor.facing, -1, "but turns")


func test_rooted_swing_holds_the_feet() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true
	motor.rooted = true
	input.jump_pressed = true
	_step(motor, input, true, 0, 10)
	t.eq(motor.velocity.x, 0.0, "no run while rooted")
	t.ok(motor.velocity.y >= 0.0, "no jump while rooted")


func test_without_the_griffes_a_wall_is_only_a_wall() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.right = true
	_step(motor, input, false, 1, 30)
	t.ok(motor.state != &"wall", "no grip")
	t.ok(motor.velocity.y > P.wallClingSpeed * 4.0, "she falls along it")
	input.jump_pressed = true
	motor.max_air_jumps = 0
	_step(motor, input, false, 1)
	t.ok(motor.velocity.x >= 0.0, "and cannot jump off it")


func test_a_wall_jump_pushes_away_from_the_start() -> void:
	var motor := PlayerMotor.new()
	motor.climbs = true
	var input := MotorInput.new()
	input.right = true
	input.jump_held = true
	_step(motor, input, false, 1, 10)
	input.jump_pressed = true
	_step(motor, input, false, 1)
	t.eq(motor.velocity, Vector2(-P.wallJumpX, -P.wallJumpY), "wall jump pushes away")


func test_the_griffes_slow_the_slide_down_a_wall() -> void:
	var motor := PlayerMotor.new()
	motor.climbs = true
	var input := MotorInput.new()
	input.right = true
	_step(motor, input, false, 1, 30)
	t.ok(motor.velocity.y <= P.wallClingSpeed, "she barely slides")
	t.eq(motor.state, &"wall", "she grips the wall")


func test_a_dodge_with_no_direction_hops_back() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.roll_pressed = true
	_step(motor, input, true)
	t.eq(motor.state, &"backhop", "a hop")
	t.ok(motor.velocity.x < 0.0 and motor.velocity.y < 0.0, "up and away from where she faces")
	t.ok(motor.roll_invulnerable, "dodging the blow")
	_step(motor, input, false, 0, 5)
	t.eq(motor.facing, 1, "still facing the foe")
	t.eq(motor.state, &"backhop", "still hopping in the air")
	input.roll_pressed = true
	_step(motor, input, false)
	t.eq(motor.state, &"roll", "pressed again, the hop becomes a tumble")
	t.eq(motor.roll_dir, -1, "backwards")
	t.eq(motor.facing, 1, "without turning round")


func test_a_hop_off_a_ledge_gives_the_stick_back() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.roll_pressed = true
	_step(motor, input, true)
	_step(motor, input, false, 0, int(P.backhopTime / DT) + 2)
	t.ok(motor.state != &"backhop", "still falling, the hop is over")
	input.right = true
	_step(motor, input, false, 0, 10)
	t.ok(motor.velocity.x > 0.0, "and she steers again")


func test_a_dodge_in_the_air_dashes_once() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	_step(motor, input, true)
	input.roll_pressed = true
	_step(motor, input, false)
	t.eq(motor.state, &"dash", "a dash")
	t.eq(motor.velocity, Vector2(P.airDashSpeed, 0.0), "flat and fast")
	_step(motor, input, false, 0, int(P.airDashTime / DT) + 2)
	t.eq(motor.state, &"fall", "then a fall")
	input.roll_pressed = true
	_step(motor, input, false)
	t.ok(motor.state != &"dash", "only once per jump")
	_step(motor, input, true, 0, int(P.rollCooldown / DT) + 1)
	_step(motor, input, false)
	input.roll_pressed = true
	_step(motor, input, false)
	t.eq(motor.state, &"dash", "the floor gives it back")


func test_dashes_need_a_breath_between_them() -> void:
	var motor := PlayerMotor.new()
	motor.air_dashes = 2
	var input := MotorInput.new()
	_step(motor, input, true)
	input.roll_pressed = true
	_step(motor, input, false)
	_step(motor, input, false, 0, int(P.airDashTime / DT) + 1)
	input.roll_pressed = true
	_step(motor, input, false)
	t.ok(motor.state != &"dash", "not straight out of the last one")
	_step(motor, input, false, 0, int(P.dodgeRest / DT) + 1)
	input.roll_pressed = true
	_step(motor, input, false)
	t.eq(motor.state, &"dash", "a moment later, the second dash")


func test_down_held_while_falling_dives() -> void:
	var plain := PlayerMotor.new()
	var diving := PlayerMotor.new()
	var down := MotorInput.new()
	down.down = true
	_step(plain, MotorInput.new(), false, 0, 30)
	_step(diving, down, false, 0, 30)
	t.ok(diving.velocity.y > plain.velocity.y, "she falls faster with down held (%d > %d)" % [diving.velocity.y, plain.velocity.y])
	t.ok(diving.velocity.y <= P.maxFall * P.diveFallMul, "up to a steeper cap")


func test_the_iron_ball_plunges_her_straight_down() -> void:
	var motor := PlayerMotor.new()
	var input := MotorInput.new()
	input.down = true
	input.roll_pressed = true
	input.right = true
	_step(motor, input, false)
	t.ok(motor.state != &"plunge", "without the Bailli's ball, no plunge")
	motor = PlayerMotor.new()
	motor.plunges = true
	input.roll_pressed = true
	_step(motor, input, false)
	t.eq(motor.state, &"plunge", "down and Roulade in the air: she drops")
	input.roll_pressed = false
	_step(motor, input, false, 0, 5)
	t.eq(motor.velocity, Vector2(0.0, P.plungeSpeed), "straight down, nothing steers it")
	_step(motor, input, true)
	t.ok(motor.plunge_landed and motor.state != &"plunge", "the floor stops it, and it strikes")
