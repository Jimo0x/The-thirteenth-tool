class_name RailLamp
extends LightSource
## Slides from `start` to `end`, or along z between `z_min` and `z_max` when `depth_rail` is set.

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


func _physics_process(delta: float) -> void:
	if _direction == 0:
		return
	if depth_rail:
		z = move_toward(z, z_max if _direction > 0 else z_min, z_speed * delta)
	else:
		position = position.move_toward(end if _direction > 0 else start, speed * delta)
