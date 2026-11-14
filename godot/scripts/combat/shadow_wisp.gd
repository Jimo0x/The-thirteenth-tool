class_name ShadowWisp
extends Area2D
## The shadow of a defeated enemy, floating for stun_time. Absorbing it kills its owner at once.

signal absorbed

@export var power: StringName

var _life: float = Tuning.STEAL.stun_time
var _spent := false


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group(&"shadow_wisp")


## Returns the power once; &"" when already taken or dissipated.
func absorb() -> StringName:
	if _spent:
		return &""
	_spent = true
	absorbed.emit()
	queue_free()
	return power


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0 and not _spent:
		_spent = true
		queue_free()
