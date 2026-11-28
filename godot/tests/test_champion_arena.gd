extends RefCounted
## A champion's own room: walked into quietly, shut like a dungeon near its way out, then the
## champion's entrance, its words, the fight, and the gates rising once it falls.

var t


func test_the_fossoyeur_shuts_his_pit_bursts_out_speaks_then_fights() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/douves_fosse.tscn", &"start")
	await t.physics_frames(3)
	var gates: Array = game.room.find_children("*", "Gate", false, false)
	var arena: ChampionArena = game.room.find_children("*", "ChampionArena", false, false)[0]
	t.eq(gates.size(), 6, "three gate cells at each opening")
	t.ok(gates.all(func(gate: Gate) -> bool: return gate.is_open()), "open while she walks in")
	t.ok(not arena.champion.visible, "and nobody in sight")
	game.player.global_position.x = 360.0
	await t.physics_frames(5)
	t.ok(not arena._started, "the middle of the room is quiet")
	game.player.global_position.x = 640.0
	await t.physics_frames(3)
	t.ok(arena._started, "near the way out, it begins")
	t.ok(gates.all(func(gate: Gate) -> bool: return not gate.is_open()), "both ways shut, like a dungeon")
	t.ok(not game.player.is_physics_processing(), "Ysolde stands and watches")
	var intro: BossIntro = null
	for i in 60:  # the entrance runs on tweens, in time: wait for it in time
		await t.root.get_tree().create_timer(0.1).timeout
		var found := game.find_children("*", "BossIntro", true, false)
		if not found.is_empty():
			intro = found[0]
			break
	t.ok(intro != null and arena.champion.visible and arena._cracks == 1.0, "out of the earth, the floor smashed, then words")
	t.eq(intro.lines.size(), Champion.ALL["1"].lines.size(), "the Fossoyeur and Ysolde speak")
	await t.root.get_tree().create_timer(BossIntro.REVEAL_TIME + 0.1).timeout
	for i in intro.lines.size() * 2 + 2:
		intro._shown = 1000.0
		intro.advance()
	await t.process_frame
	t.ok(game.player.is_physics_processing() and arena.champion.can_process(), "then the fight")
	t.eq(arena.champion.state, &"walk", "he walks at her, out of the earth already")
	arena.champion.take_hit(100000, 0.0)
	await t.physics_frames(3)
	t.ok(gates.all(func(gate: Gate) -> bool: return gate.is_open()), "felled, the gates rise")
	game.load_room("res://scenes/rooms/douves_fosse.tscn", &"start")
	await t.physics_frames(2)
	t.ok(game.room.find_children("*", "Gate", false, false).is_empty() and game.room.find_children("*", "ChampionArena", false, false).is_empty(), "and the pit stays open and empty")
	game.queue_free()
	SaveGame.erase()
