extends Node
## The player's preferences, kept in user://settings.cfg: volumes, menu colour, display
## (window size, scaling, fullscreen), key bindings, and whether the story has been seen.

signal changed

const PATH := "user://settings.cfg"
const VOLUME_STEPS := 10
const BRIGHTNESS := [0.9, 1.0, 1.1, 1.2, 1.35]
## Slower play for those who need more time to read a fight; everything slows, not just the enemies.
const GAME_SPEEDS := [1.0, 0.9, 0.8, 0.7]
const DIALOGUE_SIZES := [11, 13, 15]
const BASE_SIZE := Vector2i(480, 270)
## Room left for the window frame and the taskbar when picking the automatic size.
const SCREEN_MARGIN := Vector2i(0, 48)
## Menu colours the player can pick from, as [name, colour].
const ACCENTS := [
	["Bronze", Color("#d4a24a")],
	["Cendre", Color("#b8c4cc")],
	["Sang", Color("#d0455a")],
	["Lune", Color("#8fb4ff")],
	["Cierge", Color("#f0d68a")],
	["Lierre", Color("#7fc08a")],
]
## Actions the player can rebind, with their names in the menu.
const REBINDABLE := [
	[&"move_left", "Gauche"],
	[&"move_right", "Droite"],
	[&"move_up", "Haut"],
	[&"move_down", "Bas"],
	[&"jump", "Sauter"],
	[&"attack", "Attaquer"],
	[&"dash", "Roulade"],
	[&"parry", "Parade"],
	[&"harpoon", "Harpon"],
	[&"heal", "Se soigner (gourde)"],
	[&"technique", "Technique spéciale"],
	[&"swap_weapon", "Changer d'arme"],
	[&"book", "Livre"],
	[&"map", "Carte"],
	[&"pause", "Pause"],
]

var music_volume := 7
var sfx_volume := 8
var accent := 0
var fullscreen := false
## 0: the largest whole multiple of 480×270 that fits the screen.
var window_scale := 0
## Whole multiples only (sharp pixels, black borders) or stretched to fill the screen.
var pixel_perfect := true
## Index into BRIGHTNESS: the night is dark, but the player should still see where to land.
var brightness := 2
## Index into GAME_SPEEDS.
var game_speed := 0
## The harpoon bends toward the nearest Redite ahead instead of flying straight.
var aim_assist := false
## Index into DIALOGUE_SIZES.
var dialogue_size := 0
## Index into Lang.LANGUAGES.
var language := 0
## Off by default: the boss's health is read from the boss, not from a bar.
var boss_health_bar := false
## Tests turn this off so they never touch the player's real file.
var persist := true
## Which gamepad the bindings answer; -1 is every pad. Tests use a fake one so a real pad
## plugged into the machine cannot press buttons behind their backs.
var joypad_device := -1

## action -> [physical keycodes, joypad buttons], only for the actions the player changed.
var _bindings := {}
var _applied_display := []


func _ready() -> void:
	load_file()
	apply()


func brightness_factor() -> float:
	return BRIGHTNESS[brightness]


func accent_color() -> Color:
	return ACCENTS[accent][1]


func accent_name() -> String:
	return ACCENTS[accent][0]


## The largest window scale that fits the screen the window is on.
func max_scale() -> int:
	if DisplayServer.get_name() == "headless":
		return 1
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size - SCREEN_MARGIN
	return maxi(1, mini(usable.x / BASE_SIZE.x, usable.y / BASE_SIZE.y))


func scale_in_use() -> int:
	return clampi(window_scale, 1, max_scale()) if window_scale > 0 else max_scale()


func load_file() -> void:
	var file := ConfigFile.new()
	var error := file.load(PATH)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_error("Settings: could not read %s (%s); using the defaults. Delete the file to reset it." % [PATH, error_string(error)])
		return
	music_volume = clampi(file.get_value("audio", "music", music_volume), 0, VOLUME_STEPS)
	sfx_volume = clampi(file.get_value("audio", "sfx", sfx_volume), 0, VOLUME_STEPS)
	accent = clampi(file.get_value("menu", "accent", accent), 0, ACCENTS.size() - 1)
	fullscreen = file.get_value("display", "fullscreen", fullscreen)
	window_scale = maxi(0, file.get_value("display", "scale", window_scale))
	pixel_perfect = file.get_value("display", "pixel_perfect", pixel_perfect)
	boss_health_bar = file.get_value("display", "boss_health_bar", boss_health_bar)
	brightness = clampi(file.get_value("display", "brightness", brightness), 0, BRIGHTNESS.size() - 1)
	language = clampi(file.get_value("menu", "language", language), 0, Lang.LANGUAGES.size() - 1)
	game_speed = clampi(file.get_value("display", "game_speed", game_speed), 0, GAME_SPEEDS.size() - 1)
	aim_assist = file.get_value("display", "aim_assist", aim_assist)
	dialogue_size = clampi(file.get_value("display", "dialogue_size", dialogue_size), 0, DIALOGUE_SIZES.size() - 1)
	_bindings = file.get_value("controls", "bindings", {})
	apply_bindings()


