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
	var played := [false]
	title.play_requested.connect(func() -> void: played[0] = true)
	await _tap(&"jump")
	t.ok(played[0], "Jouer starts the game")
	settings.music_volume = before
	settings.accent = accent_before
	title.queue_free()


func test_story_advances_and_marks_itself_seen() -> void:
	var settings = t.root.get_node(^"Settings")
	settings.story_seen = false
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
	t.ok(settings.story_seen, "and it is not told again")
	story.queue_free()


func test_room_sets_the_music() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	var sound = t.root.get_node(^"Sound")
	t.eq(sound.current_track(), &"explore", "the moat plays the exploration theme")
	game.load_room("res://scenes/rooms/crypte_03.tscn", &"start")
	t.eq(sound.current_track(), &"boss", "the beast's arena plays the boss theme")
	game.queue_free()
