extends RefCounted

var t


func test_parse_dimensions_and_cells() -> void:
	var layout := RoomLayout.parse("....\n.-^.\n#...")
	t.eq(layout.width, 4, "width")
	t.eq(layout.height, 3, "height")
	t.eq(layout.cell(0, 2), RoomLayout.SOLID, "# is solid")
	t.eq(layout.cell(1, 1), RoomLayout.ONE_WAY, "- is one-way")
	t.eq(layout.cell(2, 1), RoomLayout.HAZARD, "^ is hazard")
	t.eq(layout.cell(3, 0), RoomLayout.EMPTY, ". is empty")
	t.eq(layout.cell(9, 9), RoomLayout.EMPTY, "outside the grid is empty")


func test_ragged_layout_is_rejected() -> void:
	t.expect_error("ragged rows")
	var layout := RoomLayout.parse("....\n...\n....")
	t.eq(layout.width, 0, "ragged layout is empty")
	t.eq(layout.height, 0, "ragged layout has no rows")


func test_empty_text_is_rejected() -> void:
	t.expect_error("empty layout text")
	var layout := RoomLayout.parse("  \n ")
	t.eq(layout.width, 0, "width")
	t.eq(layout.height, 0, "height")


func test_unknown_glyph_is_rejected() -> void:
	t.expect_error("unknown glyph")
	var layout := RoomLayout.parse("..Z.")
	t.eq(layout.width, 0, "unknown glyph gives an empty layout")


const TEST_LAYOUT := "##########\n#........#\n#........#\n..........\n..........\n#####^^###\n##########"


func _instantiate_test_room() -> Room:
	var room := Room.new()
	room.room_id = &"test"
	room.layout = TEST_LAYOUT
	for spawn in [[&"start", Vector2(40, 64)], [&"hazard", Vector2(88, 72)]]:
		var marker := Marker2D.new()
		marker.name = spawn[0]
		marker.position = spawn[1]
		marker.add_to_group(&"spawn")
		room.add_child(marker)
		marker.owner = room  # Room only reads markers saved with it, like a scene's
	var exit := RoomExit.new()
	exit.name = "Exit"
	exit.collision_layer = 0
	exit.collision_mask = 2
	exit.target_room = "res://scenes/rooms/douves_02.tscn"
	exit.position = Vector2(152, 64)
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(16, 32)
	exit.add_child(shape)
	room.add_child(exit)
	t.root.add_child(room)
	return room


func test_room_spawn_lookup() -> void:
	var room := _instantiate_test_room()
	t.eq(room.spawn_position(&"start"), room.get_node("start").global_position, "start marker")
	room.queue_free()


func test_missing_spawn_returns_origin_and_errors() -> void:
	var room := _instantiate_test_room()
	t.expect_error("no spawn named nowhere")
	t.eq(room.spawn_position(&"nowhere"), Vector2.ZERO, "falls back to the origin")
	room.queue_free()


func test_tile_layers_collide_on_the_right_physics_layers() -> void:
	var room := _instantiate_test_room()
	var main_set: TileSet = room.get_node("Tiles").tile_set
	var hazard_set: TileSet = room.get_node("Hazards").tile_set
	t.eq(main_set.get_physics_layer_collision_layer(0), 1, "tiles on world layer only")
	t.eq(hazard_set.get_physics_layer_collision_layer(0), 1 << 5, "hazards on hazard layer only")
	t.eq(room.get_node("Deco").tile_set.get_physics_layers_count(), 0, "caps do not collide")
	room.queue_free()


func test_hazard_tile_hurts_player() -> void:
	var room := _instantiate_test_room()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = room.spawn_position(&"start")
	await t.physics_frames(2)
	t.eq(player.health.hp, 100, "safe on start")
	player.global_position = room.spawn_position(&"hazard")
	await t.physics_frames(2)
	t.eq(player.health.hp, 80, "spikes cost 20")
	room.queue_free()


func test_exit_emits_target() -> void:
	var room := _instantiate_test_room()
	var exit: RoomExit = room.get_node("Exit")
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = exit.global_position
	var received := []
	exit.entered.connect(func(path, spawn): received.append([path, spawn]))
	await t.physics_frames(3)
	t.eq(received, [[exit.target_room, exit.target_spawn]], "exit fires once with its target")
	room.queue_free()


func test_entity_glyphs_are_listed_and_left_empty() -> void:
	var layout := RoomLayout.parse("*h.\n###")
	t.eq(layout.entities, [["*", Vector2i(0, 0)], ["h", Vector2i(1, 0)]], "entities in reading order")
	t.eq(layout.cell(1, 0), RoomLayout.EMPTY, "an entity cell is empty")


