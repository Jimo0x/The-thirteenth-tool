class_name Crumble
extends StaticBody2D
## A rotten plank that bears Ysolde for a breath: it trembles once she stands on it, gives way, and
## grows back a while later. Like a one-way tile, she jumps up through it from below.

const BEARS := 0.45
const GONE := 2.5
const SHAKE := 1.5
const WOOD := Color("#b0814f")
const GRAIN := Color("#5a3a20")

var _shape := CollisionShape2D.new()
var _trembling := -1.0
var _gone := 0.0


func _ready() -> void:
	collision_layer = Room.WORLD_LAYER
	_shape.shape = RectangleShape2D.new()
	_shape.shape.size = Vector2(Room.TILE, 6)
	_shape.position = Vector2(0, -Room.TILE / 2.0 + 3)
	_shape.one_way_collision = true
	add_child(_shape)


func _physics_process(delta: float) -> void:
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			_shape.set_deferred(&"disabled", false)
			create_tween().tween_property(self, "modulate:a", 1.0, 0.3).from(0.0)
		return
	if _trembling < 0.0:
		if _bears_someone():
			_trembling = BEARS
			Sound.play(&"punch", 0.3, -14.0)
		return
	_trembling -= delta
	queue_redraw()
	if _trembling <= 0.0:
		_trembling = -1.0
		_gone = GONE
		_shape.set_deferred(&"disabled", true)
		modulate.a = 0.0
		ImpactFx.spawn(get_parent(), global_position + Vector2(0, -6), WOOD, 10.0)


func _bears_someone() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or not player.is_on_floor():
		return false
	var feet := player.global_position + Vector2(0, Player.BODY_SIZE.y / 2.0)
	return absf(feet.x - global_position.x) < Room.TILE / 2.0 + 5.0 and absf(feet.y - (global_position.y - Room.TILE / 2.0)) < 4.0


func _draw() -> void:
	var shake := Vector2(randf_range(-SHAKE, SHAKE), 0) if _trembling > 0.0 else Vector2.ZERO
	var top := Vector2(-Room.TILE / 2.0, -Room.TILE / 2.0) + shake
	draw_rect(Rect2(top, Vector2(Room.TILE, 5)), WOOD)
	draw_line(top + Vector2(2, 2), top + Vector2(9, 2), GRAIN, 1.0)
	draw_line(top + Vector2(11, 3), top + Vector2(14, 3), GRAIN, 1.0)
	draw_rect(Rect2(top + Vector2(2, 5), Vector2(2, 2)), GRAIN)
	draw_rect(Rect2(top + Vector2(12, 5), Vector2(2, 2)), GRAIN)
