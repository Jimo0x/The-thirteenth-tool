extends RefCounted

var t


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await t.process_frame
	await t.process_frame
	Input.action_release(action)
	await t.process_frame


func test_title_settings_change_and_play_is_requested() -> void:
	var settings = t.root.get_node(^"Settings")
	var before: int = settings.music_volume
	var accent_before: int = settings.accent
	var title: Title = load("res://scenes/title.tscn").instantiate()
	t.root.add_child(title)
	await t.process_frame
	t.eq(title.page, &"main", "opens on the main menu")
	await _tap(&"move_down")
	await _tap(&"jump")
	t.eq(title.page, &"settings", "Paramètres opens the settings")
	await _tap(&"move_left")
	t.eq(settings.music_volume, maxi(before - 1, 0), "left lowers the music")
	await _tap(&"move_down")
	await _tap(&"move_down")
	await _tap(&"move_right")
	t.eq(settings.accent, (accent_before + 1) % settings.ACCENTS.size(), "right picks the next menu colour")
	await _tap(&"dash")
	t.eq(title.page, &"main", "back returns to the main menu")
	t.eq(title.cursor, 1, "on the row it came from")
	await _tap(&"move_up")
	var played := [false]
	title.play_requested.connect(func() -> void: played[0] = true)
	await _tap(&"jump")
	t.ok(played[0], "Jouer starts the game")
	settings.music_volume = before
	settings.accent = accent_before
	title.queue_free()


func test_new_game_asks_before_erasing_the_save() -> void:
	SaveGame.write("res://scenes/rooms/crypte_01.tscn", Arsenal.new(), [])
	var title: Title = load("res://scenes/title.tscn").instantiate()
	t.root.add_child(title)
	await t.process_frame
	t.eq(title._rows()[0], "Continuer", "a save turns Jouer into Continuer")
	await _tap(&"move_down")
	await _tap(&"jump")
	t.ok(SaveGame.exists(), "the first press on Nouvelle partie only asks")
	await _tap(&"jump")
	t.ok(not SaveGame.exists(), "the second erases the save")
	title.queue_free()


func test_a_key_can_be_rebound_from_the_controls_page() -> void:
	var settings = t.root.get_node(^"Settings")
	var title: Title = load("res://scenes/title.tscn").instantiate()
	t.root.add_child(title)
	await t.process_frame
	title.page = &"settings"
	title.cursor = Title.SETTINGS.find("Commandes")
	await _tap(&"jump")
	t.eq(title.page, &"controls", "Commandes opens the controls page")
	title.cursor = 7  # Parade
	await _tap(&"jump")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_P
	key.pressed = true
	Input.parse_input_event(key)
	await t.process_frame
	t.ok(InputMap.action_has_event(&"parry", key), "the next key becomes the parry key")
	settings.reset_bindings()
	t.ok(not InputMap.action_has_event(&"parry", key), "Réinitialiser restores the defaults")
	title.queue_free()


func test_story_advances_and_can_be_skipped() -> void:
	var story: Story = load("res://scenes/story.tscn").instantiate()
	t.root.add_child(story)
	await t.process_frame
	var done := [false]
	story.finished.connect(func() -> void: done[0] = true)
	story.advance()
	t.eq(story.slide, 0, "the first press finishes writing the line")
	story.advance()
	await t.create_timer(Story.FADE).timeout  # the tableau changes once the veil is down
	t.eq(story.slide, 1, "the second moves to the next tableau")
	story.skip()
	t.ok(done[0], "skipping ends the story")
	story.queue_free()


func test_room_sets_the_music() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var sound = t.root.get_node(^"Sound")
	t.eq(sound.current_track(), &"chasm", "the chasm has its lullaby")
	game.load_room("res://scenes/rooms/crypte_02.tscn", &"start")
	t.eq(sound.current_track(), &"crypt", "the crypt has its own")
	game.bosses_met.append("res://scenes/rooms/crypte_03.tscn")  # the short intro, no words
	game.load_room("res://scenes/rooms/crypte_03.tscn", &"start")
	t.eq(sound.current_track(), &"", "the music falls silent as the beast is named")
	await (t.root.get_tree().get_first_node_in_group(&"boss_intro") as BossIntro).finished
	t.eq(sound.current_track(), &"hell_beast", "the beast fights to its own theme")
	var beast: Boss = game.room.find_children("*", "Boss", false, false)[0]
	beast.phase = beast.phases
	beast.take_hit(100000, 0.0)
	t.eq(sound.current_track(), &"crypt", "and the crypt's comes back once it is down")
	game.queue_free()


func test_the_language_switches_from_the_settings_and_back() -> void:
	var settings = t.root.get_node(^"Settings")
	var title: Title = load("res://scenes/title.tscn").instantiate()
	t.root.add_child(title)
	await t.process_frame
	title.page = &"settings"
	title.cursor = Title.SETTINGS.find("Langue")
	await _tap(&"move_right")
	t.eq(settings.language, 1, "right picks English")
	t.eq(Lang.t("Retour"), "Back", "the menu now reads in English")
	await _tap(&"move_left")
	t.eq(settings.language, 0, "left goes back to French")
	t.eq(Lang.t("Retour"), "Retour", "and the menu reads in French again")
	title.queue_free()


func test_the_game_can_be_slowed_from_the_settings() -> void:
	var settings = t.root.get_node(^"Settings")
	var title: Title = load("res://scenes/title.tscn").instantiate()
	t.root.add_child(title)
	await t.process_frame
	title.page = &"settings"
	title.cursor = Title.SETTINGS.find("Vitesse du jeu")
	await _tap(&"move_left")
	t.eq(Engine.time_scale, 0.9, "left slows the whole game")
	await _tap(&"move_right")
	t.eq(Engine.time_scale, 1.0, "right brings it back to full speed")
	title.queue_free()
