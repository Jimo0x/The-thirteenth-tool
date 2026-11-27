class_name SaveGame
extends RefCounted
## The game as it was at the last Cierge votif: the room to wake up in and what Ysolde carries.

## Tests point this at a file of their own.
static var path := "user://save.cfg"


static func exists() -> bool:
	return FileAccess.file_exists(path)


static func write(room_path: String, arsenal: Arsenal, bosses_down: Array[String], bosses_met: Array[String] = []) -> void:
	var file := ConfigFile.new()
	file.set_value("game", "room", room_path)
	file.set_value("game", "arsenal", arsenal.to_dict())
	file.set_value("game", "bosses_down", bosses_down)
	file.set_value("game", "bosses_met", bosses_met)
	var error := file.save(path)
	if error != OK:
		push_error("SaveGame: could not write %s (%s); this rest was not saved." % [path, error_string(error)])


## {room, arsenal, bosses_down, bosses_met} or {} when there is no usable save.
static func read() -> Dictionary:
	if not exists():
		return {}
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK:
		push_error("SaveGame: could not read %s (%s); starting a new game. Delete the file to clear this." % [path, error_string(error)])
		return {}
	var room_path: String = file.get_value("game", "room", "")
	if not ResourceLoader.exists(room_path):
		push_error("SaveGame: saved room \"%s\" no longer exists; starting a new game." % room_path)
		return {}
	return {room = room_path, arsenal = file.get_value("game", "arsenal", {}), bosses_down = file.get_value("game", "bosses_down", []), bosses_met = file.get_value("game", "bosses_met", [])}


static func erase() -> void:
	if not exists():
		return
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if error != OK:
		push_error("SaveGame: could not delete %s (%s); the old game will load again." % [path, error_string(error)])
