extends RefCounted
## Ysolde's outfits change with the story; her head slides past ledge corners.

var t


func test_a_jump_slides_past_a_ledge_corner() -> void:
	var world := Node2D.new()
	for spec in [[Vector2(0, 50), Vector2(400, 20)], [Vector2(-16, -40), Vector2(32, 16)]]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = spec[1]
		body.add_child(shape)
		body.position = spec[0]
		world.add_child(body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	# The block's right edge is at x = 0; her left side (x - 6) overlaps it by 3 px.
	player.position = Vector2(9, 24)
	world.add_child(player)
	t.root.add_child(world)
	await t.physics_frames(3)
	Input.action_press(&"jump")
	await t.physics_frames(20)
	Input.action_release(&"jump")
	t.ok(player.global_position.y < -20.0, "she rises past the corner instead of bumping it (y %s)" % player.global_position.y)
	t.ok(player.global_position.x >= 6.0, "nudged clear of the block")
	world.queue_free()


func test_bringing_down_a_boss_brings_a_new_outfit() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.player.dropped_in = false
	game.load_room("res://scenes/rooms/ville_04.tscn", &"start")
	await t.physics_frames(2)
	t.eq(game.player.outfit, 0, "she starts as the bell-ringer")
	var mare: Nightmare = game.room.find_children("*", "Nightmare", false, false)[0]
	mare.phase = Boss.PHASES
	mare.take_hit(100000, 0.0)
	await t.create_timer(Game.OUTFIT_DELAY + 0.2).timeout
	t.eq(game.player.outfit, 1, "then wears the next outfit")
	game.queue_free()
	await t.process_frame
	var again: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(again)
	await t.process_frame
	t.eq(again.player.outfit, 1, "and keeps it after a reload")
	again.queue_free()
	SaveGame.erase()
