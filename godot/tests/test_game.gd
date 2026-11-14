extends RefCounted

var t


func test_game_loads_rooms_and_places_player() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	t.eq(game.room.room_id, &"sandbox_01", "starts on sandbox_01")
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	t.eq(game.room.room_id, &"test_room", "room switched")
	t.eq(game.player.global_position, game.room.spawn_position(&"start"), "player at spawn")
	game.queue_free()


func test_death_respawns_at_start_with_full_health() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.player.hurt(10, game.player.global_position.x - 5.0)
	t.eq(game.player.health.hp, 5, "full health after respawn")
	t.eq(game.player.global_position, game.room.spawn_position(&"start"), "back at start")
	game.queue_free()
