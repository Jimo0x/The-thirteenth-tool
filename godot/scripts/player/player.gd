class_name Player
extends CharacterBody2D

signal died
## The death animation is over; Game respawns the player then.
signal death_finished
signal hit_enemy(enemy: Node)

const HAZARD_LAYER := 1 << 5
const KNOCKBACK_TIME := 0.16
const HURT_POP := -140.0
const BODY_SIZE := Vector2(10, 14)
const SHADOW_LAYER := 1 << 2
const HEAL_MAX_SPEED := 6.0
const SHEET := preload("res://assets/sprites/player.png")
const FRAME := Vector2i(32, 32)
## Row order of player.png; see assets/sprites/README.md.
const ANIMS := [
	[&"idle", 6, 6.0, true], [&"run", 8, 14.0, true], [&"jump", 3, 12.0, false], [&"fall", 3, 10.0, true],
	[&"land", 3, 16.0, false], [&"attack_side", 5, 20.0, false], [&"attack_up", 5, 20.0, false],
	[&"attack_down", 5, 20.0, false], [&"dash", 4, 20.0, false], [&"hurt", 3, 12.0, false],
	[&"heal", 6, 8.0, true], [&"steal", 4, 12.0, false], [&"shadow_power", 4, 14.0, false],
	[&"death", 8, 10.0, false],
]
## Played to their last frame once started, unless an overriding animation takes over.
const ONE_SHOTS: Array[StringName] = [&"land", &"attack_side", &"attack_up", &"attack_down", &"steal", &"shadow_power"]
const LAND_SQUASH := Vector2(1.25, 0.75)
const SQUASH_RECOVERY := 2.5
const RUN_DUST_INTERVAL := 0.18
const AFTERIMAGE_INTERVAL := 0.03

var health := Health.new()
var motor := PlayerMotor.new()
var darkness := DarknessGauge.new()
## Set by Game; the room whose lights and walls decide whether the player is lit.
var room: Room
var stolen: StolenShadow

var _dead := false
var _knockback_x := 0.0
var _knockback_time := 0.0
var _attack_time := 0.0
var _attack_cooldown := 0.0
var _attack_down := false
var _swing_hits: Array[Node] = []
var _bouncing := false
var _lit := false
var _heal_progress := 0.0
var _attack_animation := &"attack_side"
var _was_on_floor := true
var _run_dust_time := 0.0
var _afterimage_time := 0.0

@onready var _camera: Camera2D = $Camera2D
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hitbox: Area2D = $AttackHitbox
@onready var _hitbox_shape: CollisionShape2D = $AttackHitbox/Shape
@onready var _slash: Sprite2D = $AttackHitbox/Slash
@onready var _smoke: CPUParticles2D = $Smoke


func _ready() -> void:
	_hitbox.monitoring = false
	_slash.visible = false
	_sprite.sprite_frames = SpriteSheet.build(SHEET, FRAME, ANIMS)
	_sprite.play(&"idle")
	_sprite.animation_finished.connect(func() -> void:
		if _dead and _sprite.animation == &"death":
			death_finished.emit())


func _process(delta: float) -> void:
	_camera.offset = GameFeel.shake_offset
	_sprite.scale = _sprite.scale.move_toward(Vector2.ONE, SQUASH_RECOVERY * delta)


## Skips the camera glide after a teleport.
func snap_camera() -> void:
	_camera.reset_smoothing()


## Room bounds in world pixels.
func set_camera_limits(bounds: Rect2i) -> void:
	_camera.limit_left = bounds.position.x
	_camera.limit_top = bounds.position.y
	_camera.limit_right = bounds.end.x
	_camera.limit_bottom = bounds.end.y


## False when no light reaches the player or they are pressed against a projected shadow.
func is_lit() -> bool:
	if room == null or _touches_shadow():
		return false
	var shadow_world: ShadowWorld = room.get_node_or_null("ShadowWorld")
	if shadow_world == null:
		return false
	var lights: Array[Dictionary] = []
	var reach := Rect2(global_position, Vector2.ZERO)
	for light in shadow_world.lights():
		lights.append(LightExposure.from_node(light))
		reach = reach.expand(light.global_position)
	return LightExposure.is_lit(global_position, lights, LightExposure.occluders(room, reach))


func _touches_shadow() -> bool:
	var contact := KinematicCollision2D.new()
	for direction in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if not test_move(global_transform, direction, contact):
			continue
		var collider := contact.get_collider()
		if collider is CollisionObject2D and collider.collision_layer & SHADOW_LAYER:
			return true
	return false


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
		_die()


## The body stays where it fell, deaf to input and damage, until death_finished.
func _die() -> void:
	_dead = true
	_end_attack()
	_knockback_time = 0.0
	motor.velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	_smoke.emitting = false
	_sprite.scale = Vector2.ONE
	_sprite.visible = true
	_sprite.play(&"death")
	died.emit()


func respawn_at(pos: Vector2) -> void:
	# A carried prop belongs to the room it came from, not to the new life.
	for carried in find_children("*", "Interactable", false, false):
		carried.free()
	health = Health.new()
	darkness.reset()
	stolen = null
	_heal_progress = 0.0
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
	if Input.is_action_just_pressed(&"move_up"):
		_interact_with_nearest()
	if Input.is_action_just_pressed(&"steal"):
		_steal_nearest_wisp()
	if Input.is_action_just_pressed(&"shadow_power"):
		_use_shadow_power()
	_lit = is_lit()
	_smoke.emitting = _lit
	if _take_light_damage(delta):
		return
	_sprite.visible = health.iframes <= 0.0 or int(health.iframes * 20.0) % 2 == 0

	var wall_dir := -int(signf(get_wall_normal().x)) if is_on_wall() else 0
	var facing_before_hurt := motor.facing
	var state_before := motor.state
	var input := _read_input()
	_tick_heal(input, delta)
	motor.step(input, is_on_floor(), wall_dir, delta)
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
	_tick_effects(state_before, delta)
	_was_on_floor = is_on_floor()
	_animate()


