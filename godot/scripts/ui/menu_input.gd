class_name MenuInput
extends RefCounted
## Menu navigation read the same way on the title screen, the story and the pause menu:
## keyboard, gamepad and the game's own bindings.


static func up() -> bool:
	return Input.is_action_just_pressed(&"move_up") or Input.is_action_just_pressed(&"ui_up")


static func down() -> bool:
	return Input.is_action_just_pressed(&"move_down") or Input.is_action_just_pressed(&"ui_down")


## -1, 0 or 1.
static func sideways() -> int:
	if Input.is_action_just_pressed(&"move_left") or Input.is_action_just_pressed(&"ui_left"):
		return -1
	if Input.is_action_just_pressed(&"move_right") or Input.is_action_just_pressed(&"ui_right"):
		return 1
	return 0


static func confirm() -> bool:
	return Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"attack") or Input.is_action_just_pressed(&"ui_accept")


static func back() -> bool:
	return Input.is_action_just_pressed(&"dash") or Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"pause")
