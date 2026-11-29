extends RefCounted
## Each zone opens only once the one before is done: its way on is chained until she has taken the
## power of the zone's boss (the Marais' Cocher before the Crypte, and so on).

const LOCKS := {
	&"douves_03": &"cocher",
	&"crypte_03": &"hell_beast",
	&"ville_04": &"nightmare",
	&"chateau_tribunal": &"bailli",
}

var t


func test_a_zone_stays_chained_until_she_holds_the_power_before_it() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	for room_id: StringName in LOCKS:
		var boss: StringName = LOCKS[room_id]
		var path := "res://scenes/rooms/%s.tscn" % room_id
		# Down, so its gates are up: only the chains stand in her way.
		game.bosses_down.append(path)
		game.load_room(path, &"start")
		await t.physics_frames(2)
		var way_on: RoomExit = game.room.get_node("ExitForward")
		var crossings: Array[String] = []
		way_on.entered.connect(func(target: String, _spawn: StringName) -> void: crossings.append(target))
		game.player.arsenal.found.erase(BossRemains.PARTS[boss].ability)
		way_on._show_chains()
		t.ok(way_on._chained, "%s: chains drawn without %s" % [room_id, boss])
		way_on._on_body_entered(game.player)
		t.eq(crossings.size(), 0, "%s: she is turned back without the power of %s" % [room_id, boss])
		game.player.arsenal.collect(BossRemains.PARTS[boss].ability)
		way_on._show_chains()
		t.ok(not way_on._chained, "%s: no chains once she holds it" % room_id)
		way_on._on_body_entered(game.player)
		t.eq(crossings.size(), 1, "%s: the way opens with the power of %s" % [room_id, boss])
	game.queue_free()
	SaveGame.erase()
