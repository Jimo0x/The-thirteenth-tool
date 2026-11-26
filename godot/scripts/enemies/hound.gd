class_name Hound
extends Enemy
## The round-keeping hound: paces its ledge, and when the player is level with it and close,
## crouches (the telegraph), then charges in a straight line and pants afterwards.

const WALK_SPEED := 40.0
const CHARGE_SPEED := 230.0
const SIGHT := Vector2(170.0, 28.0)
const WINDUP := 0.45
const CHARGE := 0.7
const RECOVER := 0.7
const LEDGE_PROBE := 18.0
const DIR := "res://assets/gothicvania/hound/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true},
	{name = &"walk", texture = load(DIR + "walk.png"), count = 12, fps = 12.0, loop = true},
	{name = &"run", texture = load(DIR + "run.png"), count = 5, fps = 14.0, loop = true},
	{name = &"windup", texture = load(DIR + "jump.png"), count = 6, take = 1, fps = 1.0, loop = false},
]
const BODY_HEIGHT := 16.0

var state := &"patrol"
var direction := 1.0
var _state_left := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"walk")


func _think(delta: float) -> void:
	_state_left -= delta
	match state:
		&"patrol":
			if is_on_wall() or (is_on_floor() and not _ground_ahead()):
				direction = -direction
			if _sees_player():
				_enter(&"windup", WINDUP)
		&"windup":
			if _state_left <= 0.0:
				_enter(&"charge", CHARGE)
		&"charge":
			if _state_left <= 0.0 or is_on_wall() or not _ground_ahead():
				_enter(&"recover", RECOVER)
		&"recover":
			if _state_left <= 0.0:
				_enter(&"patrol", 0.0)
	_sprite.flip_h = direction < 0.0
	var animation: StringName = {&"patrol": &"walk", &"windup": &"windup", &"charge": &"run", &"recover": &"idle"}[state]
	if _sprite.animation != animation:
		_sprite.play(animation)


func _walk_velocity() -> float:
	match state:
		&"patrol":
			return direction * WALK_SPEED
		&"charge":
			return direction * CHARGE_SPEED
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
