class_name Skeleton
extends Enemy
## The buried one: lies under the earth of the cemetery, only a mound showing, and cannot be hurt
## there. When Ysolde comes near it claws its way up (the telegraph), then shambles after her.

const WAKE_RANGE := Vector2(90.0, 40.0)
const WALK_SPEED := 38.0
const LEDGE_PROBE := 14.0
const DIR := "res://assets/gothicvania/skeleton/"
## The strips face left.
static var ANIMS := [
	{name = &"buried", texture = load(DIR + "rise.png"), count = 6, take = 1, fps = 1.0, loop = false},
	{name = &"rise", texture = load(DIR + "rise.png"), count = 6, fps = 9.0, loop = false},
	{name = &"walk", texture = load(DIR + "walk.png"), count = 8, fps = 9.0, loop = true},
]
const BODY_HEIGHT := 40.0

var state := &"buried"
var direction := -1.0
var _layer := 0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"buried")
	_sprite.animation_finished.connect(_on_risen)
	# Under the earth, no blade or arrow finds it.
	_layer = collision_layer
	collision_layer = 0


func _on_risen() -> void:
	if state != &"rise":
		return
	state = &"walk"
	collision_layer = _layer
	_sprite.play(&"walk")


func _hurt_overlapping_player() -> void:
	if state == &"walk":
		super()


func _think(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var to_player := player.global_position - global_position
	match state:
		&"buried":
			if absf(to_player.x) < WAKE_RANGE.x and absf(to_player.y) < WAKE_RANGE.y:
				state = &"rise"
				_sprite.play(&"rise")
				Sound.play(&"punch", 0.2, -8.0)
		&"walk":
			if to_player.x != 0.0:
				direction = signf(to_player.x)
	_sprite.flip_h = direction > 0.0


func _walk_velocity() -> float:
	if state != &"walk" or not _ground_ahead():
		return 0.0
	return direction * WALK_SPEED


func _ground_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(direction * LEDGE_PROBE, 0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, BODY_HEIGHT))
	query.collision_mask = collision_mask
	return not space.intersect_ray(query).is_empty()
