extends RefCounted
## The belfry and the end of the night.

var t


func test_the_endings_follow_what_ysolde_has_become() -> void:
	var arsenal := Arsenal.new()
	var ids := func() -> Array: return Ending.choices(arsenal).map(func(choice: Dictionary) -> StringName: return choice.id)
	var open := func(id: StringName) -> bool: return Ending.choices(arsenal).filter(func(choice: Dictionary) -> bool: return choice.id == id)[0].open
	t.eq(ids.call(), [&"briser", &"treizieme"], "breaking the bell, and the thirteenth stroke")
	t.ok(open.call(&"briser"), "the bell can always be broken")
	t.ok(not open.call(&"treizieme"), "the thirteenth stroke wants twelve delivered")
	arsenal.delivered = Ending.TRUE_DELIVERED
	t.ok(open.call(&"treizieme"), "twelve delivered and a low Fêlure ring it")
	arsenal.felure = Arsenal.FELURE_MAX / 2
	t.ok(not open.call(&"treizieme"), "not with half the bell in her blood")
	arsenal.felure = Arsenal.FELURE_MAX
	t.ok(&"rester" in ids.call(), "a full Fêlure shows the hidden ending")


## The sealed door of the nef opens on the belfry once the Angel is down; the Veuve, at the top,
## waits for her keeper to fall before she offers the endings.
func test_the_veuve_ends_the_night_once_the_prieur_is_down() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/beffroi_02.tscn", &"start")
	await t.physics_frames(2)
	var veuve := game.room.find_children("*", "Veuve", true, false)[0] as Veuve
	var prieur := game.room.find_children("*", "Prieur", true, false)[0] as Prieur
	game.player.global_position = veuve.global_position + Vector2(0, 60)
	await t.process_frame
	t.ok(not veuve._prompt.visible, "silent while her keeper stands")
	prieur.phase = prieur.phases
	prieur.take_hit(prieur.max_hp * 10, 0.0)
	await t.physics_frames(2)
	game.player.global_position = veuve.global_position + Vector2(0, 60)
	await t.process_frame
	t.ok(veuve._prompt.visible, "then she can be rung")
	var ending := Ending.offer(game, game.player.arsenal)
	await t.process_frame
	t.ok(t.paused, "the choice holds the night still")
	ending.play(&"briser")
	t.ok("ending:briser" in SaveGame.read().arsenal.get("found", []), "the end of the night is kept in the save")
	SaveGame.erase()
	ending.queue_free()
	t.paused = false
	game.queue_free()


func test_an_ending_is_told_shot_by_shot_then_its_title() -> void:
	var holder := Control.new()
	holder.size = Vector2(480, 270)
	t.root.add_child(holder)
	var told := Cinematic.play(holder, Ending.ALL[&"treizieme"].shots, "Le treizième coup")
	var done := [false]
	told.finished.connect(func() -> void: done[0] = true)
	for shot in Ending.ALL[&"treizieme"].shots:
		t.ok(Room.BIOMES.has(shot.backdrop), "a known backdrop: %s" % shot.backdrop)
	for i in Ending.ALL[&"treizieme"].shots.size() + 1:
		told._time = Cinematic.SHOT_TIME
		await t.process_frame
	t.ok(done[0], "after the last shot and the title card, it ends")
	holder.queue_free()


func test_after_each_ending_the_four_lucid_townsfolk_are_seen_once_more() -> void:
	var holder := Control.new()
	holder.size = Vector2(480, 270)
	t.root.add_child(holder)
	for id: StringName in Ending.ALL:
		var shots := Ending.afterword(id, 7)
		t.eq(shots.size(), 4, "%s: four townsfolk" % id)
		for shot: Dictionary in shots:
			t.ok(Room.BIOMES.has(shot.backdrop), "%s: a known backdrop" % id)
			t.ok(Townsfolk.PEOPLE.has(StringName(String(shot.figure).trim_prefix("folk:"))), "%s: someone the town knows" % id)
		t.ok(shots[-1].text.contains("7"), "%s: Corentin counts the delivered" % id)
		var told := Cinematic.play(holder, shots, "")
		await t.process_frame
		told.queue_free()
	holder.queue_free()
