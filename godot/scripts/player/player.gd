class_name Player
extends CharacterBody2D

signal died
## The death animation is over; Game respawns the player then.
signal death_finished
signal hit_enemy(enemy: Node)

const HAZARD_LAYER := 1 << 5
const WORLD_LAYER := 1
const KNOCKBACK_TIME := 0.16
const HURT_POP := -160.0
## Standing body; rolling and crouching use LOW_SIZE with the feet kept in place.
const BODY_SIZE := Vector2(12, 32)
const LOW_SIZE := Vector2(12, 14)
const HERO := "res://assets/gothicvania/hero/"
## One strip per animation; see assets/gothicvania/README.md.
static var ANIMS := [
	{name = &"idle", texture = load(HERO + "idle.png"), count = 4, fps = 6.0, loop = true},
	{name = &"run", texture = load(HERO + "run.png"), count = 12, fps = 18.0, loop = true},
	{name = &"jump", texture = load(HERO + "jump.png"), count = 5, take = 3, fps = 12.0, loop = false, align = &"center"},
	{name = &"fall", texture = load(HERO + "jump.png"), count = 5, first = 4, fps = 1.0, loop = true, align = &"center"},
	{name = &"roll", texture = load(HERO + "jump.png"), count = 5, first = 2, take = 2, fps = 14.0, loop = true, align = &"center"},
	{name = &"land", texture = load(HERO + "crouch.png"), count = 3, take = 2, fps = 18.0, loop = false},
	{name = &"crouch", texture = load(HERO + "crouch.png"), count = 3, fps = 20.0, loop = false},
	{name = &"attack_1", texture = load(HERO + "attack.png"), count = 6, fps = 20.0, loop = false},
	{name = &"attack_2", texture = load(HERO + "attack.png"), count = 6, first = 1, fps = 20.0, loop = false},
	{name = &"attack_3", texture = load(HERO + "jump-attack.png"), count = 6, fps = 15.0, loop = false, align = &"center"},
	{name = &"attack_air", texture = load(HERO + "jump-attack.png"), count = 6, fps = 18.0, loop = false, align = &"center"},
	{name = &"attack_crouch", texture = load(HERO + "crouch-slash.png"), count = 4, fps = 18.0, loop = false},
	{name = &"hurt", texture = load(HERO + "hurt.png"), count = 3, fps = 14.0, loop = false},
	{name = &"death", texture = load(HERO + "hurt.png"), count = 3, fps = 5.0, loop = false},
]
## Played to their last frame once started, unless an overriding animation takes over.
const ONE_SHOTS: Array[StringName] = [&"land"]
## Hitbox (size, centre offset for a hero facing right) per swing.
const SWINGS := {
	&"attack_1": [Vector2(36, 30), Vector2(22, -4)],
	&"attack_2": [Vector2(36, 30), Vector2(22, -4)],
	&"attack_3": [Vector2(48, 40), Vector2(24, -6)],
	&"attack_air": [Vector2(44, 40), Vector2(18, -4)],
	&"attack_pogo": [Vector2(26, 28), Vector2(0, 24)],
	&"attack_crouch": [Vector2(40, 14), Vector2(24, 8)],
}
const FINISHER_HOP := Vector2(90.0, -150.0)
const LAND_SQUASH := Vector2(1.15, 0.85)
const SQUASH_RECOVERY := 2.5
const RUN_DUST_INTERVAL := 0.2
const AFTERIMAGE_INTERVAL := 0.035
const DEATH_FADE := 0.6
const LOOK_AHEAD := 28.0
const LOOK_AHEAD_SPEED := 3.0

var health := Health.new()
var motor := PlayerMotor.new()
var room: Room

var _dead := false
var _knockback_x := 0.0
var _knockback_time := 0.0
## Current swing: an entry of SWINGS, or &"" when not attacking.
var _swing := &""
var _swing_left := 0.0
var _swing_length := 0.0
var _swing_damage := 0
var _swing_hits: Array[Node] = []
var _combo_index := 0
var _combo_queued := false
var _combo_grace := 0.0
var _bouncing := false
var _was_on_floor := true
var _run_dust_time := 0.0
var _afterimage_time := 0.0

@onready var _camera: Camera2D = $Camera2D
@onready var _shape: CollisionShape2D = $Shape
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hitbox: Area2D = $AttackHitbox
@onready var _hitbox_shape: CollisionShape2D = $AttackHitbox/Shape


