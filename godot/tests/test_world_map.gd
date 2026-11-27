extends RefCounted
## The Carte: every room placed from its exits, none on top of another; pins come and go.

var t


func test_every_room_is_placed_once_without_overlap() -> void:
	var rooms := WorldMap.rooms()
	var files := Array(DirAccess.get_files_at(WorldMap.ROOMS_DIR)).filter(func(file: String) -> bool: return file.trim_suffix(".remap").ends_with(".tscn"))
	t.eq(rooms.size(), files.size(), "every room is reached from the chasm")
	var areas := {}
	for path: String in rooms:
		areas[path] = Rect2i(rooms[path].origin, rooms[path].size)
	for a: String in areas:
		for b: String in areas:
			if a < b:
				t.ok(not areas[a].intersects(areas[b]), "%s and %s do not overlap" % [a.get_file(), b.get_file()])


func test_neighbours_touch_at_their_exits() -> void:
	var rooms := WorldMap.rooms()
	var chasm: Rect2i = Rect2i(rooms[Game.START_ROOM].origin, rooms[Game.START_ROOM].size)
	var moat: Rect2i = Rect2i(rooms["res://scenes/rooms/douves_01.tscn"].origin, rooms["res://scenes/rooms/douves_01.tscn"].size)
	t.eq(moat.position.x, chasm.end.x, "the moat starts where the chasm ends")


func test_pins_are_set_and_lifted() -> void:
	var arsenal := Arsenal.new()
	arsenal.toggle_pin(Vector2(10, 10), 1, 4.0)
	t.eq(arsenal.pins.size(), 1, "a pin is set")
	arsenal.toggle_pin(Vector2(12, 11), 0, 4.0)
	t.eq(arsenal.pins.size(), 0, "set again close by, it is lifted")
	arsenal.toggle_pin(Vector2(30, 30), 3, 4.0)
	var again := Arsenal.new()
	again.load_dict(arsenal.to_dict())
	t.eq(again.pins.size(), 1, "pins are saved")
