extends RefCounted

var t

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"attack", &"dash", &"steal", &"shadow_power", &"pause",
]


func test_family_detection() -> void:
	t.eq(ControllerGlyphs.family_from_name("Xbox Series X Controller"), ControllerGlyphs.Family.XBOX)
	t.eq(ControllerGlyphs.family_from_name("XInput Gamepad"), ControllerGlyphs.Family.XBOX)
	t.eq(ControllerGlyphs.family_from_name("PS5 Controller"), ControllerGlyphs.Family.PLAYSTATION)
	t.eq(ControllerGlyphs.family_from_name("DualShock 4"), ControllerGlyphs.Family.PLAYSTATION)
	t.eq(ControllerGlyphs.family_from_name("Sony DualSense"), ControllerGlyphs.Family.PLAYSTATION)
	t.eq(ControllerGlyphs.family_from_name("Nintendo Switch Pro Controller"), ControllerGlyphs.Family.NINTENDO)
	t.eq(ControllerGlyphs.family_from_name("USB Gamepad"), ControllerGlyphs.Family.GENERIC)


func test_labels_per_family() -> void:
	t.eq(ControllerGlyphs.label(&"jump", ControllerGlyphs.Family.PLAYSTATION), "Croix")
	t.eq(ControllerGlyphs.label(&"jump", ControllerGlyphs.Family.XBOX), "A")
	t.eq(ControllerGlyphs.label(&"jump", ControllerGlyphs.Family.NINTENDO), "B")
	t.eq(ControllerGlyphs.label(&"jump", ControllerGlyphs.Family.GENERIC), "Bouton bas")
	t.eq(ControllerGlyphs.label(&"move_up", ControllerGlyphs.Family.PLAYSTATION), "Stick gauche / Croix directionnelle", "the d-pad is not the jump button")
	t.eq(ControllerGlyphs.label(&"shadow_power", ControllerGlyphs.Family.GENERIC), "Bouton d'épaule G", "lb is a shoulder button")
	t.eq(ControllerGlyphs.label(&"dash", ControllerGlyphs.Family.GENERIC), "Bouton droit / Bouton d'épaule D")
	var jump_keys := ControllerGlyphs.label(&"jump", ControllerGlyphs.Family.KEYBOARD)
	t.ok(jump_keys.ends_with(" / Espace") and jump_keys.length() > len(" / Espace"), "jump lists a letter then Espace (got %s)" % jump_keys)
	t.eq(ControllerGlyphs.label(&"pause", ControllerGlyphs.Family.KEYBOARD), "Échap")
	for action in ACTIONS:
		for family in ControllerGlyphs.Family.values():
			t.ok(ControllerGlyphs.label(action, family) != "", "%s / %s has a label" % [action, family])
