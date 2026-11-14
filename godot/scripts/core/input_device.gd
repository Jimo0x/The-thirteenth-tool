extends Node
# Tracks the last device used so prompts show the matching glyph family.

signal family_changed(family: ControllerGlyphs.Family)

var family := ControllerGlyphs.Family.KEYBOARD


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_set_family(ControllerGlyphs.Family.KEYBOARD)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.25):
		_set_family(ControllerGlyphs.family_from_name(Input.get_joy_name(event.device)))


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		_set_family(ControllerGlyphs.family_from_name(Input.get_joy_name(device)))
	elif Input.get_connected_joypads().is_empty():
		_set_family(ControllerGlyphs.Family.KEYBOARD)


func _set_family(new_family: ControllerGlyphs.Family) -> void:
	if new_family == family:
		return
	family = new_family
	family_changed.emit(family)
