extends RefCounted

var t


## A floor with its top at y = 40, walled at both ends, an enemy on it and, optionally, the player.
func _world(scene: String, at: Vector2, player_x := INF) -> Array:
	var world := Node2D.new()
	for rect in [Rect2(-400, 40, 800, 20), Rect2(-420, -200, 20, 260), Rect2(400, -200, 20, 260)]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = rect.size
		body.position = rect.get_center()
		body.add_child(shape)
		world.add_child(body)
	var enemy: Enemy = load(scene).instantiate()
	enemy.position = at
	world.add_child(enemy)
	if player_x != INF:
		var player: Player = load("res://scenes/player/player.tscn").instantiate()
		player.position = Vector2(player_x, 24)
		world.add_child(player)
	t.root.add_child(world)
	return [world, enemy]


func test_wolf_crouches_then_leaps_at_a_close_player() -> void:
	var made := _world("res://scenes/enemies/wolf.tscn", Vector2(0, 30), 100.0)
	var wolf: Wolf = made[1]
	for i in 60:  # it lands, then runs her down: it only crouches on the ground, close to her
		await t.physics_frames(1)
		if wolf.state == &"crouch":
			break
	t.eq(wolf.state, &"crouch", "drops low first")
	await t.physics_frames(int(Wolf.CROUCH * 60.0) + 3)
	t.eq(wolf.state, &"leap", "then leaps")
	t.ok(wolf.velocity.y < 0.0, "upwards")
	t.eq(wolf.direction, 1.0, "at the player")
	made[0].queue_free()


func test_wolf_runs_her_down_from_afar() -> void:
	var made := _world("res://scenes/enemies/wolf.tscn", Vector2(0, 30), 140.0)
	var wolf: Wolf = made[1]
	await t.physics_frames(12)
	t.eq(wolf.state, &"chase", "it has seen her: it runs")
	t.ok(wolf.velocity.x > Wolf.TROT, "faster than its trot")
	made[0].queue_free()


func test_mare_gallops_into_the_wall_and_staggers() -> void:
	var made := _world("res://scenes/enemies/nightmare.tscn", Vector2(0, 0), -150.0)
	var mare: Nightmare = made[1]
	await t.physics_frames(int((Nightmare.REST + Nightmare.REAR) * 60.0) + 4)
	t.eq(mare.state, &"gallop", "rears, then gallops")
	t.eq(mare.direction, -1.0, "at the player")
	for i in 120:
		await t.physics_frames(1)
		if mare.state != &"gallop":
			break
	t.eq(mare.state, &"crash", "until she hits the wall")
	made[0].queue_free()


func test_the_spectral_mare_leaves_fire_in_her_wake() -> void:
	var made := _world("res://scenes/enemies/nightmare.tscn", Vector2(300, 0))
	var mare: Nightmare = made[1]
	mare.phase = 2
	await t.physics_frames(int((Nightmare.REST + Nightmare.REAR) * 60.0) + 40)
	t.ok(made[0].find_children("*", "FirePillar", false, false).size() > 0, "fire rises behind her")
	made[0].queue_free()


func test_boss_gate_opens_and_the_boss_stays_down() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/ville_04.tscn", &"start")
	await t.physics_frames(2)
	var gates: Array = game.room.find_children("*", "Gate", false, false)
	t.eq(gates.size(), 6, "the way in and the alcove are barred")
	t.ok(not gates[0].is_open(), "while the mare lives")
	var mare: Nightmare = game.room.find_children("*", "Nightmare", false, false)[0]
	mare.phase = mare.phases
	mare.take_hit(100000, 0.0)
	await t.physics_frames(2)
	t.ok(gates[0].is_open(), "her death raises the gate")
	t.ok("res://scenes/rooms/ville_04.tscn" in game.bosses_down, "and it is remembered")
	game.load_room("res://scenes/rooms/ville_04.tscn", &"start")
	await t.physics_frames(2)
	t.eq(game.room.find_children("*", "Nightmare", false, false).size(), 0, "she does not come back")
	t.ok(game.room.find_children("*", "Gate", false, false).all(func(gate: Gate) -> bool: return gate.is_open()), "and the gates stay open")
	t.eq(SaveGame.read().bosses_down, ["res://scenes/rooms/ville_04.tscn"], "even in the save")
	game.queue_free()
	SaveGame.erase()


func test_town_rooms_draw_the_night_town() -> void:
	var room: Room = load("res://scenes/rooms/ville_01.tscn").instantiate()
	t.root.add_child(room)
	t.eq(room.find_children("Backdrop*", "Parallax2D", false, false).size(), Room.BIOMES[&"town"].layers.size(), "one parallax layer per town picture")
	room.free()


func test_meeting_a_boss_talks_once_then_names_it() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/ville_04.tscn", &"start")
	await t.process_frame
	var intro: BossIntro = game.find_children("*", "BossIntro", false, false)[0]
	var mare: Nightmare = game.room.find_children("*", "Nightmare", false, false)[0]
	t.ok(intro.lines.size() > 0, "the first meeting has words")
	t.ok(not mare.is_physics_processing(), "the mare waits while they speak")
	t.ok(not game.player.is_physics_processing(), "and so does Ysolde")
	await t.create_timer(BossIntro.REVEAL_TIME + 0.1).timeout
	for i in intro.lines.size() * 2:
		intro.advance()
	t.ok(mare.is_physics_processing(), "after the last line the fight begins")
	t.ok(game.player.is_physics_processing(), "Ysolde moves again")
	game.load_room("res://scenes/rooms/ville_04.tscn", &"start")
	await t.process_frame
	var again: Array = game.find_children("*", "BossIntro", false, false).filter(func(node: BossIntro) -> bool: return node.lines.is_empty())
	t.eq(again.size(), 1, "the second meeting only shows the name")
	game.queue_free()
	SaveGame.erase()
