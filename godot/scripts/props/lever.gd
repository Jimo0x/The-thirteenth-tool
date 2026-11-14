class_name Lever
extends Interactable

@export var target: NodePath

var _direction := -1


func _ready() -> void:
	interacted.connect(_on_interacted)


func _on_interacted(_by: Player) -> void:
	var lamp: RailLamp = get_node(target)
	_direction = -_direction
	lamp.set_moving(_direction)
