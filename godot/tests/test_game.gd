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
	await game.player.death_finished
	t.eq(game.player.health.hp, 5, "full health after respawn")
	t.eq(game.player.global_position, game.room.spawn_position(&"start"), "back at start")
	game.queue_free()


func test_player_lies_dead_until_the_death_animation_ends() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var player: Player = game.player
	player.global_position = Vector2(300, 184)  # on the floor, left of the pit: input would move a live player
	await t.physics_frames(1)
	var fell_at := player.global_position
	player.hurt(10, fell_at.x - 5.0)
	Input.action_press(&"move_right")
	await t.physics_frames(20)
	Input.action_release(&"move_right")
	var sprite: AnimatedSprite2D = player.get_node("Sprite")
	t.eq(sprite.animation, &"death", "death animation shows")
	t.ok(sprite.is_playing(), "and is still playing")
	t.eq(player.global_position, fell_at, "the body stays where it fell despite input")
	player.hurt(1, fell_at.x)
	t.eq(player.health.hp, 0, "no damage while dead")
	await player.death_finished
	t.eq(player.global_position, game.room.spawn_position(&"start"), "respawned once the animation ended")
	game.queue_free()


func test_arriving_on_an_exit_does_not_fire_it_until_left() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"at_exit")
	await t.physics_frames(6)
	t.eq(game.room.room_id, &"test_room", "arrival on the exit stays in the room")
	var exit_position: Vector2 = game.room.get_node("ExitToSandbox").global_position
	game.player.global_position = Vector2(300, 240)
	await t.physics_frames(3)
	game.player.global_position = exit_position
	await t.physics_frames(3)
	t.eq(game.room.room_id, &"sandbox_01", "re-entering the exit fires it")
	game.queue_free()


func test_room_change_snaps_the_camera() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"at_exit")
	await t.physics_frames(1)
	var camera: Camera2D = game.player.get_node("Camera2D")
	t.near(camera.get_screen_center_position().x, 640.0 - 240.0, 1.0, "camera already at the right edge")
	game.queue_free()


func test_pause_freezes_the_game_and_says_so() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	Input.action_press(&"pause")
	await t.physics_frames(2)
	Input.action_release(&"pause")
	await t.physics_frames(2)
	var label: Label = game.get_node("Pause/Label")
	t.ok(t.paused, "the tree is paused")
	t.ok(label.visible and label.text == "Pause", "a Pause label shows")
	var frozen_at: Vector2 = game.player.global_position
	Input.action_press(&"move_right")
	await t.physics_frames(10)
	Input.action_release(&"move_right")
	t.eq(game.player.global_position, frozen_at, "the player does not move while paused")
	Input.action_press(&"pause")
	await t.physics_frames(2)
	Input.action_release(&"pause")
	await t.physics_frames(2)
	t.ok(not t.paused, "pressed again, it resumes")
	t.ok(not label.visible, "and the label goes away")
	t.paused = false
	game.queue_free()
