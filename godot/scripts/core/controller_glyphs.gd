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

const PAD_TEMPLATES := {
	move_left = "Stick gauche / Croix directionnelle",
	move_right = "Stick gauche / Croix directionnelle",
	move_up = "Stick gauche / Croix directionnelle",
	move_down = "Stick gauche / Croix directionnelle",
	jump = "{bottom}",
	attack = "{left}",
	dash = "{right} / {rb}",
	steal = "{top}",
	shadow_power = "{lb}",
	pause = "{start}",
}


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
	return PAD_TEMPLATES[action].format(PAD_NAMES[family])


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
