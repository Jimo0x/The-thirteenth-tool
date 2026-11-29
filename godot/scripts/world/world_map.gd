class_name WorldMap
extends RefCounted
## Where every room sits in one world, in tiles, worked out from how the exits meet: starting from
## the chasm, a neighbour is laid against the edge its exit is on, lined up so that the spawn the
## exit leads to faces the exit. Each room also gets a little picture, one pixel per tile, for the
## Carte in the Livre.

const ROOMS_DIR := "res://scenes/rooms/"
const FAR_SHORE := "res://scenes/rooms/rive_01.tscn"
## Tiles of open water between Sainte-Vesprée and the far shore on the Carte.
const SEA := 24
## The picture is drawn in greys and tinted with its zone's ink on the Carte.
const SOLID := Color(0.32, 0.32, 0.32)
const ONE_WAY := Color(0.5, 0.5, 0.5, 0.7)
const HAZARD := Color(1.0, 0.45, 0.4)
const OPEN := Color(1.0, 1.0, 1.0, 0.5)
## The zones of Sainte-Vesprée, by the prefix of their rooms' files, with their ink on the Carte.
## Each zone is an hour of the night Aubin died, struck as Ysolde first enters it.
const ZONES := {
	"gouffre": {name = "Le Gouffre", ink = Color("#5a4a6e"), hour = "Six heures du soir", line = "La cloche a sonné contre l'heure. Ysolde tombe."},
	"douves": {name = "Les Douves", ink = Color("#3f6a32"), hour = "Sept heures", line = "Aubin longeait les douves, sa lanterne à la main."},
	"marais": {name = "Le Marais d'Aubin", ink = Color("#2f6a64"), hour = "Huit heures", line = "Le marais l'a pris. Le corbillard n'est pas venu."},
	"crypte": {name = "Les Cryptes", ink = Color("#6e4630"), hour = "Neuf heures", line = "La chapelle brûle. Sous elle, les morts chantent la messe."},
	"catacombes": {name = "Les Cryptes", ink = Color("#6e4630"), hour = "Neuf heures", line = "La chapelle brûle. Sous elle, les morts chantent la messe."},
	"ville": {name = "La Ville basse", ink = Color("#8a5a1e"), hour = "Dix heures", line = "On a fermé les portes. Personne n'est sorti le chercher."},
	"chateau": {name = "Le Château", ink = Color("#7e2626"), hour = "Onze heures", line = "Le Bailli a signé l'ordre, et la fonderie s'est tue."},
	"nef": {name = "La Nef", ink = Color("#36468e"), hour = "Onze heures et demie", line = "Dans le vitrail, l'Ange compte les coups."},
	"beffroi": {name = "Le Beffroi", ink = Color("#8a7418"), hour = "Minuit", line = "Douze coups. Le treizième attend sa sonneuse."},
	"rive": {name = "L'Autre Rive", ink = Color("#8a3a6e"), hour = "La treizième heure", line = "Elle n'existe sur aucune horloge. On y joue la nuit d'Aubin, tous les soirs, à guichets fermés."},
}
## Map markers, by layout glyph (bosses and pickups are added from Room).
const MARKS := {"v": &"shrine", "f": &"forge", "n": &"folk", "e": &"souvenir", "c": &"treasure", "a": &"treasure", "m": &"treasure", "d": &"treasure", "S": &"treasure"}

## room path -> {origin: Vector2i, size: Vector2i (tiles), picture: ImageTexture, shrines: Array[Vector2i],
##   zone: String, marks: Array of {kind, cell, id}, links: Array[String] (rooms its exits lead to)}
static var _rooms := {}


static func rooms() -> Dictionary:
	if _rooms.is_empty():
		_build()
	return _rooms


## A point of a room (local pixels) in world tiles.
static func to_world(room_path: String, local: Vector2) -> Vector2:
	if not rooms().has(room_path):
		return Vector2.ZERO
	return Vector2(rooms()[room_path].origin) + local / Room.TILE


