extends RefCounted

var t


func _game() -> Game:
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	return game


func test_resting_saves_and_a_new_session_wakes_at_the_shrine() -> void:
	SaveGame.erase()
	var game := await _game()
	game.load_room("res://scenes/rooms/crypte_01.tscn", &"start")
	await t.process_frame
	var arsenal := game.player.arsenal
	arsenal.bronze = 40
	arsenal.give_weapon(&"bow")
	arsenal.equip(&"bow", 1)
	arsenal.give_gigan(&"pelerin")
	arsenal.toggle_gigan(&"pelerin")
	game.player.health.hp = 5
	var shrine: Shrine = game.room.find_children("*", "Shrine", true, false)[0]
	shrine.rest(game.player)
	var shrine_x := shrine.position.x
	t.eq(game.player.health.hp, game.player.health.max_hp, "resting heals")
	t.ok(SaveGame.exists(), "and saves")
	game.queue_free()
	await t.process_frame

	var next := await _game()
	t.eq(next.room.scene_file_path, "res://scenes/rooms/crypte_01.tscn", "the next session opens in the shrine's room")
	t.near(next.player.global_position.x, shrine_x, 1.0, "standing at the shrine")
	t.eq(next.player.arsenal.bronze, 40, "with the Bronze")
	t.eq(next.player.arsenal.slots[1], &"bow", "the weapons as they were equipped")
	t.ok(next.player.arsenal.wears(&"pelerin"), "and the Gigans worn")
	t.ok(next.room.find_children("*", "Shrine", true, false)[0].lit, "the shrine burns")
	next.queue_free()
	SaveGame.erase()


func test_dying_wakes_at_the_last_shrine() -> void:
	SaveGame.erase()
	var game := await _game()
	game.load_room("res://scenes/rooms/crypte_01.tscn", &"start")
	await t.process_frame
	game.room.find_children("*", "Shrine", true, false)[0].rest(game.player)
	game.load_room("res://scenes/rooms/crypte_02.tscn", &"start")
	await t.process_frame
	game.player.death_finished.emit()
	await t.process_frame
	t.eq(game.room.scene_file_path, "res://scenes/rooms/crypte_01.tscn", "death sends Ysolde back to the lit shrine")
	t.eq(game.player.health.hp, game.player.health.max_hp, "healed")
	game.queue_free()
	SaveGame.erase()


func test_a_damaged_save_keeps_only_what_still_exists() -> void:
	var arsenal := Arsenal.new()
	arsenal.load_dict({levels = {&"sword": 9, &"halberd": 2}, slots = [&"halberd", &"sword"], gigans_owned = [&"battant", &"gone"], gigans_worn = [&"battant", &"gone"], bronze = -5})
	t.eq(arsenal.level(&"sword"), Weapons.MAX_LEVEL, "levels are clamped")
	t.ok(not arsenal.levels.has(&"halberd"), "unknown weapons are dropped")
	t.eq(arsenal.slots[0], &"sword", "slots holding unknown weapons fall back to the defaults")
	t.eq(arsenal.gigans_worn, [&"battant"] as Array[StringName], "unknown Gigans are dropped")
	t.eq(arsenal.bronze, 0, "Bronze is never negative")


func test_the_gourd_heals_and_tears_make_it_bigger() -> void:
	var game := await _game()
	game.player.dropped_in = false  # no hard landing: this test is about the gourd
	game.load_room("res://scenes/rooms/crypte_01.tscn", &"start")
	await t.physics_frames(30)
	var player := game.player
	var arsenal := player.arsenal
	t.eq(arsenal.flask_sips, Arsenal.FLASK_BASE, "the gourd starts with two sips")
	player.health.hp = 10
	Input.action_press(&"heal")
	await t.physics_frames(2)
	Input.action_release(&"heal")
	t.ok(player.is_drinking(), "heal drinks")
	await t.physics_frames(int(Player.DRINK_TIME * 60.0) + 4)
	t.ok(player.health.hp > 10, "a sip heals")
	t.eq(arsenal.flask_sips, Arsenal.FLASK_BASE - 1, "and empties the gourd a little")
	arsenal.collect("tear:crypte_01:1:1")
	arsenal.collect("tear:crypte_01:1:1")
	t.eq(arsenal.flask_capacity(), Arsenal.FLASK_BASE + 1, "a Larme de cierge holds one sip more, once")
	game.room.find_children("*", "Shrine", true, false)[0].rest(player)
	t.eq(arsenal.flask_sips, arsenal.flask_capacity(), "a Cierge votif fills it")
	game.queue_free()
	SaveGame.erase()
