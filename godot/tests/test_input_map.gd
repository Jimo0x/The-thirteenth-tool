extends RefCounted

var t

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"attack", &"dash", &"steal", &"shadow_power", &"pause",
]


func test_every_action_has_keyboard_and_joypad() -> void:
	for action in ACTIONS:
		t.ok(InputMap.has_action(action), "%s exists" % action)
		var events := InputMap.action_get_events(action)
		t.ok(events.any(func(e): return e is InputEventKey), "%s has a key" % action)
		t.ok(events.any(func(e): return e is InputEventJoypadButton or e is InputEventJoypadMotion), "%s has a joypad input" % action)
