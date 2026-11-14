class_name Shutter
extends Interactable

@export var target: NodePath


func _ready() -> void:
	interacted.connect(_on_interacted)


func _on_interacted(_by: Player) -> void:
	var light: LightSource = get_node(target)
	light.enabled = not light.enabled
