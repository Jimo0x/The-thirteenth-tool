extends SceneTree
# Headless test runner: godot --headless --path godot -s res://tests/run.gd
# Each tests/test_*.gd extends RefCounted, receives the assertion helper in `t`,
# and its test_*() methods may be coroutines (they are awaited).

var failures := 0
var passes := 0
var current := ""
var assertions := 0
## Joypad bindings answer only this device during tests, so a real controller plugged into the
## machine (or its drifting stick) cannot press actions behind the tests' backs. Tests that
## simulate a joypad send their events from this device.
const JOYPAD_DEVICE := 8


func _initialize() -> void:
	root.get_node(^"GameFeel").hit_stop_time_scale = 1.0
	var settings := root.get_node(^"Settings")
	settings.persist = false
	settings.joypad_device = JOYPAD_DEVICE
	settings.reset_bindings()  # the project's bindings, not the player's
	SaveGame.path = "user://test_save.cfg"
	SaveGame.erase()
	_run_all()


func _run_all() -> void:
	for file in _test_files():
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			_fail_file(file, "failed to load (parse error?)")
			continue
		var suite = script.new()
		if suite == null:
			_fail_file(file, "could not be instantiated")
			continue
		suite.t = self
		for method in suite.get_method_list():
			if not method.name.begins_with("test_"):
				continue
			current = "%s::%s" % [file, method.name]
			assertions = 0
			await suite.call(method.name)
			if assertions == 0:
				_report(false, "no assertions - test errored or asserts nothing")
			await _settle()
	SaveGame.erase()
	print("%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)


## Between tests: the last test's queue_free()d nodes leave the tree before the next one looks
## for "the" player.
func _settle() -> void:
	root.get_node(^"GameFeel").shake(0.0, 0.0)  # a shake left by one test must not move the next one's camera
	await process_frame


## Awaitable: lets the physics server step `count` times (test nodes must be under `root`).
func physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _test_files() -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			files.append(file)
	files.sort()
	return files


func _fail_file(file: String, message: String) -> void:
	current = file
	_report(false, message)


func _report(passed: bool, message: String) -> void:
	assertions += 1
	if passed:
		passes += 1
	else:
		failures += 1
	print(("%s %s %s" % ["PASS" if passed else "FAIL", current, message]).strip_edges())


## Announces a push_error the next call is expected to raise, so the log is unambiguous.
func expect_error(reason: String) -> void:
	print("EXPECTED ERROR follows: ", reason)


func ok(condition: bool, message: String = "") -> void:
	_report(condition, message)


func eq(actual, expected, message: String = "") -> void:
	_report(actual == expected, ("%s (got %s, expected %s)" % [message, actual, expected]).strip_edges())


func near(actual: float, expected: float, epsilon: float, message: String = "") -> void:
	_report(absf(actual - expected) <= epsilon, ("%s (got %s, expected %s ± %s)" % [message, actual, expected, epsilon]).strip_edges())
