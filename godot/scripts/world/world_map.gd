class_name WorldMap
extends RefCounted
## Where every room sits in one world, in tiles, worked out from how the exits meet: starting from
## the chasm, a neighbour is laid against the edge its exit is on, lined up so that the spawn the
## exit leads to faces the exit. Each room also gets a little picture, one pixel per tile, for the
## Carte in the Livre.

const ROOMS_DIR := "res://scenes/rooms/"
const SOLID := Color("#2b1c12")
const ONE_WAY := Color(0.17, 0.11, 0.07, 0.6)
const HAZARD := Color("#8a2a18")
const OPEN := Color(0.85, 0.77, 0.6, 0.55)

## room path -> {origin: Vector2i, size: Vector2i (tiles), picture: ImageTexture, shrines: Array[Vector2i]}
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
	var queue: Array[String] = [Game.START_ROOM]
	_rooms[Game.START_ROOM] = _entry(scenes[Game.START_ROOM], Vector2i.ZERO)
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
	for room: Room in scenes.values():
		room.free()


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
	for entity in layout.entities:
		if entity[0] == "v":
			shrines.append(entity[1])
	return {origin = origin, size = Vector2i(layout.width, layout.height), picture = ImageTexture.create_from_image(image), shrines = shrines}