static func _build() -> void:
	var scenes := {}
	for file in DirAccess.get_files_at(ROOMS_DIR):
		file = file.trim_suffix(".remap")  # exported builds list the imported name
		if file.ends_with(".tscn"):
			scenes[ROOMS_DIR + file] = load(ROOMS_DIR + file).instantiate()
	_rooms[Game.START_ROOM] = _entry(scenes[Game.START_ROOM], Vector2i.ZERO)
	_walk(scenes, Game.START_ROOM)
	# The far shore is reached by boat, not by a door: a land of its own, laid out apart.
	var east := 0
	for entry: Dictionary in _rooms.values():
		east = maxi(east, entry.origin.x + entry.size.x)
	_rooms[FAR_SHORE] = _entry(scenes[FAR_SHORE], Vector2i(east + SEA, 0))
	_walk(scenes, FAR_SHORE)
	for room: Room in scenes.values():
		room.free()


## Lays out every room reached by doors from `start`, already placed.
static func _walk(scenes: Dictionary, start: String) -> void:
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var path: String = queue.pop_front()
		var room: Room = scenes[path]
		var here: Dictionary = _rooms[path]
		for exit: RoomExit in room.find_children("*", "RoomExit", false, false):
			if _rooms.has(exit.target_room) or not scenes.has(exit.target_room):
				continue
			var next: Room = scenes[exit.target_room]
			var spawn := next.get_node_or_null(NodePath(exit.target_spawn)) as Node2D
			if spawn == null:
				push_error("WorldMap: %s leads to spawn \"%s\" that %s lacks." % [path, exit.target_spawn, exit.target_room])
				continue
			_rooms[exit.target_room] = _entry(next, _neighbour_origin(here, exit.position / Room.TILE, RoomLayout.parse(next.layout), spawn.position / Room.TILE))
			queue.append(exit.target_room)


## Lays the next room against the edge of `here` nearest to the exit, lined up on the spawn.
static func _neighbour_origin(here: Dictionary, exit: Vector2, next: RoomLayout, spawn: Vector2) -> Vector2i:
	var size: Vector2i = here.size
	var origin: Vector2i = here.origin
	var to_edge := [exit.x, size.x - exit.x, exit.y, size.y - exit.y]
	var line_up := Vector2i((exit - spawn).round()) + origin
	match to_edge.find(to_edge.min()):
		0:
			return Vector2i(origin.x - next.width, line_up.y)
		1:
			return Vector2i(origin.x + size.x, line_up.y)
		2:
			return Vector2i(line_up.x, origin.y - next.height)
	return Vector2i(line_up.x, origin.y + size.y)


static func _entry(room: Room, origin: Vector2i) -> Dictionary:
	var layout := RoomLayout.parse(room.layout)
	var image := Image.create(layout.width, layout.height, false, Image.FORMAT_RGBA8)
	for y in layout.height:
		for x in layout.width:
			var color: Color = {RoomLayout.SOLID: SOLID, RoomLayout.ONE_WAY: ONE_WAY, RoomLayout.HAZARD: HAZARD}.get(layout.cell(x, y), OPEN)
			image.set_pixel(x, y, color)
	var shrines: Array[Vector2i] = []
	var marks: Array[Dictionary] = []
	var room_id := room.scene_file_path.get_file().get_basename()
	for entity in layout.entities:
		var glyph: String = entity[0]
		var cell: Vector2i = entity[1]
		if glyph == "v":
			shrines.append(cell)
		if MARKS.has(glyph):
			marks.append({kind = MARKS[glyph], cell = cell, id = "souvenir:%s" % room_id if glyph == "e" else ""})
		elif glyph in Room.BOSS_GLYPHS:
			marks.append({kind = &"boss", cell = cell, id = ""})
		elif Room.PICKUPS.has(glyph):
			marks.append({kind = &"treasure", cell = cell, id = "%s:%s:%d:%d" % [Room.PICKUPS[glyph], room_id, cell.x, cell.y]})
	var links: Array[String] = []
	for exit: RoomExit in room.find_children("*", "RoomExit", false, false):
		links.append(exit.target_room)
	return {origin = origin, size = Vector2i(layout.width, layout.height), picture = ImageTexture.create_from_image(image), shrines = shrines, zone = zone_of(room.scene_file_path), marks = marks, links = links}


## The zone key of a room path ("res://…/douves_02.tscn" -> "douves").
static func zone_of(room_path: String) -> String:
	var prefix := room_path.get_file().get_basename().get_slice("_", 0)
	return prefix if ZONES.has(prefix) else "gouffre"
