class_name Wolf
extends Enemy
## The pale wolf of the lower town: trots back and forth, and when Ysolde comes near it drops
## low (the telegraph) and leaps at her in an arc. Roll under it or parry the landing.

const TROT := 70.0
const LEAP := Vector2(190.0, -230.0)
const SIGHT := Vector2(130.0, 40.0)
const CROUCH := 0.35
const RECOVER := 0.6
## A leap lasts at least this long, so the take-off frame does not count as a landing.
const LIFT_OFF := 0.15
const LEDGE_PROBE := 16.0
const BODY_HEIGHT := 14.0
const DIR := "res://assets/gothicvania/wolf/"
static var ANIMS := [
	{name = &"run", texture = load(DIR + "run.png"), count = 7, fps = 14.0, loop = true},
	{name = &"crouch", texture = load(DIR + "run.png"), count = 7, first = 6, take = 1, fps = 1.0, loop = false},
	{name = &"leap", texture = load(DIR + "run.png"), count = 7, first = 3, take = 1, fps = 1.0, loop = false},
	{name = &"rest", texture = load(DIR + "run.png"), count = 7, first = 0, take = 1, fps = 1.0, loop = false},
]

var state := &"patrol"
var direction := 1.0
var _state_left := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"run")


func _think(delta: float) -> void:
	_state_left -= delta
	match state:
		&"patrol":
			if is_on_wall() or (is_on_floor() and not _ground_ahead()):
				direction = -direction
			if is_on_floor() and _sees_player():
				_enter(&"crouch", CROUCH)
		&"crouch":
			if _state_left <= 0.0:
				_enter(&"leap", LIFT_OFF)
				velocity.y = LEAP.y
		&"leap":
			if _state_left <= 0.0 and is_on_floor():
				_enter(&"recover", RECOVER)
		&"recover":
			if _state_left <= 0.0:
				_enter(&"patrol", 0.0)
	_sprite.flip_h = direction < 0.0
	var animation: StringName = {&"patrol": &"run", &"crouch": &"crouch", &"leap": &"leap", &"recover": &"rest"}[state]
	if _sprite.animation != animation:
		_sprite.play(animation)


func _walk_velocity() -> float:
	match state:
		&"patrol":
			return direction * TROT
		&"leap":
			return direction * LEAP.x
	return 0.0


func _on_stagger() -> void:
	_enter(&"recover", RECOVER)


func _enter(next: StringName, seconds: float) -> void:
	state = next
	_state_left = seconds


func _sees_player() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return false
	var to_player := player.global_position - global_position
	if absf(to_player.x) > SIGHT.x or absf(to_player.y) > SIGHT.y:
		return false
	direction = signf(to_player.x) if to_player.x != 0.0 else direction
	return true


func _ground_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(direction * LEDGE_PROBE, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, BODY_HEIGHT))
	query.collision_mask = collision_mask
	return not space.intersect_ray(query).is_empty()
