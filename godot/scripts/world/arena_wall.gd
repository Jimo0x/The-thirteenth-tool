class_name ArenaWall
extends StaticBody2D
## A wall of light a champion raises across the way when Ysolde steps into its stretch of the
## night: from the floor to the ceiling, it holds until the champion falls, then fades.

const BARS := 4
const FADE := 0.6

var color := Color.WHITE
var height := 64.0
var _time := 0.0


## Raises a wall at global x `x`, standing on the floor below global `from` and reaching up to the
## ceiling above it (at most `reach` px).
static func raise(parent: Node, x: float, from: Vector2, reach: float, tint: Color) -> ArenaWall:
	var space := (parent as Node2D).get_world_2d().direct_space_state
	var down := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, from.y), Vector2(x, from.y + reach), Combat.WORLD))
	var up := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, from.y), Vector2(x, from.y - reach), Combat.WORLD))
	var floor_y: float = down.position.y if not down.is_empty() else from.y + reach
	var ceiling_y: float = up.position.y if not up.is_empty() else from.y - reach
	var wall := ArenaWall.new()
	wall.color = tint
	wall.height = floor_y - ceiling_y
	wall.global_position = Vector2(x, floor_y)
	parent.add_child(wall)
	return wall


func _ready() -> void:
	collision_layer = Combat.WORLD
	collision_mask = 0
	z_index = 3
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(Room.TILE * 0.75, height)
	shape.position = Vector2(0, -height / 2.0)
	add_child(shape)
	var rise := create_tween()
	rise.tween_property(self, "modulate:a", 1.0, FADE * 0.5).from(0.0)


## The champion is down: the light goes out.
func fall() -> void:
	collision_layer = 0
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in BARS:
		var x := (i - (BARS - 1) / 2.0) * 3.0
		var flicker := 0.6 + 0.4 * sin(_time * 6.0 + i * 1.7)
		draw_line(Vector2(x, 0), Vector2(x, -height), Color(color * 1.4, 0.5 * flicker), 2.0)
		draw_line(Vector2(x, 0), Vector2(x, -height), Color(color * 2.0, 0.9 * flicker), 0.8)
