class_name Lever
extends Interactable
## Turns its rail lamp around. The handle shows where the lamp is heading, so several
## levers on one lamp always agree.

const FRAME_OFF := 2
const FRAME_ON := 3

@export var target: NodePath

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	interacted.connect(_on_interacted)
	# Deferred: whoever places the lever may set `target` right after adding it.
	_watch_lamp.call_deferred()


func _watch_lamp() -> void:
	var lamp: RailLamp = get_node(target)
	lamp.turned.connect(_show_direction)
	_show_direction()


func _on_interacted(_by: Player) -> void:
	var lamp: RailLamp = get_node(target)
	lamp.reverse()


func _show_direction() -> void:
	var lamp: RailLamp = get_node(target)
	_sprite.frame = FRAME_ON if lamp.rail_direction() > 0 else FRAME_OFF
