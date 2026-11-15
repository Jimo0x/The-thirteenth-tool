class_name Lever
extends Interactable

@export var target: NodePath

const FRAME_OFF := 2
const FRAME_ON := 3

## The rail's direction before the first pull. Each pull reverses it, so the
## default sends the first pull toward the rail's end (or z_max).
@export var initial_direction := -1

@onready var _direction := initial_direction
@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	interacted.connect(_on_interacted)
	_show_direction()


func _on_interacted(_by: Player) -> void:
	var lamp: RailLamp = get_node(target)
	_direction = -_direction
	lamp.set_moving(_direction)
	_show_direction()


func _show_direction() -> void:
	_sprite.frame = FRAME_ON if _direction > 0 else FRAME_OFF
