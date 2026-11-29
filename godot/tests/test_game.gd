extends RefCounted

var t


func test_game_loads_rooms_and_places_player() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	t.eq(game.room.room_id, &"gouffre", "a new game starts in the chasm")
	t.ok(game.player.dropped_in, "thrown from the top")
	t.near(game.player.global_position.y, game.room.spawn_position(&"sky").y, 8.0, "high above its floor")
	game.load_room("res://scenes/rooms/douves_02.tscn", &"start")
	t.eq(game.room.room_id, &"douves_02", "room switched")
	t.eq(game.player.global_position, game.room.spawn_position(&"start"), "player at spawn")
	game.queue_free()


func test_death_respawns_at_start_with_full_health() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.player.hurt(1000, game.player.global_position.x - 5.0)
	await game.player.death_finished
	t.eq(game.player.health.hp, game.player.health.max_hp, "full health after respawn")
	t.eq(game.player.global_position, game.room.spawn_position(&"start"), "back at start")
	game.queue_free()


func test_player_lies_dead_until_the_death_animation_ends() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var player: Player = game.player
	player.global_position = game.room.spawn_position(&"start")  # on the floor: input would move a live player
	await t.physics_frames(20)
	await t.physics_frames(1)
	var fell_at := player.global_position
	player.hurt(1000, fell_at.x - 5.0)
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
	game.load_room("res://scenes/rooms/douves_01.tscn", &"start")
	await t.physics_frames(3)  # past the arrival grace Game gives every exit
	var exit_position: Vector2 = game.room.get_node("ExitForward").global_position
	game.player.global_position = exit_position
	game.room.get_node("ExitForward").ignore_until_left()
	await t.physics_frames(6)
	t.eq(game.room.room_id, &"douves_01", "arrival on the exit stays in the room")
	game.player.global_position = game.room.spawn_position(&"from_next")
	await t.physics_frames(3)
	game.player.global_position = exit_position
	await t.physics_frames(3)
	await t.root.get_tree().create_timer(Game.FADE_OUT + Game.FADE_HOLD + Game.FADE_IN + 0.05).timeout  # the fade to black
	t.eq(game.room.room_id, &"douves_02", "re-entering the exit fires it")
	game.queue_free()


func test_room_change_snaps_the_camera() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/douves_03.tscn", &"start")
	await t.physics_frames(1)
	var camera: Camera2D = game.player.get_node("Camera2D")
	t.near(camera.get_screen_center_position().x, 240.0, 1.0, "camera already clamped to the left edge")
	game.queue_free()


func test_rooms_are_linked_both_ways() -> void:
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		t.root.add_child(room)
		for exit: RoomExit in room.find_children("*", "RoomExit"):
			var target: Room = load(exit.target_room).instantiate()
			t.root.add_child(target)
			t.ok(target.spawn_position(exit.target_spawn) != Vector2.ZERO, "%s -> %s:%s exists" % [room.room_id, target.room_id, exit.target_spawn])
			target.free()
		room.free()


func test_pause_freezes_the_game_and_says_so() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	await _tap_pause()
	var label: Label = game.get_node("Pause/Label")
	t.ok(t.paused, "the tree is paused")
	t.ok(label.visible and label.text == "Pause", "a Pause label shows")
	var frozen_at: Vector2 = game.player.global_position
	Input.action_press(&"move_right")
	await t.physics_frames(10)
	Input.action_release(&"move_right")
	t.eq(game.player.global_position, frozen_at, "the player does not move while paused")
	await _tap_pause()
	t.ok(not t.paused, "pressed again, it resumes")
	t.ok(not label.visible, "and the label goes away")
	t.paused = false
	game.queue_free()


## Pause is read in _process: hold it across rendered frames, not physics ones, so a slow frame
## running several physics steps cannot swallow the press.
func _tap_pause() -> void:
	Input.action_press(&"pause")
	await t.process_frame
	await t.process_frame
	Input.action_release(&"pause")
	await t.process_frame
	await t.process_frame


func test_the_fall_into_the_chasm_ends_in_a_hard_landing() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	var landed := false
	for i in 400:
		await t.physics_frames(1)
		if not game.player.dropped_in:
			landed = true
			break
	t.ok(landed, "Ysolde reaches the bottom")
	t.ok(game.player.is_on_floor(), "on the floor")
	Input.action_press(&"move_right")
	await t.physics_frames(20)
	t.near(game.player.velocity.x, 0.0, 0.1, "and stays down a moment, whatever the player presses")
	await t.physics_frames(int(Player.HARD_LANDING * 60.0))
	t.ok(game.player.velocity.x > 0.0, "then gets up and walks")
	Input.action_release(&"move_right")
	game.queue_free()


