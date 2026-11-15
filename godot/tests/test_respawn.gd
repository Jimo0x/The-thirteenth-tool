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


func test_death_while_carrying_the_lantern_replays_the_room() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/sandbox_03.tscn", &"start")
	await t.physics_frames(2)
	var player: Player = game.player
	var home: Vector2 = game.room.get_node("Lantern").global_position
	player.global_position = home
	await t.physics_frames(3)
	Input.action_press(&"move_up")
	await t.physics_frames(2)
	Input.action_release(&"move_up")
	t.eq(player.find_children("*", "PortableLantern", false, false).size(), 1, "carrying the lantern")
	player.hurt(10, player.global_position.x - 5.0)
	await player.death_finished
	await t.physics_frames(3)
	t.eq(player.find_children("*", "PortableLantern", false, false).size(), 0, "not carrying it after the respawn")
	t.ok(not player.is_lit(), "not burning at the start")
	t.eq(game.room.get_node("Lantern").global_position, home, "the lantern is back where it was")
	var lights: Array = game.room.get_node("ShadowWorld").lights()
	t.ok(lights.all(func(light: LightSource) -> bool: return is_instance_valid(light) and game.room.is_ancestor_of(light)), "no light left over from before")
	game.queue_free()


func test_death_brings_the_bearers_back() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/sandbox_05.tscn", &"start")
	await t.physics_frames(2)
	var bearer: LanternBearer = game.room.get_node("Bearer")
	for i in 3:
		bearer.take_hit(1, 0.0)
	await t.physics_frames(int(Tuning.STEAL.stun_time * 60.0) + 10)
	t.ok(not game.room.has_node("Bearer"), "the wisp faded and the bearer is gone")
	game.player.hurt(10, game.player.global_position.x - 5.0)
	await game.player.death_finished
	await t.physics_frames(2)
	t.ok(game.room.has_node("Bearer"), "dying brings it back")
	t.eq(game.room.get_node("Bearer").state, &"patrol", "on its feet")
	game.queue_free()