func test_outside_counts_as_solid_for_tiling() -> void:
	var layout := RoomLayout.parse("...\n###")
	t.ok(layout.is_solid(-1, 1), "past the left edge")
	t.ok(not layout.is_solid(0, 0), "an empty cell")


func test_tiles_follow_their_neighbours() -> void:
	var layout := RoomLayout.parse("......\n.####.\n.####.\n######")
	var none := Vector2i(-1, -1)
	t.eq(Room.pick_tile(layout, 1, 1)[0], Room.CASTLE_TILES.top_left, "top-left corner")
	t.eq(Room.pick_tile(layout, 4, 1)[0], Room.CASTLE_TILES.top_right, "top-right corner")
	t.ok(Room.pick_tile(layout, 2, 1)[0] in Room.CASTLE_TILES.top.reduce(func(all, pair): return all + pair, []), "a top in the middle")
	t.eq(Room.pick_tile(layout, 2, 1)[1], Room.pick_tile(layout, 2, 1)[0] + Vector2i(0, -1), "and its cap above")
	t.eq(Room.pick_tile(layout, 1, 2), [Room.CASTLE_TILES.fill_left, none], "a left wall face")
	t.eq(Room.pick_tile(layout, 2, 3)[1], none, "buried tiles have no cap")


func _one_way_room() -> Room:
	var room := Room.new()
	room.layout = ".....\n.....\n.....\n..-..\n.....\n.....\n.....\n#####"
	t.root.add_child(room)
	return room


func _body_at(room: Room, position: Vector2) -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(12, 32)
	body.add_child(shape)
	body.position = position
	room.add_child(body)
	return body


func test_a_plank_stops_a_body_from_below() -> void:
	var room := _one_way_room()
	var body := _body_at(room, Vector2(40, 90))  # below the tile (row 3 is y 48..64)
	for i in 30:
		body.velocity = Vector2(0, -200)
		body.move_and_slide()
		await t.physics_frames(1)
	t.near(body.position.y, 64.0 + 16.0, 1.0, "the plank is a ceiling from below")
	room.queue_free()


func test_one_way_tile_catches_a_falling_body() -> void:
	var room := _one_way_room()
	var body := _body_at(room, Vector2(40, 10))
	for i in 60:
		body.velocity = Vector2(0, 300)
		body.move_and_slide()
		await t.physics_frames(1)
	t.ok(body.is_on_floor(), "body lands on the plank")
	t.near(body.position.y, 48.0 - 16.0, 1.0, "body rests on top of the tile")
	room.queue_free()


func test_hall_ledge_corners_are_solid_from_below() -> void:
	var room := Room.new()
	room.biome = &"hall"
	room.layout = "........\n........\n........\n...###..\n........\n........\n........\n########"
	t.root.add_child(room)
	var body := _body_at(room, Vector2(56, 90))  # under the ledge's left corner
	for i in 30:
		body.velocity = Vector2(0, -200)
		body.move_and_slide()
		await t.physics_frames(1)
	t.ok(body.position.y > 64.0, "the château's corner stone stops her head (y %s)" % body.position.y)
	room.queue_free()


func test_a_false_wall_breaks_open_for_good() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	var room := Room.new()
	room.room_id = &"test"
	room.layout = "#####\n#.W.#\n#.W.#\n#####"
	t.root.add_child(room)
	var tiles: TileMapLayer = room.get_node("Tiles")
	t.ok(tiles.get_cell_source_id(Vector2i(2, 1)) != -1, "a false wall is tiled like stone")
	var wall: BreakableWall = room.find_children("*", "BreakableWall", false, false)[0]
	t.eq(wall.cells.size(), 2, "the stacked cells make one wall")
	for i in BreakableWall.HITS:
		wall.take_hit(1, 0.0)
	t.eq(tiles.get_cell_source_id(Vector2i(2, 2)), -1, "enough blows open it")
	t.ok("wall:test:2:1" in player.arsenal.found, "and it is remembered")
	room.free()
	var again := Room.new()
	again.room_id = &"test"
	again.layout = "#####\n#.W.#\n#.W.#\n#####"
	t.root.add_child(again)
	t.eq(again.get_node("Tiles").get_cell_source_id(Vector2i(2, 1)), -1, "it stays open on the next visit")
	t.eq(again.find_children("*", "BreakableWall", false, false).size(), 0, "with no wall left to break")
	again.free()
	player.free()


