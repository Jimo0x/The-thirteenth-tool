extends RefCounted

var t


## A long floor with its top at y = 40, a hound on it and, optionally, the player.
func _world(player_x := INF) -> Array:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(2000, 20)
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	world.add_child(floor_body)
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.position = Vector2(0, 32)
	world.add_child(hound)
	if player_x != INF:
		var player: Player = load("res://scenes/player/player.tscn").instantiate()
		player.position = Vector2(player_x, 24)
		world.add_child(player)
	t.root.add_child(world)
	return [world, hound]


func test_patrols_without_the_player() -> void:
	var made := _world()
	var hound: Hound = made[1]
	await t.physics_frames(30)
	t.eq(hound.state, &"patrol", "keeps its round")
	t.ok(absf(hound.position.x) > 5.0, "and walks")
	made[0].queue_free()


func test_telegraphs_then_charges_at_a_close_player() -> void:
	var made := _world(120.0)
	var hound: Hound = made[1]
	await t.physics_frames(3)
	t.eq(hound.state, &"windup", "crouches first")
	var x_before := hound.position.x
	await t.physics_frames(int(Hound.WINDUP * 60.0) - 6)
	t.near(hound.position.x, x_before, 1.0, "and holds still while it telegraphs")
	await t.physics_frames(10)
	t.eq(hound.state, &"charge", "then charges")
	t.eq(hound.direction, 1.0, "towards the player")
	made[0].queue_free()


func test_dies_at_zero_hp_and_flashes_when_hit() -> void:
	var made := _world()
	var hound: Hound = made[1]
	await t.physics_frames(1)
	hound.take_hit(10, -20.0)
	await t.physics_frames(1)
	t.eq(hound.get_node("Sprite").material.get_shader_parameter(&"flash"), 1.0, "a hit flashes white")
	hound.take_hit(1000, -20.0)
	t.ok(hound.at_bay() and not hound.is_dead(), "at zero hp it holds still, at Ysolde's mercy")
	hound.take_hit(1000, -20.0)
	t.ok(hound.at_bay(), "the rest of the killing combo is not yet a choice")
	await t.physics_frames(int(Enemy.AT_BAY_GRACE * 60.0) + 2)
	var x := hound.global_position.x
	await t.physics_frames(10)
	t.eq(hound.global_position.x, x, "it does not move while she chooses")
	t.ok(hound.can_be_delivered(), "it can be delivered")
	hound.take_hit(1, -20.0)
	t.ok(hound.is_dead(), "a blow finishes it")
	await t.physics_frames(1)
	t.ok(not is_instance_valid(hound), "and gone")
	made[0].queue_free()
