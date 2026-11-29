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
	mare.random_patterns = false  # her gallop first, not a draw
	await t.physics_frames(int((Nightmare.REST + Nightmare.REAR) * 60.0) + 4)
	t.eq(mare.state, &"gallop", "rears, then gallops")
	t.eq(mare.direction, -1.0, "at the player")
	for i in 120:
		await t.physics_frames(1)
		if mare.state != &"gallop":
			break
	t.eq(mare.state, &"crash", "until she hits the wall")
	made[0].queue_free()


func test_the_spectral_mare_looses_a_tornado_when_she_crashes() -> void:
	var made := _world("res://scenes/enemies/nightmare.tscn", Vector2(300, 0))
	var mare: Nightmare = made[1]
	mare.random_patterns = false  # her gallop first, not a draw
	mare.phase = 2
	for i in 400:
		await t.physics_frames(1)
		if mare.state == &"crash":
			break
	t.eq(mare.state, &"crash", "she gallops into the wall")
	t.eq(made[0].find_children("*", "FirePillar", false, false).size(), 0, "no fire in her wake: she is the wind")
	t.eq(made[0].find_children("*", "Tornado", false, false).size(), 1, "the wind she carried runs on as a tornado")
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


func test_the_town_streets_hold_no_redites() -> void:
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.begins_with("ville_") or not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		var foes := RoomLayout.parse(room.layout).entities.filter(func(entity: Array) -> bool: return entity[0] in "hgswzjiM")
		room.free()
		t.eq(foes, [], "%s: only townsfolk in the streets" % file)


func test_she_walks_into_the_inn_and_back_out() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/ville_01.tscn", &"start")
	await t.physics_frames(2)
	var doors: Array = game.room.find_children("*", "Door", false, false).filter(func(door: Door) -> bool: return door.target_room.ends_with("auberge.tscn"))
	t.eq(doors.size(), 1, "the inn has a door on the street")
	var door_x: float = doors[0].global_position.x
	game.player.global_position = doors[0].global_position
	await t.physics_frames(3)
	await _press_up()
	await t.root.get_tree().create_timer(Game.FADE_OUT + Game.FADE_HOLD + Game.FADE_IN + 0.05).timeout  # the fade to black
	t.eq(game.room.room_id, &"auberge", "Up at the door: inside")
	t.ok(not game.room.find_children("*", "Shrine", false, false).is_empty(), "with a Cierge votif to rest by")
	var out: Door = game.room.find_children("*", "Door", false, false)[0]
	game.player.global_position = out.global_position
	await t.physics_frames(3)
	await _press_up()
	await t.root.get_tree().create_timer(Game.FADE_OUT + Game.FADE_HOLD + Game.FADE_IN + 0.05).timeout  # the fade to black
	t.eq(game.room.room_id, &"ville_01", "and back out to the street")
	t.near(game.player.global_position.x, door_x, 1.0, "in front of the inn's door")
	game.queue_free()
	await t.process_frame
	SaveGame.erase()


## Up as a _process reads it: pressed right after a process frame.
func _press_up() -> void:
	await t.process_frame
	Input.action_press(&"move_up")
	await t.process_frame
	await t.process_frame
	Input.action_release(&"move_up")
	await t.physics_frames(2)


func test_the_pedlar_sells_for_bronze_once() -> void:
	await t.process_frame  # the last test's Ysolde gone from the tree
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	player.arsenal.bronze = 250
	var shop := Shop.open(player, &"boutique", "Bastien", "")
	var cire: Dictionary = Shop.WARES[&"boutique"].filter(func(ware: Dictionary) -> bool: return ware.id == "cire:shop:1")[0]
	var tear: Dictionary = Shop.WARES[&"boutique"][0]
	t.ok(not shop.buy(tear), "too dear")
	t.ok(shop.buy(cire), "a Cire votive for 200")
	t.eq(player.arsenal.cire, 1, "she has it")
	t.eq(player.arsenal.bronze, 50, "paid")
	player.arsenal.bronze = 1000
	t.ok(not shop.buy(cire), "sold only once")
	shop.queue_free()
	t.root.get_tree().paused = false
	player.queue_free()


func test_while_a_boss_speaks_the_camera_holds_it_and_ysolde() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room("res://scenes/rooms/nef_03.tscn", &"start")
	await t.root.get_tree().create_timer(BossIntro.REVEAL_TIME + 1.0).timeout
	var angel: Angel = game.room.find_children("*", "Angel", false, false)[0]
	var view: Vector2 = game.player.get_viewport().get_visible_rect().size
	var her: Vector2 = game.player.get_global_transform_with_canvas().origin
	var it: Vector2 = angel.get_global_transform_with_canvas().origin
	t.ok(Rect2(Vector2.ZERO, view).has_point(her) and Rect2(Vector2.ZERO, view).has_point(it), "both on screen while the Ange speaks")
	game.queue_free()
	SaveGame.erase()
