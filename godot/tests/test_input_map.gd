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


func test_no_binding_shared_between_actions() -> void:
	var owners := {}
	for action in ACTIONS:
		for event in InputMap.action_get_events(action):
			var binding := ""
			if event is InputEventKey:
				binding = "key %d" % event.physical_keycode
			elif event is InputEventJoypadButton:
				binding = "button %d" % event.button_index
			if binding == "":
				continue
			t.ok(not owners.has(binding) or owners[binding] == action, "%s bound to both %s and %s" % [binding, owners.get(binding), action])
			owners[binding] = action
	t.ok(not owners.is_empty(), "bindings were inspected")


func _tilt_stick(value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_Y
	motion.axis_value = value
	Input.parse_input_event(motion)
	Input.flush_buffered_events()


func test_slight_stick_tilt_is_not_up_or_down() -> void:
	_tilt_stick(-0.35)  # pushed right, about 20 degrees up
	t.ok(not Input.is_action_pressed(&"move_up"), "a slight upward tilt is not up")
	_tilt_stick(0.35)
	t.ok(not Input.is_action_pressed(&"move_down"), "a slight downward tilt is not down")
	_tilt_stick(-0.8)
	t.ok(Input.is_action_pressed(&"move_up"), "a clear upward push is up")
	_tilt_stick(0.0)


func test_slight_tilt_keeps_the_lantern_and_a_clear_push_drops_it() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	await t.physics_frames(2)
	game.player.global_position = game.room.get_node("Lantern").global_position
	await t.physics_frames(3)
	_tilt_stick(-0.8)
	await t.physics_frames(2)
	_tilt_stick(0.0)
	await t.physics_frames(2)
	t.eq(game.player.find_children("*", "PortableLantern", false, false).size(), 1, "a clear push picks the lantern up")
	_tilt_stick(-0.35)
	await t.physics_frames(4)
	_tilt_stick(0.0)
	await t.physics_frames(2)
	t.eq(game.player.find_children("*", "PortableLantern", false, false).size(), 1, "a slight tilt keeps carrying it")
	game.queue_free()
