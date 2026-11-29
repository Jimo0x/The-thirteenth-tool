extends RefCounted
## A fallen boss leaves its body and, on it, the part Ysolde tears off for its power; the Beffroi
## stays sealed until every one of them has fallen.

var t


func _kill_the_angel(game: Game) -> Vector2:
	game.load_room("res://scenes/rooms/nef_03.tscn", &"start")
	await t.physics_frames(2)
	var angel: Angel = game.room.find_children("*", "Angel", false, false)[0]
	var fell_at := angel.global_position
	angel.phase = angel.phases
	angel.take_hit(100000, 0.0)
	await t.physics_frames(2)
	return fell_at


func test_the_angel_leaves_her_wings_for_ysolde_to_tear_off() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	await _kill_the_angel(game)
	var found: Array = game.room.find_children("*", "BossRemains", false, false)
	t.eq(found.size(), 1, "her body lies there")
	t.ok(not game.player.arsenal.has_wings(), "the wings are not Ysolde's yet")
	game.load_room("res://scenes/rooms/nef_03.tscn", &"start")
	await t.physics_frames(3)
	found = game.room.find_children("*", "BossRemains", false, false)
	t.eq(found.size(), 1, "left untaken, the body waits")
	var remains: BossRemains = found[0]
	await t.root.get_tree().create_timer(0.6).timeout
	game.player.global_position = remains.global_position + Vector2(-20, -4)
	await t.physics_frames(3)
	t.ok(remains._prompt.visible, "beside it, she is offered the wings")
	Input.action_press(&"move_up")
	await t.physics_frames(1)
	Input.action_release(&"move_up")
	t.ok(not game.player.is_physics_processing(), "she kneels to it")
	for i in 60:
		await t.root.get_tree().create_timer(0.1).timeout
		if game.player.arsenal.has_wings():
			break
	t.ok(not game.room.find_children("*", "CPUParticles2D", true, false).is_empty() or remains._pool > 0.0, "blood runs from the wound")
	t.ok(game.player.arsenal.has_wings(), "torn off, they are hers: the second jump")
	t.eq(game.player.motor.max_air_jumps, 1, "one jump more in the air")
	t.ok(game.player.is_physics_processing(), "and she stands again")
	t.eq(game.find_children("*", "ZoneCard", true, false).size(), 1, "a card names what she took")
	await t.root.get_tree().create_timer(BossRemains.FADE + 0.3).timeout
	t.ok(not is_instance_valid(remains), "what is left crumbles")
	game.load_room("res://scenes/rooms/nef_03.tscn", &"start")
	await t.physics_frames(3)
	t.eq(game.room.find_children("*", "BossRemains", false, false).size(), 0, "and does not come back")
	game.queue_free()
	SaveGame.erase()


func test_the_beffroi_is_sealed_while_a_boss_stands() -> void:
	var arsenal := Arsenal.new()
	t.eq(BossRemains.guardians_left(arsenal).size(), BossRemains.PARTS.size(), "every boss with a part keeps the seal")
	for id: StringName in BossRemains.PARTS:
		arsenal.found.append("boss:%s" % id)
	t.eq(BossRemains.guardians_left(arsenal), [] as Array[String], "all fallen, it opens")
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/nef_03.tscn", &"start")
	await t.physics_frames(2)
	var door: RoomExit = null
	for exit: RoomExit in game.room.find_children("*", "RoomExit", true, false):
		if exit.target_room == BossRemains.FINAL_ROOM:
			door = exit
	t.ok(door != null, "the Nef leads to the Beffroi")
	for gate in game.room.find_children("*", "Gate", false, false):
		gate.free()  # the Ange's own gates are another matter
	var left := []
	door.entered.connect(func(_room: String, _spawn: StringName) -> void: left.append(true))
	door._on_body_entered(game.player)
	t.eq(left.size(), 0, "with the bosses standing, she is turned back")
	game.player.arsenal.found.append_array(arsenal.found)
	door._on_body_entered(game.player)
	t.eq(left.size(), 1, "with all of them down, she goes up")
	game.queue_free()
	SaveGame.erase()


func test_the_beasts_horn_gives_the_charge_through_cracked_walls() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	await t.process_frame
	player.arsenal.collect("cire:x")
	t.eq(player.motor.air_dashes, 0, "without the horn, no charge in the air")
	player.arsenal.collect(Arsenal.ABILITY_ELAN)
	t.eq(player.motor.air_dashes, 1, "with it, one")
	player.free()
