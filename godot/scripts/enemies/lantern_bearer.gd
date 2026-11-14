class_name LanternBearer
extends Enemy

const PATROL_SPEED := 30.0
const LEDGE_PROBE := 8.0

var _direction := 1.0

@onready var _light: LightSource = $Light


func _init() -> void:
	super()
	health.max_hp = 3
	health.hp = 3
	stolen_power = &"flash"


func _walk_velocity() -> float:
	if is_on_wall() or (is_on_floor() and _ledge_ahead()):
		_direction = -_direction
	return _direction * PATROL_SPEED


func _stunned_changed(stunned: bool) -> void:
	_light.enabled = not stunned


func _ledge_ahead() -> bool:
	var ahead := global_transform.translated(Vector2(_direction * LEDGE_PROBE, 0.0))
	return not test_move(ahead, Vector2(0.0, LEDGE_PROBE))
