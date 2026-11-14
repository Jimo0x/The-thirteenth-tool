class_name Lever
extends Interactable

@export var target: NodePath

const FRAME_OFF := 2
const FRAME_ON := 3

var _direction := -1

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	interacted.connect(_on_interacted)


func _on_interacted(_by: Player) -> void:
	var lamp: RailLamp = get_node(target)
	_direction = -_direction
	lamp.set_moving(_direction)
	_sprite.frame = FRAME_ON if _direction > 0 else FRAME_OFF