func _ready() -> void:
	$Glow.texture = Ambience.light_texture()
	_hitbox.monitoring = false
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_SIZE.y)
	_sprite.position = Vector2(0, BODY_SIZE.y / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	_sprite.animation_finished.connect(func() -> void:
		if _dead and _sprite.animation == &"death":
			var fade := create_tween()
			fade.tween_property(_sprite, "modulate:a", 0.0, DEATH_FADE)
			fade.finished.connect(death_finished.emit))


func _process(delta: float) -> void:
	_camera.offset = GameFeel.shake_offset
	_camera.position.x = move_toward(_camera.position.x, motor.facing * LOOK_AHEAD, LOOK_AHEAD * LOOK_AHEAD_SPEED * delta)
	_sprite.scale = _sprite.scale.move_toward(Vector2.ONE, SQUASH_RECOVERY * delta)


## Skips the camera glide after a teleport.
func snap_camera() -> void:
	_camera.position.x = motor.facing * LOOK_AHEAD
	_camera.reset_smoothing()


## Room bounds in world pixels.
func set_camera_limits(bounds: Rect2i) -> void:
	_camera.limit_left = bounds.position.x
	_camera.limit_top = bounds.position.y
	_camera.limit_right = bounds.end.x
	_camera.limit_bottom = bounds.end.y


func is_dead() -> bool:
	return _dead


func hurt(amount: int, from_x: float) -> void:
	if _dead or motor.roll_invulnerable or not health.damage(amount):
		return
	var away := signf(global_position.x - from_x)
	_knockback_x = (away if away != 0.0 else -motor.facing) * Tuning.COMBAT.knockback
	_knockback_time = KNOCKBACK_TIME
	_end_swing()
	_combo_index = 0
	motor.velocity.y = HURT_POP
	velocity = motor.velocity + Vector2(_knockback_x, 0.0)
	GameFeel.shake(4.0, 0.2)
	GameFeel.hit_stop(0.05)
	if health.is_dead():
		_die()


## The body stays where it fell, deaf to input and damage, until death_finished.
func _die() -> void:
	_dead = true
	_end_swing()
	_knockback_time = 0.0
	motor.velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	_sprite.visible = true
	_sprite.play(&"death")
	died.emit()


func respawn_at(pos: Vector2) -> void:
	health = Health.new()
	motor = PlayerMotor.new()
	velocity = Vector2.ZERO
	_knockback_time = 0.0
	_bouncing = false
	_end_swing()
	_combo_index = 0
	_dead = false
	_sprite.modulate.a = 1.0
	_set_low(false)
	global_position = pos
	snap_camera()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	health.tick(delta)
	_sprite.visible = health.iframes <= 0.0 or int(health.iframes * 20.0) % 2 == 0

	var wall_dir := -int(signf(get_wall_normal().x)) if is_on_wall() else 0
	var facing_before_hurt := motor.facing
	var state_before := motor.state
	var input := _read_input()
	motor.rooted = is_on_floor() and _swing in [&"attack_1", &"attack_2", &"attack_crouch"]
	motor.step(input, is_on_floor(), wall_dir, delta)
	if motor.state == &"roll":
		_end_swing()
	_set_low(motor.is_low())
	# Knockback is added on top of the motor velocity, like the JS version.
	var knockback := 0.0
	if _knockback_time > 0.0:
		_knockback_time -= delta
		knockback = _knockback_x
		motor.facing = facing_before_hurt
	velocity = motor.velocity + Vector2(knockback, 0.0)
	move_and_slide()
	motor.velocity = velocity
	if not is_on_wall():
		motor.velocity.x -= knockback
	# After the move so the bounce set here is not altered by this frame's gravity.
	_tick_attack(input, delta)
	_tick_effects(state_before, delta)
	_was_on_floor = is_on_floor()
	_animate()


func _read_input() -> MotorInput:
	var input := MotorInput.new()
	input.left = Input.is_action_pressed(&"move_left")
	input.right = Input.is_action_pressed(&"move_right")
	input.up = Input.is_action_pressed(&"move_up")
	input.down = Input.is_action_pressed(&"move_down")
	input.jump_pressed = Input.is_action_just_pressed(&"jump")
	_bouncing = _bouncing and motor.velocity.y < 0.0
	input.jump_held = Input.is_action_pressed(&"jump") or _bouncing
	input.roll_pressed = Input.is_action_just_pressed(&"dash")
	input.blocked_above = motor.is_low() and not _has_headroom()
	return input


func _has_headroom() -> bool:
	var probe := RectangleShape2D.new()
	probe.size = BODY_SIZE - Vector2(2, 2)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = WORLD_LAYER
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _set_low(low: bool) -> void:
	var size := LOW_SIZE if low else BODY_SIZE
	if _shape.shape.size == size:
		return
	_shape.shape.size = size
	_shape.position.y = (BODY_SIZE.y - size.y) / 2.0


func _tick_effects(state_before: StringName, delta: float) -> void:
	var feet := global_position + Vector2(0.0, BODY_SIZE.y / 2.0)
	if is_on_floor() and not _was_on_floor:
		_sprite.scale = LAND_SQUASH
		Dust.spawn(get_parent(), feet, &"land")
		_play_once(&"land")
	elif _was_on_floor and not is_on_floor() and velocity.y < 0.0:
		Dust.spawn(get_parent(), feet, &"jump")
	if motor.state == &"roll" and state_before != &"roll" and _was_on_floor:
		Dust.spawn(get_parent(), feet, &"dash")

	if is_on_floor() and motor.state == &"run":
		_run_dust_time -= delta
		if _run_dust_time <= 0.0:
			Dust.spawn(get_parent(), feet, &"run")
			_run_dust_time = RUN_DUST_INTERVAL
	else:
		_run_dust_time = 0.0

	if motor.state == &"roll":
		_afterimage_time -= delta
		if _afterimage_time <= 0.0:
			Afterimage.spawn(get_parent(), _sprite)
			_afterimage_time = AFTERIMAGE_INTERVAL
	else:
		_afterimage_time = 0.0


func _animate() -> void:
	_sprite.flip_h = motor.facing < 0
	var animation := _current_animation()
	if _sprite.animation != animation:
		_sprite.play(animation)


func _current_animation() -> StringName:
	var overriding := _overriding_animation()
	if overriding != &"":
		return overriding
	# Moving off cuts a landing short.
	if _sprite.is_playing() and _sprite.animation in ONE_SHOTS:
		if is_on_floor() and motor.state != &"run":
			return _sprite.animation
	if motor.state == &"wall":
		return &"fall"  # the hero strips have no wall slide
	return motor.state


func _overriding_animation() -> StringName:
	if _knockback_time > 0.0:
		return &"hurt"
	if _swing != &"":
		return &"attack_air" if _swing == &"attack_pogo" else _swing
	if motor.state == &"roll":
		return &"roll"
	return &""


func _play_once(animation: StringName) -> void:
	if _overriding_animation() != &"":
		return
	_sprite.play(animation)
	_sprite.frame = 0


func _tick_attack(input: MotorInput, delta: float) -> void:
	var pressed := Input.is_action_just_pressed(&"attack")
	if _swing == &"":
		_combo_grace = maxf(0.0, _combo_grace - delta)
		if _combo_grace <= 0.0:
			_combo_index = 0
		if pressed and motor.state != &"roll" and _knockback_time <= 0.0:
			_start_swing(input)
		return

	_swing_left -= delta
	if pressed and _swing_left <= Tuning.COMBAT.comboBuffer:
		_combo_queued = true
	var progress := 1.0 - _swing_left / _swing_length
	_hitbox.monitoring = progress >= Tuning.COMBAT.activeFrom and progress <= Tuning.COMBAT.activeTo
	if _hitbox.monitoring:
		_resolve_swing()
	if _swing_left > 0.0:
		return
	var queued := _combo_queued
	_end_swing()
	if queued:
		_start_swing(input)


func _start_swing(input: MotorInput) -> void:
	var combat := Tuning.COMBAT
	_combo_queued = false
	_swing_hits.clear()
	if not is_on_floor():
		_swing = &"attack_pogo" if input.down else &"attack_air"
		_swing_length = combat.airTime
		_swing_damage = combat.airDamage
	elif motor.state == &"crouch":
		_swing = &"attack_crouch"
		_swing_length = combat.crouchTime
		_swing_damage = combat.crouchDamage
	else:
		_swing = [&"attack_1", &"attack_2", &"attack_3"][_combo_index]
		_swing_length = combat.comboTime[_combo_index]
		_swing_damage = combat.comboDamage[_combo_index]
		_combo_index = (_combo_index + 1) % 3
		_combo_grace = combat.comboGrace
		if _swing == &"attack_3":
			motor.velocity = Vector2(motor.facing * FINISHER_HOP.x, FINISHER_HOP.y)
			velocity = motor.velocity
	_swing_left = _swing_length
	var box: Array = SWINGS[_swing]
	_hitbox_shape.shape.size = box[0]
	_hitbox_shape.position = Vector2(box[1].x * motor.facing, box[1].y)
	_sprite.play(_overriding_animation())
	_sprite.frame = 0  # a repeated swing restarts its animation


func _end_swing() -> void:
	_swing = &""
	_swing_left = 0.0
	_combo_queued = false
	_hitbox.set_deferred(&"monitoring", false)


func _resolve_swing() -> void:
	for target in _hitbox.get_overlapping_bodies() + _hitbox.get_overlapping_areas():
		if target in _swing_hits:
			continue
		_swing_hits.append(target)
		if target.has_method(&"take_hit"):
			target.take_hit(_swing_damage, global_position.x)
			if target.is_in_group(&"enemy"):
				hit_enemy.emit(target)
				GameFeel.hit_stop(0.09 if _swing == &"attack_3" else 0.05)
				GameFeel.shake(2.0 if _swing != &"attack_3" else 4.0, 0.12)
		elif not _is_hazard(target):
			continue
		if _swing == &"attack_pogo":
			motor.velocity.y = -Tuning.PHYS.jumpSpeed * 0.85
			velocity.y = motor.velocity.y
			_bouncing = true  # keeps the variable-jump cut from eating the bounce


func _is_hazard(target: Node) -> bool:
	if target is TileMapLayer:
		var tile_set: TileSet = target.tile_set
		if tile_set == null:
			return false
		for layer in tile_set.get_physics_layers_count():
			if tile_set.get_physics_layer_collision_layer(layer) & HAZARD_LAYER:
				return true
		return false
	return target.collision_layer & HAZARD_LAYER != 0