func test_slain_enemies_stay_dead_until_ysolde_rests() -> void:
	SaveGame.erase()
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/douves_02.tscn", &"start")
	var hounds: Array = game.room.find_children("*", "Hound", false, false)
	var count := hounds.size()
	hounds[0].take_hit(100000, 0.0)
	await t.physics_frames(int(Enemy.AT_BAY_GRACE * 60.0) + 2)
	hounds[0].take_hit(1, 0.0)
	await t.physics_frames(2)
	game.load_room("res://scenes/rooms/douves_01.tscn", &"from_next")
	game.load_room("res://scenes/rooms/douves_02.tscn", &"start")
	t.eq(game.room.find_children("*", "Hound", false, false).size(), count - 1, "the dead hound is still dead on return")
	game._on_rested()
	game.load_room("res://scenes/rooms/douves_02.tscn", &"start")
	t.eq(game.room.find_children("*", "Hound", false, false).size(), count, "resting brings it back")
	game.queue_free()
	SaveGame.erase()


## The Livre pauses the game too: its keys must not drive the hidden pause menu, whose last row
## goes back to the title.
func test_the_book_keys_do_not_reach_the_pause_menu() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var pause = game.get_node(^"Pause")
	for action: StringName in [&"book", &"page_next", &"move_up", &"move_up", &"jump", &"map", &"move_down", &"jump", &"jump"]:
		Input.action_press(action)
		await t.process_frame
		await t.process_frame
		Input.action_release(action)
		await t.process_frame
	t.eq(pause._cursor, 0, "the pause menu cursor never moved")
	t.ok(game.is_inside_tree(), "still in the game")
	t.paused = false
	game.queue_free()


func test_going_back_to_the_title_asks_first() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var pause = game.get_node(^"Pause")
	await _tap_pause()
	for action: StringName in [&"move_up", &"jump"]:
		Input.action_press(action)
		await t.process_frame
		await t.process_frame
		Input.action_release(action)
		await t.process_frame
	t.ok(pause._quit_asked and game.is_inside_tree(), "the first press on the last row only asks")
	await _tap_pause()
	t.ok(not pause._quit_asked, "closing the menu forgets the question")
	t.paused = false
	game.queue_free()


## Each zone is an hour of Aubin's night, struck once as Ysolde first enters it.
func test_entering_a_zone_strikes_its_hour_once() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var cards := func() -> Array: return game.get_children().filter(func(node: Node) -> bool: return node is ZoneCard)
	t.eq(cards.call().size(), 1, "the chasm strikes six")
	t.eq(cards.call()[0].zone.hour, WorldMap.ZONES["gouffre"].hour, "its own hour")
	game.load_room("res://scenes/rooms/douves_01.tscn", &"start")
	game.load_room("res://scenes/rooms/douves_02.tscn", &"start")
	await t.process_frame
	t.eq(cards.call().size(), 1, "the moat strikes seven over the chasm's card, once for all its rooms")
	t.eq(cards.call()[0].zone.hour, WorldMap.ZONES["douves"].hour, "seven")
	game.load_room("res://scenes/rooms/crypte_01.tscn", &"start")
	game.load_room("res://scenes/rooms/catacombes.tscn", &"start")
	await t.process_frame
	t.eq(cards.call().size(), 1, "the crypts and catacombs share their hour")
	game.load_room("res://scenes/rooms/catacombes.tscn", &"start")
	await t.process_frame
	t.eq(cards.call()[0].zone.hour, WorldMap.ZONES["crypte"].hour, "struck once, on the way in")
	game.queue_free()


## Paused, nothing Ysolde carries changes: that is the Livre's work. Jump on the first row resumes.
func test_the_pause_menu_only_resumes_or_leaves() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.player.arsenal.give_weapon(&"bow")
	var slots: Array = game.player.arsenal.slots.duplicate()
	await _tap_pause()
	t.ok(t.paused, "paused")
	for action: StringName in [&"move_right", &"move_left"]:
		Input.action_press(action)
		await t.process_frame
		Input.action_release(action)
		await t.process_frame
	t.eq(game.player.arsenal.slots, slots, "the hands stay as they were")
	Input.action_press(&"jump")
	await t.process_frame
	Input.action_release(&"jump")
	await t.process_frame
	t.ok(not t.paused, "Reprendre resumes")
	t.paused = false
	game.queue_free()