## Applies the values (buses, window, bindings are live already) and writes them down.
func save() -> void:
	apply()
	changed.emit()
	if not persist:
		return
	var file := ConfigFile.new()
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "sfx", sfx_volume)
	file.set_value("menu", "accent", accent)
	file.set_value("menu", "language", language)
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "scale", window_scale)
	file.set_value("display", "pixel_perfect", pixel_perfect)
	file.set_value("display", "boss_health_bar", boss_health_bar)
	file.set_value("display", "brightness", brightness)
	file.set_value("display", "game_speed", game_speed)
	file.set_value("display", "aim_assist", aim_assist)
	file.set_value("display", "dialogue_size", dialogue_size)
	file.set_value("controls", "bindings", _bindings)
	var error := file.save(PATH)
	if error != OK:
		push_error("Settings: could not write %s (%s); preferences will not survive a restart." % [PATH, error_string(error)])


func apply() -> void:
	Lang.use(language)
	Engine.time_scale = GAME_SPEEDS[game_speed]
	Sound.set_volumes(float(music_volume) / VOLUME_STEPS, float(sfx_volume) / VOLUME_STEPS)
	var root := get_tree().root
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if pixel_perfect else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if DisplayServer.get_name() == "headless":
		return
	# Only touch the window when the display settings changed, so saving a volume does not
	# move it.
	var display := [fullscreen, scale_in_use()]
	if display == _applied_display:
		return
	_applied_display = display
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var size := BASE_SIZE * scale_in_use()
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## Makes `event` (a key or a gamepad button) the first binding of its kind for `action`. An
## action that already used it gets the replaced binding instead, so nothing is left unbound.
func rebind(action: StringName, event: InputEvent) -> void:
	var is_key := event is InputEventKey
	if not is_key and not event is InputEventJoypadButton:
		push_error("Settings.rebind: only keys and gamepad buttons can be bound, got %s." % event)
		return
	var code: int = event.physical_keycode if is_key else event.button_index
	var mine := _codes(action, is_key)
	var previous: int = mine[0] if not mine.is_empty() else -1
	for pair in REBINDABLE:
		var other: StringName = pair[0]
		if other == action:
			continue
		var theirs := _codes(other, is_key)
		var index := theirs.find(code)
		if index == -1:
			continue
		if previous == -1:
			theirs.remove_at(index)
		else:
			theirs[index] = previous
		_store(other, is_key, theirs)
	mine.erase(code)
	mine.insert(0, code)
	_store(action, is_key, mine)


func reset_bindings() -> void:
	_bindings.clear()
	apply_bindings()


## The InputMap from the project, then the player's changes on top.
func apply_bindings() -> void:
	InputMap.load_from_project_settings()
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				event.device = joypad_device
	for action: StringName in _bindings:
		if not InputMap.has_action(action):
			push_error("Settings: saved binding for unknown action \"%s\" ignored." % action)
			continue
		_set_events(action, _bindings[action][0], _bindings[action][1])


func _codes(action: StringName, keys: bool) -> Array:
	var codes := []
	for event in InputMap.action_get_events(action):
		if keys and event is InputEventKey:
			codes.append(event.physical_keycode)
		elif not keys and event is InputEventJoypadButton:
			codes.append(event.button_index)
	return codes


func _store(action: StringName, keys: bool, codes: Array) -> void:
	var key_codes := codes if keys else _codes(action, true)
	var pad_codes := _codes(action, false) if keys else codes
	_bindings[action] = [key_codes, pad_codes]
	_set_events(action, key_codes, pad_codes)


## Replaces the keys and buttons of `action`; stick motions stay as they are.
func _set_events(action: StringName, keys: Array, pads: Array) -> void:
	var motions := InputMap.action_get_events(action).filter(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion)
	InputMap.action_erase_events(action)
	for code in keys:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.device = -1
		InputMap.action_add_event(action, key)
	for code in pads:
		var button := InputEventJoypadButton.new()
		button.button_index = code
		button.device = joypad_device
		InputMap.action_add_event(action, button)
	for motion in motions:
		InputMap.action_add_event(action, motion)
