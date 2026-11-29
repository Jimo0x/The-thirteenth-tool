extends RefCounted
## Every lived-in house of the town: its door leads inside, a furnished room with a wall behind,
## and its way out sets her down in the street before that same door.

var t


func test_every_house_leads_in_and_back_out_before_its_door() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	for street: StringName in Door.HOUSES:
		for column: int in Door.HOUSES[street]:
			var interior: String = Door.HOUSES[street][column]
			var name := interior.get_file().get_basename()
			game.load_room(interior, &"start")
			await t.physics_frames(2)
			t.eq(game.room.room_id, StringName(name), "%s opens" % name)
			var furniture := game.room.get_children().filter(func(node: Node) -> bool: return node is Prop)
			t.ok(furniture.size() >= 2, "%s is furnished" % name)
			var way_out: Array = game.room.get_children().filter(func(node: Node) -> bool: return node is Door)
			t.eq(way_out.size(), 1, "%s has its door out" % name)
			t.eq(way_out[0].target_room, Door.STREETS_DIR + street + ".tscn", "%s opens onto %s" % [name, street])
			game.load_room(way_out[0].target_room, way_out[0].target_spawn)
			await t.physics_frames(2)
			t.near(game.player.global_position.x, (column + 0.5) * Room.TILE, 1.0, "out of %s, she stands before its door" % name)
	game.queue_free()
	SaveGame.erase()
