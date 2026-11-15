class_name RailLamp
extends LightSource
## Slides from `start` to `end`, or along z between `z_min` and `z_max` when `depth_rail` is set.

signal turned

@export var start: Vector2
@export var end: Vector2
@export var speed := 40.0
@export var depth_rail := false
@export var z_min := 1.2
@export var z_max := 3.0
@export var z_speed := 0.5

var _direction := 0


## -1 toward the rail's low end, 1 toward the high end, 0 stops.
func set_moving(direction: int) -> void:
	_direction = direction
	turned.emit()


func rail_direction() -> int:
	return _direction


## Turns the lamp around; a lamp at rest heads for the end of the rail it is not at.
func reverse() -> void:
	if _direction != 0:
		set_moving(-_direction)
	else:
		set_moving(-1 if _at_high_end() else 1)


func _at_high_end() -> bool:
	if depth_rail:
		return z >= z_max
	return position.is_equal_approx(end)


func _physics_process(delta: float) -> void:
	if _direction == 0:
		return
	if depth_rail:
		z = move_toward(z, z_max if _direction > 0 else z_min, z_speed * delta)
	else:
		position = position.move_toward(end if _direction > 0 else start, speed * delta)