func _tick_effects(state_before: StringName, delta: float) -> void:
	var feet := global_position + Vector2(0.0, BODY_SIZE.y / 2.0)
	if is_on_floor() and not _was_on_floor:
		_sprite.scale = LAND_SQUASH
		Dust.spawn(get_parent(), feet, &"land")
		_play_once(&"land")
	elif _was_on_floor and not is_on_floor() and velocity.y < 0.0:
		Dust.spawn(get_parent(), feet, &"jump")
	if motor.state == &"dash" and state_before != &"dash" and _was_on_floor:
		Dust.spawn(get_parent(), feet, &"dash")

	if is_on_floor() and motor.state == &"run":
		_run_dust_time -= delta
		if _run_dust_time <= 0.0:
			Dust.spawn(get_parent(), feet, &"run")
			_run_dust_time = RUN_DUST_INTERVAL
	else:
		_run_dust_time = 0.0

	if motor.state == &"dash":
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
	# Moving off cuts a landing short; the other one-shots are deliberate and play out.
	if _sprite.is_playing() and _sprite.animation in ONE_SHOTS:
		if _sprite.animation != &"land" or (is_on_floor() and motor.state != &"run"):
			return _sprite.animation
	if motor.state == &"wall":
		return &"fall"  # the sheet has no wall-slide row
	return motor.state


func _overriding_animation() -> StringName:
	if _knockback_time > 0.0:
		return &"hurt"
	if _attack_time > 0.0:
		return _attack_animation
	if _heal_progress > 0.0:
		return &"heal"
	if motor.state == &"dash":
		return &"dash"
	return &""


func _play_once(animation: StringName) -> void:
	if _overriding_animation() != &"":
		return
	_sprite.play(animation)
	_sprite.frame = 0


## A carried prop (a child of the player) is always the one used, so it can be put down anywhere.
func _interact_with_nearest() -> void:
	var carried := find_children("*", "Interactable", false, false)
	if not carried.is_empty():
		carried[0].interacted.emit(self)
		return
	var nearest: Interactable
	for interactable: Interactable in get_tree().get_nodes_in_group(&"interactable"):
		if not interactable.overlaps_body(self):
			continue
		if nearest == null or interactable.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = interactable
	if nearest != null:
		nearest.interacted.emit(self)


func _steal_nearest_wisp() -> void:
	var nearest: ShadowWisp
	for wisp: ShadowWisp in get_tree().get_nodes_in_group(&"shadow_wisp"):
		if not wisp.overlaps_body(self):
			continue
		if nearest == null or wisp.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = wisp
	if nearest == null:
		return
	var power := nearest.absorb()
	if power != &"":
		stolen = StolenShadow.of(power)
		_play_once(&"steal")


func _use_shadow_power() -> void:
	if stolen == null or not stolen.use():
		return
	_play_once(&"shadow_power")
	match stolen.power:
		&"flash":
			_flash()
		_:
			push_error("Unknown shadow power '%s'. Add it to Player._use_shadow_power()." % stolen.power)


func _flash() -> void:
	add_child(FlashRing.new())
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if enemy is Enemy and enemy.global_position.distance_to(global_position) <= Tuning.STEAL.flash_radius:
			enemy.stun(Tuning.STEAL.flash_stun)


## Light burns without knockback; returns true when it killed the player.
func _take_light_damage(delta: float) -> bool:
	var burn := darkness.tick(delta, _lit)
	if burn == 0 or not health.damage(burn):
		return false
	if health.is_dead():
		_die()
	return health.is_dead()


## Holding down on the ground in the dark heals; the player stays put while doing it.
func _tick_heal(input: MotorInput, delta: float) -> void:
	var holding: bool = input.down and not input.jump_pressed and not input.dash_pressed \
		and is_on_floor() and absf(motor.velocity.x) < HEAL_MAX_SPEED \
		and health.hp < health.max_hp and darkness.can_heal(_lit)
	if not holding:
		_heal_progress = 0.0
		return
	input.left = false
	input.right = false
	_heal_progress += delta
	if _heal_progress < Tuning.DARKNESS.heal_time:
		return
	_heal_progress = 0.0
	darkness.spend_heal()
	health.heal(Tuning.DARKNESS.heal_amount)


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
			var progress: float = 1.0 - _attack_time / Tuning.COMBAT.playerAttackTime
			_slash.frame = mini(int(progress * _slash.hframes), _slash.hframes - 1)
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
	_attack_animation = [&"attack_up", &"attack_side", &"attack_down"][vertical + 1]
	_sprite.play(_attack_animation)
	_sprite.frame = 0  # a repeated swing restarts its animation
	var reach: float = combat.playerAttackReach
	var width: float = combat.playerAttackWidth
	var size := Vector2(reach, width)
	var offset := Vector2(motor.facing * (BODY_SIZE.x + reach) / 2.0, 0.0)
	if vertical != 0:
		size = Vector2(width, reach)
		offset = Vector2(0.0, vertical * (BODY_SIZE.y + reach) / 2.0)

	_hitbox_shape.shape.size = size
	_hitbox_shape.position = offset
	# slash.png is drawn for a swing to the right; up and down swings turn it a quarter.
	_slash.position = offset
	_slash.rotation = vertical * PI / 2.0
	_slash.flip_h = vertical == 0 and motor.facing < 0
	_slash.frame = 0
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
			if target.is_in_group(&"enemy"):
				darkness.add_hit()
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
