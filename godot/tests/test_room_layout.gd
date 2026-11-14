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
	var layout := RoomLayout.parse("....\n...\n....")
	t.eq(layout.width, 0, "ragged layout is empty")
	t.eq(layout.height, 0, "ragged layout has no rows")


func _instantiate_test_room() -> Room:
	var room: Room = load("res://scenes/rooms/test_room.tscn").instantiate()
	t.root.add_child(room)
	return room


func test_room_spawn_lookup() -> void:
	var room := _instantiate_test_room()
	t.eq(room.spawn_position(&"start"), room.get_node("start").global_position, "start marker")
	room.queue_free()


func test_tile_layers_collide_on_the_right_physics_layers() -> void:
	var room := _instantiate_test_room()
	var main_set: TileSet = room.get_node("Tiles").tile_set
	var hazard_set: TileSet = room.get_node("Hazards").tile_set
	t.eq(main_set.get_physics_layers_count(), 1, "one physics layer on tiles")
	t.eq(main_set.get_physics_layer_collision_layer(0), 1, "tiles on world layer only")
	t.eq(hazard_set.get_physics_layers_count(), 1, "one physics layer on hazards")
	t.eq(hazard_set.get_physics_layer_collision_layer(0), 1 << 5, "hazards on hazard layer only")
	room.queue_free()



func test_hazard_tile_hurts_player() -> void:
	var room := _instantiate_test_room()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = room.spawn_position(&"start")
	await t.physics_frames(2)
	t.eq(player.health.hp, 5, "safe on start")
	player.global_position = room.spawn_position(&"hazard")
	await t.physics_frames(2)
	t.eq(player.health.hp, 4, "hazard costs one hp")
	room.queue_free()


func test_exit_emits_target() -> void:
	var room := _instantiate_test_room()
	var exit: RoomExit = room.get_node("ExitToSandbox")
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = exit.global_position
	var received := []
	exit.entered.connect(func(path, spawn): received.append([path, spawn]))
	await t.physics_frames(3)
	t.eq(received, [[exit.target_room, exit.target_spawn]], "exit fires once with its target")
	room.queue_free()
