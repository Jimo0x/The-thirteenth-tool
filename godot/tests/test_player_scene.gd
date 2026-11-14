extends RefCounted

var t


func test_player_lands_on_floor() -> void:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(400, 20)
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	world.add_child(floor_body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(0, 20)
	world.add_child(player)
	t.root.add_child(world)

	await t.physics_frames(60)
	t.ok(player.is_on_floor(), "player rests on the floor")
	t.ok(player.is_in_group("player"), "player is in group player")
	t.eq(player.collision_layer, 2, "player on layer 2")
	t.eq(player.collision_mask, 5, "player collides with layers 1 and 3")
	world.queue_free()


func test_hurt_knocks_back_and_kills() -> void:
	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	t.root.add_child(world)
	var died := [false]
	player.died.connect(func(): died[0] = true)

	player.hurt(1, player.global_position.x - 10.0)
	t.eq(player.health.hp, 4, "hurt costs hp")
	t.ok(player.velocity.x > 0.0, "knocked away from the source")
	player.health.tick(Tuning.COMBAT.hurtIFrames)
	player.hurt(10, player.global_position.x - 10.0)
	t.ok(died[0], "died emitted at zero hp")
	world.queue_free()


func test_attack_hits_enemy_in_front() -> void:
	var enemy_script := GDScript.new()
	enemy_script.source_code = "extends Area2D\nvar hits := 0\nfunc take_hit(_damage: int, _from_x: float) -> void:\n\thits += 1\n"
	enemy_script.reload()
	var enemy := Area2D.new()
	enemy.set_script(enemy_script)
	enemy.collision_layer = 8
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(10, 14)
	enemy.add_child(shape)
	enemy.position = Vector2(20, 0)

	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	world.add_child(enemy)
	t.root.add_child(world)
	var hits := []
	player.hit_enemy.connect(func(node): hits.append(node))

	Input.action_press(&"attack")
	await t.physics_frames(6)
	Input.action_release(&"attack")
	t.eq(enemy.hits, 1, "enemy hit exactly once per swing")
	t.eq(hits, [enemy], "hit_enemy emitted")
	world.queue_free()
