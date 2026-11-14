class_name ControllerGlyphs
extends RefCounted
# On-screen prompt labels. Gamepad buttons are positional (SDL), so a family only changes the names.

enum Family { KEYBOARD, XBOX, PLAYSTATION, NINTENDO, GENERIC }

const KEYBOARD_LABELS := {
	move_left = "Q / ←",
	move_right = "D / →",
	move_up = "Z / ↑",
	move_down = "S / ↓",
	jump = "Z / Espace",
	attack = "X / J",
	dash = "C / K",
	steal = "V / L",
	shadow_power = "F / I",
	pause = "Échap",
}

const PAD_NAMES := {
	Family.XBOX: {bottom = "A", right = "B", left = "X", top = "Y", lb = "LB", rb = "RB", start = "Menu"},
	Family.PLAYSTATION: {bottom = "Croix", right = "Rond", left = "Carré", top = "Triangle", lb = "L1", rb = "R1", start = "Options"},
	Family.NINTENDO: {bottom = "B", right = "A", left = "Y", top = "X", lb = "L", rb = "R", start = "+"},
	Family.GENERIC: {bottom = "Bouton bas", right = "Bouton droit", left = "Bouton gauche", top = "Bouton haut", lb = "Gâchette G", rb = "Gâchette D", start = "Start"},
}

const PAD_TEMPLATES := {
	move_left = "Stick gauche / Croix",
	move_right = "Stick gauche / Croix",
	move_up = "Stick gauche / Croix",
	move_down = "Stick gauche / Croix",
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
		return KEYBOARD_LABELS[action]
	return PAD_TEMPLATES[action].format(PAD_NAMES[family])
