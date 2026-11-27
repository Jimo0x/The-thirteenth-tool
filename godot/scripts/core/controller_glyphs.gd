class_name ControllerGlyphs
extends RefCounted
# On-screen prompt labels. Gamepad buttons are positional (SDL), so a family only changes the names.

enum Family { KEYBOARD, XBOX, PLAYSTATION, NINTENDO, GENERIC }

const SPECIAL_KEYS := {
	KEY_SPACE: "Espace",
	KEY_ESCAPE: "Échap",
	KEY_LEFT: "←",
	KEY_RIGHT: "→",
	KEY_UP: "↑",
	KEY_DOWN: "↓",
}

const PAD_NAMES := {
	Family.XBOX: {bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", start = "Menu"},
	Family.PLAYSTATION: {bottom = "Croix", right = "Rond", left = "Carré", top = "Triangle", lb = "L1", rb = "R1", start = "Options"},
	Family.NINTENDO: {bottom = "B", right = "A", left = "Y", top = "X", lb = "L", rb = "R", start = "+"},
	Family.GENERIC: {bottom = "Bouton bas", right = "Bouton droit", left = "Bouton gauche", top = "Bouton haut", lb = "Bouton d'épaule G", rb = "Bouton d'épaule D", start = "Start"},
}

## Positional name of each SDL button, looked up in PAD_NAMES.
const BUTTON_SLOTS := {
	JOY_BUTTON_A: &"bottom",
	JOY_BUTTON_B: &"right",
	JOY_BUTTON_X: &"left",
	JOY_BUTTON_Y: &"top",
	JOY_BUTTON_LEFT_SHOULDER: &"lb",
	JOY_BUTTON_RIGHT_SHOULDER: &"rb",
	JOY_BUTTON_START: &"start",
}
const OTHER_BUTTONS := {
	JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_LEFT_STICK: "Stick gauche (clic)",
	JOY_BUTTON_RIGHT_STICK: "Stick droit (clic)",
	JOY_BUTTON_DPAD_UP: "Croix haut",
	JOY_BUTTON_DPAD_DOWN: "Croix bas",
	JOY_BUTTON_DPAD_LEFT: "Croix gauche",
	JOY_BUTTON_DPAD_RIGHT: "Croix droite",
}
## Positional names of the triggers, used by actions bound to a trigger axis.
const TRIGGER_NAMES := {
	Family.XBOX: {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"},
	Family.PLAYSTATION: {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"},
	Family.NINTENDO: {JOY_AXIS_TRIGGER_LEFT: "ZL", JOY_AXIS_TRIGGER_RIGHT: "ZR"},
	Family.GENERIC: {JOY_AXIS_TRIGGER_LEFT: "Gâchette G", JOY_AXIS_TRIGGER_RIGHT: "Gâchette D"},
}
const STICK_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


static func family_from_name(joy_name: String) -> Family:
	var lowered := joy_name.to_lower()
	for keyword in ["xbox", "xinput"]:
		if keyword in lowered:
			return Family.XBOX
	for keyword in ["ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"]:
		if keyword in lowered:
			return Family.PLAYSTATION
	for keyword in ["nintendo", "switch", "pro controller"]:
		if keyword in lowered:
			return Family.NINTENDO
	return Family.GENERIC


static func label(action: StringName, family: Family) -> String:
	if family == Family.KEYBOARD:
		return _keyboard_label(action)
	if action in STICK_ACTIONS and _pad_buttons(action).all(func(button: int) -> bool: return button >= JOY_BUTTON_DPAD_UP and button <= JOY_BUTTON_DPAD_RIGHT):
		return "Stick gauche / Croix directionnelle"
	var names: Array[String] = []
	for button in _pad_buttons(action):
		names.append(button_name(button, family))
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion and TRIGGER_NAMES[family].has(event.axis):
			names.append(TRIGGER_NAMES[family][event.axis])
	return " / ".join(names)


static func button_name(button: int, family: Family) -> String:
	if BUTTON_SLOTS.has(button):
		return PAD_NAMES[family][BUTTON_SLOTS[button]]
	return OTHER_BUTTONS.get(button, "Bouton %d" % button)


static func key_name(physical_keycode: Key) -> String:
	return _key_name(physical_keycode)


static func _pad_buttons(action: StringName) -> Array:
	return InputMap.action_get_events(action).filter(func(event: InputEvent) -> bool: return event is InputEventJoypadButton).map(func(event: InputEventJoypadButton) -> int: return event.button_index)


## Built from the InputMap so it matches the player's layout (ZQSD on AZERTY, WASD on QWERTY).
static func _keyboard_label(action: StringName) -> String:
	var names: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			names.append(_key_name(event.physical_keycode))
	return " / ".join(names)


static func _key_name(physical_keycode: Key) -> String:
	if physical_keycode in SPECIAL_KEYS:
		return SPECIAL_KEYS[physical_keycode]
	# The headless display server has no keyboard layout (the call errors): use the physical key name.
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(physical_keycode)
	var layout_key := DisplayServer.keyboard_get_label_from_physical(physical_keycode)
	return OS.get_keycode_string(layout_key if layout_key != KEY_NONE else physical_keycode)
