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
	var champion_x: float = arena.champion.global_position.x
	t.eq(game.player.motor.facing, signf(champion_x - game.player.global_position.x), "she has turned to face him")
	await t.root.get_tree().create_timer(BossIntro.REVEAL_TIME + 0.1).timeout
	var view: float = game.player.get_viewport().get_visible_rect().size.x
	var her: float = game.player.get_global_transform_with_canvas().origin.x
	var him: float = arena.champion.get_global_transform_with_canvas().origin.x
	t.near((her + him) / 2.0, view / 2.0, view * 0.05, "the camera holds them both, either side of the middle")
	t.ok(her > 0.0 and her < view and him > 0.0 and him < view, "both on screen")
	var breath: Vector2 = arena._sprite.scale
	await t.root.get_tree().create_timer(0.3).timeout
	t.ok(arena._sprite.scale != breath, "he breathes while they talk")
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


## Every champion has a room of its own now, and after the words its signature: it lights up,
## does what only it does, and gets its will back.
func test_every_champion_waits_in_its_own_arena_and_opens_with_its_signature() -> void:
	var arenas := {"2": "marais_nid", "3": "catacombes_chapelle", "4": "ville_guet", "5": "chateau_bailli", "6": "nef_choeur", "7": "douves_chenil", "8": "crypte_caveau", "9": "ville_place", "0": "chateau_geole", "U": "nef_vitrail"}
	for glyph in arenas:
		SaveGame.erase()
		var game: Game = load("res://scenes/game.tscn").instantiate()
		t.root.add_child(game)
		await t.process_frame
		game.load_room("res://scenes/rooms/%s.tscn" % arenas[glyph], &"start")
		await t.physics_frames(3)
		var found := game.room.find_children("*", "ChampionArena", false, false)
		t.eq(found.size(), 1, "%s: an arena" % arenas[glyph])
		var arena: ChampionArena = found[0]
		t.eq(arena.glyph, glyph, "for %s" % Champion.ALL[glyph].name)
		game.player.global_position.x = arena.global_position.x - 130.0  # where the fight wakes
		arena.begin()
		var intro: BossIntro = null
		for i in 60:
			await t.root.get_tree().create_timer(0.1).timeout
			var shown := game.find_children("*", "BossIntro", true, false)
			if not shown.is_empty():
				intro = shown[0]
				break
		t.ok(intro != null and arena.champion.visible, "%s makes its entrance, then speaks" % Champion.ALL[glyph].name)
		t.eq(intro.lines.size(), 5, "five lines between them")
		await t.root.get_tree().create_timer(BossIntro.REVEAL_TIME + 0.1).timeout
		for i in intro.lines.size() * 2 + 2:
			intro._shown = 1000.0
			intro.advance()
		await t.process_frame
		var champion: Champion = arena.champion.find_children("*", "Champion", false, false)[0]
		t.ok(champion._moving, "its signature first")
		champion._blow_left = INF  # its blows wait: the signature is what this watches
		var gap: float = absf(game.player.global_position.x - arena.champion.global_position.x)
		await t.root.get_tree().create_timer(1.2).timeout
		if glyph == "9":
			t.eq(champion._hounds.size(), Champion.HOUNDS, "the tocsin brings in the watch's hounds")
		if glyph == "0":
			t.ok(absf(game.player.global_position.x - arena.champion.global_position.x) < gap, "the chain hauls her in")
		await t.root.get_tree().create_timer(3.3).timeout
		t.ok(not champion._moving and arena.champion.can_process() and arena.champion.is_physics_processing(), "then it fights as its kind does")
		var hp := game.player.health.hp
		if glyph == "0":  # she stands right in front of the Geôlier's fist
			game.player.global_position = arena.champion.global_position + Vector2(24, 0)
			game.player.health.iframes = 0.0
		champion.blow()
		t.ok(champion._moving, "%s's own blow" % Champion.ALL[glyph].name)
		await t.root.get_tree().create_timer(2.0).timeout
		if glyph == "0":
			t.ok(game.player.health.hp < hp, "the fist lands (%d -> %d)" % [hp, game.player.health.hp])
		t.ok(not champion._moving and arena.champion.is_physics_processing(), "and its will back after it")
		t.ok(arena.champion.visible and Rect2(game.room.bounds).has_point(arena.champion.global_position), "still in its arena (%s)" % arena.champion.global_position)
		game.queue_free()
		await t.process_frame
	SaveGame.erase()


## Struck where it is drawn: a blow at its chest, beside its middle, lands.
func test_every_champion_is_hit_where_its_body_is_drawn() -> void:
	for glyph in Champion.ALL:
		var champion := Champion.make(glyph)
		t.root.add_child(champion)
		if champion is Skeleton:
			champion.wake()
		await t.physics_frames(2)
		var body := champion.get_node(^"Shape") as CollisionShape2D
		var feet := body.global_position.y + (body.shape as RectangleShape2D).size.y * champion.scale.y / 2.0
		var chest := Vector2(champion.global_position.x + 12.0, feet - load("res://assets/champions/%s/%s.png" % [Champion.BODIES[glyph][0], champion.get_node(^"Sprite").animation]).get_height() * 0.5)
		t.ok(champion in Combat.overlapping(champion, Rect2(chest - Vector2(4, 4), Vector2(8, 8)), Combat.ENEMY), "%s is hit at its chest" % Champion.ALL[glyph].name)
		champion.queue_free()
		await t.process_frame

