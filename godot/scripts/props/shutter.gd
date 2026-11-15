class_name Shutter
extends Interactable

const FRAME_OPEN := 5
const FRAME_CLOSED := 6

@export var target: NodePath

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	interacted.connect(_on_interacted)
	# Deferred: whoever places the shutter may set `target` right after adding it.
	_watch_light.call_deferred()


## Another shutter on the same lamp may switch it, so the sprite follows the lamp.
func _watch_light() -> void:
	var light: LightSource = get_node(target)
	light.changed.connect(_show_light_state)
	_show_light_state()


func _on_interacted(_by: Player) -> void:
	var light: LightSource = get_node(target)
	light.enabled = not light.enabled


func _show_light_state() -> void:
	var light: LightSource = get_node(target)
	_sprite.frame = FRAME_OPEN if light.enabled else FRAME_CLOSED
