class_name Player
extends CharacterBody2D

signal died
signal hit_enemy(enemy: Node)

const HAZARD_LAYER := 1 << 5
const KNOCKBACK_TIME := 0.16
const HURT_POP := -140.0
const BODY_SIZE := Vector2(10, 14)

var health := Health.new()
var motor := PlayerMotor.new()

var _dead := false
var _knockback_x := 0.0
var _knockback_time := 0.0
var _attack_time := 0.0
var _attack_cooldown := 0.0
var _attack_down := false
var _swing_hits: Array[Node] = []
var _bouncing := false

@onready var _camera: Camera2D = $Camera2D
@onready var _sprite: ColorRect = $Sprite
@onready var _hitbox: Area2D = $AttackHitbox
@onready var _hitbox_shape: CollisionShape2D = $AttackHitbox/Shape
@onready var _slash: ColorRect = $AttackHitbox/Slash


func _ready() -> void:
	_hitbox.monitoring = false
	_slash.visible = false


func _process(_delta: float) -> void:
	_camera.offset = GameFeel.shake_offset


## Skips the camera glide after a teleport.
func snap_camera() -> void:
	_camera.reset_smoothing()


## Room bounds in world pixels.
func set_camera_limits(bounds: Rect2i) -> void:
	_camera.limit_left = bounds.position.x
	_camera.limit_top = bounds.position.y
	_camera.limit_right = bounds.end.x
	_camera.limit_bottom = bounds.end.y


func hurt(amount: int, from_x: float) -> void:
	if _dead or motor.dash_invulnerable or not health.damage(amount):
		return
	var away := signf(global_position.x - from_x)
	_knockback_x = (away if away != 0.0 else -motor.facing) * Tuning.COMBAT.knockback
	_knockback_time = KNOCKBACK_TIME
	motor.velocity.y = HURT_POP
	velocity = motor.velocity + Vector2(_knockback_x, 0.0)
	GameFeel.shake(4.0, 0.2)
	if health.is_dead():
		_dead = true
		died.emit()


func respawn_at(pos: Vector2) -> void:
	health = Health.new()
	motor.velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	_knockback_time = 0.0
	_bouncing = false
	_end_attack()
	_dead = false
	global_position = pos
	snap_camera()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	health.tick(delta)
	_sprite.visible = health.iframes <= 0.0 or int(health.iframes * 20.0) % 2 == 0

	var wall_dir := -int(signf(get_wall_normal().x)) if is_on_wall() else 0
	var facing_before_hurt := motor.facing
	motor.step(_read_input(), is_on_floor(), wall_dir, delta)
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
	_tick_attack(delta)


func _read_input() -> MotorInput:
	var input := MotorInput.new()
	input.left = Input.is_action_pressed(&"move_left")
	input.right = Input.is_action_pressed(&"move_right")
	input.up = Input.is_action_pressed(&"move_up")
	input.down = Input.is_action_pressed(&"move_down")
	input.jump_pressed = Input.is_action_just_pressed(&"jump")
	_bouncing = _bouncing and motor.velocity.y < 0.0
	input.jump_held = Input.is_action_pressed(&"jump") or _bouncing
	input.dash_pressed = Input.is_action_just_pressed(&"dash")
	return input


func _tick_attack(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _attack_time > 0.0:
		_attack_time -= delta
		if _attack_time <= 0.0:
			_end_attack()
		else:
			_resolve_swing()
	elif Input.is_action_just_pressed(&"attack") and _attack_cooldown <= 0.0:
		_start_attack()


func _start_attack() -> void:
	var combat := Tuning.COMBAT
	_attack_time = combat.playerAttackTime
	_attack_cooldown = combat.playerAttackCooldown
	_swing_hits.clear()

	var vertical := int(Input.is_action_pressed(&"move_down") and not is_on_floor()) - int(Input.is_action_pressed(&"move_up"))
	_attack_down = vertical > 0
	var reach: float = combat.playerAttackReach
	var width: float = combat.playerAttackWidth
	var size := Vector2(reach, width)
	var offset := Vector2(motor.facing * (BODY_SIZE.x + reach) / 2.0, 0.0)
	if vertical != 0:
		size = Vector2(width, reach)
		offset = Vector2(0.0, vertical * (BODY_SIZE.y + reach) / 2.0)

	_hitbox_shape.shape.size = size
	_hitbox_shape.position = offset
	_slash.size = size
	_slash.position = offset - size / 2.0
	_slash.visible = true
	_hitbox.monitoring = true


func _end_attack() -> void:
	_attack_time = 0.0
	_hitbox.set_deferred(&"monitoring", false)
	_slash.visible = false


func _resolve_swing() -> void:
	for target in _hitbox.get_overlapping_bodies() + _hitbox.get_overlapping_areas():
		if target in _swing_hits:
			continue
		_swing_hits.append(target)
		if target.has_method(&"take_hit"):
			target.take_hit(Tuning.COMBAT.playerAttackDamage, global_position.x)
			hit_enemy.emit(target)
			GameFeel.hit_stop()
		elif not _is_hazard(target):
			continue
		if _attack_down and not is_on_floor():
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
