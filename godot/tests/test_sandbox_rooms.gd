extends RefCounted
## The five sandbox rooms: each loads, the player fits at every spawn, every exit
## leads to a real spawn, and the rooms form a loop you can walk both ways.

var t

const ROOMS := ["sandbox_01", "sandbox_02", "sandbox_03", "sandbox_04", "sandbox_05"]
const MIN_SIZE := Vector2i(480, 270)


func _path(room_name: String) -> String:
	return "res://scenes/rooms/%s.tscn" % room_name


func _player_rect(at: Vector2) -> Rect2:
	return Rect2(at - Player.BODY_SIZE / 2.0, Player.BODY_SIZE)


func _exit_rect(exit: RoomExit) -> Rect2:
	var shape: CollisionShape2D = exit.get_node("Shape")
	var size: Vector2 = shape.shape.size
	return Rect2(shape.global_position - size / 2.0, size)


func _spawns(room: Room) -> Array[Marker2D]:
	var spawns: Array[Marker2D] = []
	for marker: Marker2D in room.find_children("*", "Marker2D", false):
		if marker.is_in_group(&"spawn"):
			spawns.append(marker)
	return spawns


func test_sandbox_01_loads() -> void:
	await _check_room("sandbox_01")


func test_sandbox_02_loads() -> void:
	await _check_room("sandbox_02")


func test_sandbox_03_loads() -> void:
	await _check_room("sandbox_03")


func test_sandbox_04_loads() -> void:
	await _check_room("sandbox_04")


func test_sandbox_05_loads() -> void:
	await _check_room("sandbox_05")


func _check_room(room_name: String) -> void:
	if not ResourceLoader.exists(_path(room_name)):
		t.ok(false, "%s.tscn exists" % room_name)
		return
	var room: Room = load(_path(room_name)).instantiate()
	t.root.add_child(room)
	await t.physics_frames(2)  # lets the ShadowWorld project its initial shadows
	t.eq(room.room_id, StringName(room_name), "room_id matches the file")
	t.ok(room.bounds.size.x >= MIN_SIZE.x and room.bounds.size.y >= MIN_SIZE.y, "%s is at least one screen (%s)" % [room_name, room.bounds.size])
	t.ok(room.has_node("ShadowWorld"), "%s has a ShadowWorld" % room_name)
	if not room.has_node("ShadowWorld"):
		room.queue_free()
		return
	var exits: Array[RoomExit] = []
	exits.assign(room.find_children("*", "RoomExit", false))
	t.ok(room.has_node("start") and room.get_node("start").is_in_group(&"spawn"), "%s has a start spawn" % room_name)
	var shadows: Array[PackedVector2Array] = room.get_node("ShadowWorld").shadow_polygons()
	for spawn in _spawns(room):
		var body := _player_rect(spawn.global_position)
		t.ok(room.solid_rects(body).all(func(solid: Rect2) -> bool: return not solid.intersects(body)), "%s/%s clear of tiles" % [room_name, spawn.name])
		t.ok(shadows.all(func(shadow: PackedVector2Array) -> bool: return not OverlapResolver.overlaps(body, shadow)), "%s/%s clear of shadows" % [room_name, spawn.name])
		t.ok(exits.all(func(exit: RoomExit) -> bool: return not _exit_rect(exit).intersects(body)), "%s/%s clear of exits" % [room_name, spawn.name])
	_check_walled(room, exits)
	for exit in exits:
		_check_exit_target(room_name, exit)
	room.queue_free()


## A gap in the border would let a push or a fall carry the player out of the grid.
func _check_walled(room: Room, exits: Array[RoomExit]) -> void:
	var holes := []
	var cells := room.bounds.size / Room.TILE
	for y in cells.y:
		for x in cells.x:
			if x != 0 and y != 0 and x != cells.x - 1 and y != cells.y - 1:
				continue
			var center := room.global_position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Room.TILE
			if not room.solid_rects(Rect2(center, Vector2.ZERO)).is_empty():
				continue
			if not exits.any(func(exit: RoomExit) -> bool: return _exit_rect(exit).has_point(center)):
				holes.append(Vector2i(x, y))
	t.eq(holes, [], "%s border is solid except at exits" % room.room_id)


func _check_exit_target(room_name: String, exit: RoomExit) -> void:
	var label := "%s/%s -> %s:%s" % [room_name, exit.name, exit.target_room.get_file(), exit.target_spawn]
	if not ResourceLoader.exists(exit.target_room):
		t.ok(false, "%s: target scene exists" % label)
		return
	var target: Node = load(exit.target_room).instantiate()
	var spawn := target.get_node_or_null(NodePath(exit.target_spawn))
	t.ok(spawn is Marker2D and spawn.is_in_group(&"spawn"), "%s: target spawn exists" % label)
	target.free()


func test_rooms_loop_forward_and_back() -> void:
	for i in ROOMS.size():
		var room_name: String = ROOMS[i]
		if not ResourceLoader.exists(_path(room_name)):
			t.ok(false, "%s.tscn exists" % room_name)
			continue
		var room: Node = load(_path(room_name)).instantiate()
		var next: String = ROOMS[(i + 1) % ROOMS.size()]
		var previous: String = ROOMS[i - 1]
		var forward := room.get_node_or_null("ExitForward") as RoomExit
		var back := room.get_node_or_null("ExitBack") as RoomExit
		t.ok(forward != null and forward.target_room == _path(next) and forward.target_spawn == StringName("from_" + room_name), "%s leads forward to %s" % [room_name, next])
		t.ok(back != null and back.target_room == _path(previous) and back.target_spawn == StringName("from_" + room_name), "%s leads back to %s" % [room_name, previous])
		room.free()


func test_every_room_starts_in_the_dark() -> void:
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	for room_name in ROOMS:
		if not ResourceLoader.exists(_path(room_name)):
			t.ok(false, "%s.tscn exists" % room_name)
			continue
		game.load_room(_path(room_name), &"start")
		await t.physics_frames(3)
		t.ok(not game.player.is_lit(), "%s start is a dark, safe spot" % room_name)
	game.queue_free()
