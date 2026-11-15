extends RefCounted

var t


## A floor whose top is at y = 40, with the player standing (or dropped) above it.
func _world(player_y: float = 33.0) -> Array:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(800, 20)
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	world.add_child(floor_body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(0, player_y)
	world.add_child(player)
	t.root.add_child(world)
	return [world, player]


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await t.physics_frames(2)
	Input.action_release(action)


func test_landing_plays_land_then_idle_and_raises_dust() -> void:
	var made: Array = _world(-60.0)
	var world: Node2D = made[0]
	var player: Player = made[1]
	var sprite: AnimatedSprite2D = player.get_node("Sprite")
	for i in 90:
		await t.physics_frames(1)
		if player.is_on_floor():
			break
	t.ok(player.is_on_floor(), "the fall ends on the floor")
	t.eq(sprite.animation, &"land", "touching down plays land")
	t.eq(world.find_children("*", "Dust", false, false).size(), 1, "and kicks up dust")
	await t.physics_frames(20)
	t.eq(sprite.animation, &"idle", "then settles into idle")
	await t.physics_frames(60)
	t.eq(world.find_children("*", "Dust", false, false).size(), 0, "the dust frees itself once settled")
	world.queue_free()


func test_running_raises_dust_on_the_floor() -> void:
	var made: Array = _world()
	var world: Node2D = made[0]
	var puffs := [0]
	world.child_entered_tree.connect(func(node: Node) -> void:
		if node is Dust:
			puffs[0] += 1)
	await t.physics_frames(10)
	Input.action_press(&"move_right")
	await t.physics_frames(40)
	Input.action_release(&"move_right")
	t.ok(puffs[0] >= 2, "a puff every few steps while running (got %d)" % puffs[0])
	world.queue_free()


func test_dash_leaves_afterimages_that_fade_quickly() -> void:
	var made: Array = _world()
	var world: Node2D = made[0]
	await t.physics_frames(10)
	var first_seen := {}
	var lifetimes: Array[int] = []
	world.child_entered_tree.connect(func(node: Node) -> void:
		if node is Afterimage:
			first_seen[node] = Engine.get_physics_frames()
			node.tree_exiting.connect(func() -> void:
				lifetimes.append(Engine.get_physics_frames() - first_seen[node])))
	await _tap(&"dash")
	await t.physics_frames(38)
	t.ok(first_seen.size() >= 3, "a dash leaves at least three afterimages (got %d)" % first_seen.size())
	t.eq(lifetimes.size(), first_seen.size(), "all of them are gone")
	t.ok(lifetimes.all(func(frames: int) -> bool: return frames < 24), "each within 0.4 s (%s frames)" % [lifetimes])
	world.queue_free()


func test_stealing_plays_steal() -> void:
	var made: Array = _world()
	var world: Node2D = made[0]
	var player: Player = made[1]
	await t.physics_frames(10)
	var wisp: ShadowWisp = load("res://scenes/combat/shadow_wisp.tscn").instantiate()
	wisp.power = &"flash"
	wisp.position = player.position
	world.add_child(wisp)
	await _tap(&"steal")
	t.ok(player.stolen != null, "the shadow was stolen")
	t.eq(player.get_node("Sprite").animation, &"steal", "and the steal animation plays")
	world.queue_free()


func test_shadow_power_plays_its_animation() -> void:
	var made: Array = _world()
	var world: Node2D = made[0]
	var player: Player = made[1]
	await t.physics_frames(10)
	player.stolen = StolenShadow.of(&"flash")
	await _tap(&"shadow_power")
	t.eq(player.stolen.charges, 2, "the power went off")
	t.eq(player.get_node("Sprite").animation, &"shadow_power", "and its animation plays")
	world.queue_free()


func test_effects_have_no_collision() -> void:
	var world := Node2D.new()
	t.root.add_child(world)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheet.build(Player.SHEET, Player.FRAME, Player.ANIMS)
	sprite.play(&"run")
	world.add_child(sprite)
	var effects: Array[Node] = [Afterimage.spawn(world, sprite)]
	for kind in [&"land", &"run", &"jump", &"dash"]:
		effects.append(Dust.spawn(world, Vector2.ZERO, kind))
	t.ok(effects.all(func(node: Node) -> bool: return node != null and not node is CollisionObject2D), "every effect spawned, none is a body")
	t.eq(world.find_children("*", "CollisionObject2D", true, false).size(), 0, "and none carries one")
	world.queue_free()


func test_unknown_dust_kind_is_an_error() -> void:
	var world := Node2D.new()
	t.root.add_child(world)
	t.expect_error("Dust.spawn with an unknown kind")
	t.eq(Dust.spawn(world, Vector2.ZERO, &"splash"), null, "nothing is spawned")
	t.eq(world.get_child_count(), 0, "and nothing is added")
	world.queue_free()
