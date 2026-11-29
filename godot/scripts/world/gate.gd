class_name Gate
extends StaticBody2D
## A portcullis cell that shuts a boss's room, way in and way out, until the boss is down, then
## rises. Once the boss is gone for good the room has no gates. In a champion's arena it waits
## raised (`waiting`) until the arena shuts it (`shut`), like a dungeon door.

const RISE := 0.8
const DROP := 0.2

var waiting := false
var _open := false
var _shape := CollisionShape2D.new()


func _ready() -> void:
	collision_layer = Room.WORLD_LAYER
	_shape.shape = RectangleShape2D.new()
	_shape.shape.size = Vector2(Room.TILE, Room.TILE)
	add_child(_shape)
	if waiting:
		_open = true
		_shape.disabled = true
		modulate.a = 0.0
		return
	_drop()


## The arena's foe is coming: the gate falls and holds until it is down.
func shut() -> void:
	_open = false
	_shape.set_deferred(&"disabled", false)
	waiting = false
	_drop()


func _drop() -> void:
	var drop := create_tween()
	drop.tween_property(self, "position:y", position.y, DROP).from(position.y - Room.TILE * 2.0).set_ease(Tween.EASE_IN)
	drop.parallel().tween_property(self, "modulate:a", 1.0, DROP).from(0.0)


func _physics_process(_delta: float) -> void:
	if _open or get_parent().find_children("*", "Enemy", false, false).any(func(enemy: Enemy) -> bool: return (enemy.is_in_group(&"boss") or enemy.is_in_group(&"champion")) and not enemy.is_dead()):
		return
	_open = true
	_shape.set_deferred(&"disabled", true)
	var rise := create_tween()
	rise.tween_property(self, "position:y", position.y - Room.TILE * 2.0, RISE)
	rise.parallel().tween_property(self, "modulate:a", 0.0, RISE)


func is_open() -> bool:
	return _open


func _draw() -> void:
	var half := Room.TILE / 2.0
	for x in [-6.0, -2.0, 2.0, 6.0]:
		draw_rect(Rect2(x - 0.5, -half, 1.5, Room.TILE), Color(0.42, 0.4, 0.44))
	draw_rect(Rect2(-half, -1, Room.TILE, 2), Color(0.32, 0.3, 0.34))
	draw_rect(Rect2(-1.5, half - 3, 3, 3), Color(0.55, 0.5, 0.5))
