extends RefCounted

var t


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key


func _keys(action: StringName) -> Array:
	return InputMap.action_get_events(action).filter(func(event: InputEvent) -> bool: return event is InputEventKey).map(func(event: InputEventKey) -> Key: return event.physical_keycode)


func test_taking_a_key_from_another_action_gives_it_the_old_one() -> void:
	var settings = t.root.get_node(^"Settings")
	var jump_first: Key = _keys(&"jump")[0]
	var attack_first: Key = _keys(&"attack")[0]
	settings.rebind(&"attack", _key(jump_first))
	t.eq(_keys(&"attack")[0], jump_first, "attack now answers to the jump key first")
	t.ok(attack_first in _keys(&"jump"), "jump got attack's old key, so it is never left unbound")
	t.ok(not jump_first in _keys(&"jump"), "and no key does two things")
	settings.reset_bindings()
	t.eq(_keys(&"attack")[0], attack_first, "reset brings the project bindings back")


func test_pad_rebinding_keeps_the_stick() -> void:
	var settings = t.root.get_node(^"Settings")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_LEFT_STICK
	settings.rebind(&"move_left", button)
	var events := InputMap.action_get_events(&"move_left")
	t.ok(events.any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion), "the stick still moves left")
	t.ok(events.any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton and event.button_index == JOY_BUTTON_LEFT_STICK), "the new button too")
	settings.reset_bindings()


func test_window_scale_is_auto_by_default_and_bounded() -> void:
	var settings = t.root.get_node(^"Settings")
	var before: int = settings.window_scale
	settings.window_scale = 0
	t.eq(settings.scale_in_use(), settings.max_scale(), "auto uses the largest whole scale that fits")
	settings.window_scale = 99
	t.eq(settings.scale_in_use(), settings.max_scale(), "a saved scale too big for this screen is clamped")
	settings.window_scale = before
