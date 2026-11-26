extends Node
## The player's preferences, kept in user://settings.cfg: volumes, menu colour, fullscreen, and
## whether the opening story has been seen.

signal changed

const PATH := "user://settings.cfg"
const VOLUME_STEPS := 10
## Menu colours the player can pick from, as [name, colour].
const ACCENTS := [
	["Bronze", Color("#d4a24a")],
	["Cendre", Color("#b8c4cc")],
	["Sang", Color("#d0455a")],
	["Lune", Color("#8fb4ff")],
	["Cierge", Color("#f0d68a")],
	["Lierre", Color("#7fc08a")],
]

var music_volume := 7
var sfx_volume := 8
var accent := 0
var fullscreen := false
var story_seen := false
## Tests turn this off so they never touch the player's real file.
var persist := true


func _ready() -> void:
	load_file()
	apply()


func accent_color() -> Color:
	return ACCENTS[accent][1]


func accent_name() -> String:
	return ACCENTS[accent][0]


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
	story_seen = file.get_value("story", "seen", story_seen)


## Applies the values (buses, window) and writes them down.
func save() -> void:
	apply()
	changed.emit()
	if not persist:
		return
	var file := ConfigFile.new()
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "sfx", sfx_volume)
	file.set_value("menu", "accent", accent)
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("story", "seen", story_seen)
	var error := file.save(PATH)
	if error != OK:
		push_error("Settings: could not write %s (%s); preferences will not survive a restart." % [PATH, error_string(error)])


func apply() -> void:
	Sound.set_volumes(float(music_volume) / VOLUME_STEPS, float(sfx_volume) / VOLUME_STEPS)
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