## Ysolde stands 40 px tall: every space she can stand in is 3 tiles high, or a 1-tile crawl.
func test_no_room_has_a_two_tile_high_gap() -> void:
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		var layout := RoomLayout.parse(room.layout)
		room.free()
		var low: Array[Vector2i] = []
		for y in layout.height:
			for x in layout.width:
				if layout.is_solid(x, y) or not (layout.is_solid(x, y + 1) or layout.cell(x, y + 1) == RoomLayout.ONE_WAY):
					continue
				var top := y
				while top >= 0 and not layout.is_solid(x, top):
					top -= 1
				if top >= 0 and y - top == 2:
					low.append(Vector2i(x, y))
		t.ok(low.is_empty(), "%s: no 2-tile gap %s" % [file, low])


func test_a_gate_column_has_stone_over_it() -> void:
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		var layout := RoomLayout.parse(room.layout)
		room.free()
		var gates: Array = layout.entities.filter(func(entity: Array) -> bool: return entity[0] == "G").map(func(entity: Array) -> Vector2i: return entity[1])
		var standable := gates.filter(func(cell: Vector2i) -> bool: return not cell + Vector2i.UP in gates and not layout.is_solid(cell.x, cell.y - 1))
		t.ok(standable.is_empty(), "%s: no gate to stand on %s" % [file, standable])


func test_no_way_out_while_the_gates_are_down() -> void:
	var room := _instantiate_test_room()
	var gate := Gate.new()
	gate.position = Vector2(-64, 0)
	room.add_child(gate)
	gate.set_physics_process(false)  # held shut, as while its boss stands
	var exit: RoomExit = room.get_node("Exit")
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = exit.global_position
	var received := []
	exit.entered.connect(func(path, spawn): received.append([path, spawn]))
	await t.physics_frames(3)
	t.eq(received, [], "the exit stays shut behind a closed gate")
	room.queue_free()


func test_she_cannot_jump_out_over_an_open_sky() -> void:
	var room := Room.new()
	room.layout = "......\n......\n......\n######"
	t.root.add_child(room)
	var body := _body_at(room, Vector2(40, 30))
	for i in 30:
		body.velocity = Vector2(0, -300)
		body.move_and_slide()
		await t.physics_frames(1)
	t.ok(body.position.y >= 16.0 - 0.5, "the sky is closed one tile up (y %s)" % body.position.y)
	room.queue_free()


## No screen of any room holds more than MOST_PER_SCREEN Redites (champions included): a zone is
## crossed, not besieged.
func test_no_screen_is_crowded_with_redites() -> void:
	const MOST_PER_SCREEN := 3
	var screen := Vector2i(30, 17)
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		var foes: Array = RoomLayout.parse(room.layout).entities.filter(func(entity: Array) -> bool: return entity[0] in "hgswzjiM" or Champion.ALL.has(entity[0])).map(func(entity: Array) -> Vector2i: return entity[1])
		room.free()
		var worst := 0
		for foe: Vector2i in foes:
			for corner in [foe, foe - screen + Vector2i.ONE, Vector2i(foe.x, foe.y - screen.y + 1), Vector2i(foe.x - screen.x + 1, foe.y)]:
				var window := Rect2i(corner, screen)
				worst = maxi(worst, foes.filter(func(other: Vector2i) -> bool: return window.has_point(other)).size())
		t.ok(worst <= MOST_PER_SCREEN, "%s: at most %d Redites on one screen (%d)" % [file, MOST_PER_SCREEN, worst])


func test_a_cracked_slab_only_gives_way_under_the_iron_ball() -> void:
	var room := Room.new()
	room.room_id = &"test"
	room.layout = "#######\n#.....#\n#.....#\n#.....#\n##===##\n#.....#\n#######"
	t.root.add_child(room)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	var tiles: TileMapLayer = room.get_node("Tiles")
	var slabs := room.find_children("*", "BreakableWall", false, false)
	t.eq(slabs.size(), 1, "the cells side by side make one slab")
	var slab: BreakableWall = slabs[0]
	t.ok(slab.heavy and slab.cells.size() == 3, "lying flat, three cells wide")
	for i in BreakableWall.HITS * 2:
		slab.take_hit(1, 0.0)
	t.ok(tiles.get_cell_source_id(Vector2i(3, 4)) != -1, "blades only ring on it")
	player.global_position = Vector2(3.5 * Room.TILE, 4 * Room.TILE - Player.BODY_SIZE.y / 2.0)
	player._land_heavy()
	t.eq(tiles.get_cell_source_id(Vector2i(3, 4)), -1, "the iron ball comes down and it gives way")
	t.ok("wall:test:2:4" in player.arsenal.found, "and it is remembered")
	room.free()
