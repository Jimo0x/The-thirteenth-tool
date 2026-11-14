extends RefCounted

var t


func test_death_in_light_respawns_clean() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	await t.physics_frames(1)
	game.room.get_node("Lamp").radius = 300.0
	var player: Player = game.player
	player.global_position = Vector2(380, 248)
	player.stolen = StolenShadow.of(&"flash")
	var died := [false]
	player.died.connect(func() -> void: died[0] = true)
	for i in 700:
		await t.physics_frames(1)
		if died[0]:
			break
	t.ok(died[0], "the light kills the player")
	await player.death_finished
	# Within a physics step of the spawn marker: the player settles on the floor.
	t.near(player.global_position.distance_to(game.room.spawn_position(&"start")), 0.0, 2.0, "back at start")
	t.eq(player.health.hp, 5, "full health")
	t.eq(player.darkness.value, 0.0, "darkness reset")
	t.eq(player.stolen, null, "stolen shadow cleared")
	game.queue_free()
