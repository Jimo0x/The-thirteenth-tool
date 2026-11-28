class_name Ghost
extends Enemy
## The howling spectre: drifts toward Ysolde through walls, fades out, reappears behind her, and
## shrieks a ring of sound (the telegraph is the widening mouth).

const DRIFT_SPEED := 28.0
const SIGHT := 160.0
const BLINK_EVERY := 3.2
const BEHIND := 44.0
const SHRIEK_WINDUP := 0.55
const SHRIEK_RADIUS := 52.0
const SHRIEK_DAMAGE := 14
const BOB := 3.0
const DIR := "res://assets/gothicvania/ghost/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 7, fps = 8.0, loop = true, align = &"center"},
	{name = &"vanish", texture = load(DIR + "vanish.png"), count = 7, fps = 14.0, loop = false, align = &"center"},
	{name = &"appear", texture = load(DIR + "appears.png"), count = 6, fps = 14.0, loop = false, align = &"center"},
	{name = &"shriek", texture = load(DIR + "shriek.png"), count = 4, fps = 8.0, loop = false, align = &"center"},
]
const BODY_HEIGHT := 30.0

var state := &"drift"
var _state_left := BLINK_EVERY
var _time := 0.0


func _init() -> void:
	super()
	collision_mask = 0  # a ghost goes through stone


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	_sprite.animation_finished.connect(_on_animation_finished)


func _uses_gravity() -> bool:
	return false


func _think(delta: float) -> void:
	_time += delta
	_state_left -= delta
	var player := _player()
	if player != null:
		_sprite.flip_h = player.global_position.x < global_position.x
	match state:
		&"drift":
			velocity.y = sin(_time * 2.0) * BOB * 10.0
			if player != null:
				velocity.y += signf(player.global_position.y - 8.0 - global_position.y) * DRIFT_SPEED * 0.5
			if player != null and _state_left <= 0.0:
				state = &"vanish"
				_sprite.play(&"vanish")
		&"shriek":
			velocity.y = 0.0
			if _state_left <= 0.0:
				Shockwave.spawn(get_parent(), global_position, Color(0.8, 1.8, 2.2), SHRIEK_RADIUS, SHRIEK_DAMAGE, Combat.PLAYER)
				state = &"drift"
				_state_left = BLINK_EVERY
				_sprite.play(&"idle")


func _walk_velocity() -> float:
	var player := _player()
	if state != &"drift" or player == null:
		return 0.0
	return signf(player.global_position.x - global_position.x) * DRIFT_SPEED


func _on_stagger() -> void:
	state = &"drift"
	_state_left = BLINK_EVERY
	_sprite.play(&"idle")


func _on_animation_finished() -> void:
	match _sprite.animation:
		&"vanish":
			var player := _player()
			if player != null:
				global_position = player.global_position + Vector2(-player.motor.facing * BEHIND, -10)
			state = &"appear"
			_sprite.play(&"appear")
		&"appear":
			state = &"shriek"
			_state_left = SHRIEK_WINDUP
			_sprite.play(&"shriek")


## Vanished, it can be neither hit nor felt.
func _hurt_overlapping_player() -> void:
	if state == &"drift" or state == &"shriek":
		super()


func _player() -> Player:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead() or player.global_position.distance_to(global_position) > SIGHT:
		return null
	return player
