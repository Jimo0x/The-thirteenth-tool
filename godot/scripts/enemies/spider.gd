class_name Spider
extends Enemy
## The willow spider of the marsh: hangs on its thread where it was placed, swaying, and drops
## when Ysolde passes beneath; on the ground it scuttles after her.

const DROP_RANGE := 22.0
const RUN_SPEED := 110.0
const SWAY := 3.0
const THREAD := Color(0.8, 0.85, 0.75, 0.5)
const DIR := "res://assets/gothicvania/spider/"
## The strip faces left.
static var ANIMS := [
	{name = &"walk", texture = load(DIR + "walk.png"), count = 4, fps = 12.0, loop = true},
]
const BODY_HEIGHT := 14.0

var hanging := true
var direction := -1.0
var _anchor := Vector2.ZERO
var _time := randf() * TAU


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"walk")
	_sprite.pause()
	_anchor = global_position


func _uses_gravity() -> bool:
	return not hanging


func _think(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if hanging:
		_time += delta
		velocity.y = 0.0
		global_position.y = _anchor.y + sin(_time * 1.6) * SWAY
		queue_redraw()
		if player != null and not player.is_dead() and absf(player.global_position.x - global_position.x) < DROP_RANGE and player.global_position.y > global_position.y:
			hanging = false
			_sprite.play(&"walk")
			queue_redraw()
		return
	if player != null and player.global_position.x != global_position.x:
		direction = signf(player.global_position.x - global_position.x)
	_sprite.flip_h = direction > 0.0


func _walk_velocity() -> float:
	return 0.0 if hanging or not is_on_floor() else direction * RUN_SPEED


## A hit cuts the thread.
func _on_hit() -> void:
	hanging = false
	queue_redraw()


func _draw() -> void:
	if not hanging:
		return
	var ceiling := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, -240), collision_mask))
	if not ceiling.is_empty():
		draw_line(Vector2.ZERO, ceiling.position - global_position, THREAD, 1.0)
