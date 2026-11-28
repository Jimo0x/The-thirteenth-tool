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
	t.eq(player.collision_mask, 1, "player collides with the world only")
	world.queue_free()


func test_hurt_knocks_back_and_kills() -> void:
	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	t.root.add_child(world)
	var died := [false]
	player.died.connect(func(): died[0] = true)

	player.hurt(1, player.global_position.x - 10.0)
	t.eq(player.health.hp, player.health.max_hp - 1, "hurt costs hp")
	t.ok(player.velocity.x > 0.0, "knocked away from the source")
	player.health.tick(Tuning.COMBAT.hurtIFrames)
	player.hurt(1000, player.global_position.x - 10.0)
	t.ok(died[0], "died emitted at zero hp")
	world.queue_free()


func test_attack_hits_enemy_in_front() -> void:
	var enemy_script := GDScript.new()
	enemy_script.source_code = "extends Area2D\nvar hits := 0\nfunc take_hit(_damage: int, _from_x: float) -> void:\n\thits += 1\n"
	enemy_script.reload()
	var enemy := Area2D.new()
	enemy.set_script(enemy_script)
	enemy.collision_layer = 8
	enemy.add_to_group(&"enemy")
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
	await t.physics_frames(2)
	Input.action_release(&"attack")
	await t.physics_frames(16)
	t.eq(enemy.hits, 1, "enemy hit exactly once per swing")
	t.eq(hits, [enemy], "hit_enemy emitted")
	world.queue_free()


## Spawns a player in mid-air and down-attacks; returns true once the pogo velocity shows up.
func _down_attack_bounces(player: Player) -> bool:
	var bounce := -Tuning.PHYS.jumpSpeed * 0.85
	Input.action_press(&"move_down")
	Input.action_press(&"attack")
	var bounced := false
	for i in 12:
		await t.physics_frames(1)
		if player.velocity.y == bounce:
			bounced = true
			break
	Input.action_release(&"attack")
	Input.action_release(&"move_down")
	if bounced:
		await t.physics_frames(1)
		t.ok(player.velocity.y < -200.0, "bounce is not eaten by the jump cut (got %s)" % player.velocity.y)
	return bounced


func test_down_attack_bounces_on_enemy() -> void:
	var enemy_script := GDScript.new()
	enemy_script.source_code = "extends Area2D\nfunc take_hit(_damage: int, _from_x: float) -> void:\n\tpass\n"
	enemy_script.reload()
	var enemy := Area2D.new()
	enemy.set_script(enemy_script)
	enemy.collision_layer = 8
	enemy.add_to_group(&"enemy")
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(14, 14)
	enemy.add_child(shape)
	enemy.position = Vector2(0, 20)

	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	world.add_child(enemy)
	t.root.add_child(world)
	t.ok(await _down_attack_bounces(player), "down-attack on an enemy bounces")
	world.queue_free()


func test_down_attack_bounces_on_hazard_tilemap() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(16, 16)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1 << 5)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	source.texture_region_size = Vector2i(16, 16)
	tile_set.add_source(source)  # before create_tile so the tile gets the physics layer
	source.create_tile(Vector2i.ZERO)
	var tile_data := source.get_tile_data(Vector2i.ZERO, 0)
	tile_data.add_collision_polygon(0)
	tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	var spikes := TileMapLayer.new()
	spikes.tile_set = tile_set
	spikes.set_cell(Vector2i(0, 1), 0, Vector2i.ZERO)

	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(8, 0)
	world.add_child(player)
	world.add_child(spikes)
	t.root.add_child(world)
	t.ok(await _down_attack_bounces(player), "down-attack on hazard tiles bounces")
	world.queue_free()


func test_knockback_adds_and_keeps_facing() -> void:
	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	t.root.add_child(world)
	player.hurt(1, player.global_position.x + 10.0)
	t.eq(player.motor.facing, 1, "facing untouched by hurt")
	Input.action_press(&"move_left")
	await t.physics_frames(2)
	Input.action_release(&"move_left")
	t.eq(player.motor.facing, 1, "facing frozen during knockback")
	t.ok(player.global_position.x < 0.0 or player.velocity.x != 0.0, "moved")
	world.queue_free()


## Jump off a wall, steer back to it, jump again: she climbs a single wall.
func test_ysolde_climbs_a_single_wall_by_jumping_off_it() -> void:
	var world := Node2D.new()
	for spec in [[Vector2(0, 50), Vector2(400, 20)], [Vector2(-20, -300), Vector2(20, 700)]]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = spec[1]
		body.add_child(shape)
		body.position = spec[0]
		world.add_child(body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(20, 20)
	world.add_child(player)
	t.root.add_child(world)
	player.arsenal.collect(Arsenal.ABILITY_CLAWS)
	player.arsenal.collect(Arsenal.ABILITY_WINGS)
	await t.physics_frames(10)
	var floor_y := player.position.y
	var highest := floor_y
	Input.action_press(&"move_left")
	for i in 400:
		await t.physics_frames(1)
		highest = minf(highest, player.position.y)
		if player.motor.state == &"wall" or player.is_on_floor():
			Input.action_press(&"jump")
			await t.physics_frames(14)  # held, or the jump cut eats the climb
			Input.action_release(&"jump")
	Input.action_release(&"move_left")
	t.ok(highest < floor_y - 200.0, "she climbs well above a double jump (rose %d px)" % int(floor_y - highest))
	world.queue_free()


func test_ysolde_hauls_herself_onto_a_ledge_at_chest_height() -> void:
	var world := Node2D.new()
	for spec in [[Vector2(0, 50), Vector2(400, 20)], [Vector2(-40, 26), Vector2(60, 28)]]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = spec[1]
		body.add_child(shape)
		body.position = spec[0]
		world.add_child(body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-3, 10)  # in the air beside the wall, feet below its top
	world.add_child(player)
	t.root.add_child(world)
	Input.action_press(&"move_left")
	await t.physics_frames(30)
	Input.action_release(&"move_left")
	t.ok(player.position.x < 0.0 and player.position.y < 12.0 - Player.BODY_SIZE.y / 2.0 + 2.0, "she stands on the ledge (%s)" % player.position)
	world.queue_free()
