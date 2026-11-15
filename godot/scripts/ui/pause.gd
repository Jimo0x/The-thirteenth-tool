extends CanvasLayer
## Pause toggles the whole tree; this layer keeps listening while everything else is frozen.

@onready var _label: Label = $Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.visible = false


func _process(_delta: float) -> void:
	if not Input.is_action_just_pressed(&"pause"):
		return
	get_tree().paused = not get_tree().paused
	_label.visible = get_tree().paused
