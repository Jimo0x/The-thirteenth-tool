extends RefCounted
## The Redites of the cemetery, the church and the marsh.

var t


## A long floor with its top at y = 40, `scene` at `at` and, optionally, the player.
func _world(scene: String, at: Vector2, player_x := INF) -> Array:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(2000, 20)
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	world.add_child(floor_body)
	var redite: Enemy = load(scene).instantiate()
	redite.position = at
	world.add_child(redite)
	if player_x != INF:
		var player: Player = load("res://scenes/player/player.tscn").instantiate()
		player.position = Vector2(player_x, 24)
		world.add_child(player)
	t.root.add_child(world)
	return [world, redite]


func test_the_buried_skeleton_cannot_be_struck_until_it_rises() -> void:
	var made := _world("res://scenes/enemies/skeleton.tscn", Vector2(0, 20))
	var skeleton: Skeleton = made[1]
	await t.physics_frames(10)
	t.eq(skeleton.state, &"buried", "lies still with no one around")
	t.ok(Combat.overlapping(skeleton, Rect2(-20, 0, 40, 40), 0xFFFFFFFF).filter(func(n: Node) -> bool: return n == skeleton).is_empty(), "no blow finds it under the earth")
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(60, 24)
	made[0].add_child(player)
	await t.physics_frames(3)
	t.eq(skeleton.state, &"rise", "it claws up when she comes near")
	await t.physics_frames(60)
	t.eq(skeleton.state, &"walk", "then walks")
	t.ok(not Combat.overlapping(skeleton, Rect2(-20, 0, 40, 40), 0xFFFFFFFF).filter(func(n: Node) -> bool: return n == skeleton).is_empty(), "and can be struck")
	t.ok(skeleton.position.x > 0.0, "towards her")
	made[0].queue_free()


func test_the_burning_ghoul_runs_faster_until_struck() -> void:
	var made := _world("res://scenes/enemies/burning_ghoul.tscn", Vector2(0, 20), 400.0)
	var ghoul: BurningGhoul = made[1]
	await t.physics_frames(5)
	t.eq(ghoul.speed, 0.0, "too far to have seen her")
	made[0].get_node(^"Player").position.x = 120.0
	await t.physics_frames(30)
	var early := ghoul.speed
	await t.physics_frames(30)
	t.ok(ghoul.speed > early and early > 0.0, "it gathers speed once it has seen her")
	ghoul.take_hit(1, 200.0)
	t.eq(ghoul.speed, BurningGhoul.START_SPEED, "a blow knocks the run out of it")
	made[0].queue_free()


func test_the_spider_hangs_until_she_passes_beneath() -> void:
	var made := _world("res://scenes/enemies/spider.tscn", Vector2(0, -60), 200.0)
	var spider: Spider = made[1]
	await t.physics_frames(20)
	t.ok(spider.hanging and spider.position.y < -50.0, "it waits on its thread")
	made[0].get_node(^"Player").position.x = 10.0
	await t.physics_frames(60)
	t.ok(not spider.hanging and spider.is_on_floor(), "and drops when she is beneath")
	made[0].queue_free()


func test_the_chantre_lobs_fire_and_slips_away_when_she_closes_in() -> void:
	var made := _world("res://scenes/enemies/chantre.tscn", Vector2(0, 20), 150.0)
	var chantre: Chantre = made[1]
	await t.physics_frames(int((Chantre.COOLDOWN + 1.0) * 60.0) + 10)
	var shots: Array = made[0].get_children().filter(func(node: Node) -> bool: return node is Projectile)
	t.ok(not shots.is_empty() and shots[0].gravity > 0.0, "a ball of fire, thrown up and over")
	made[0].get_node(^"Player").position.x = chantre.position.x + 20.0
	await t.physics_frames(3)
	t.eq(chantre.state, &"blink", "too close: he vanishes")
	t.ok(absf(chantre.position.x - made[0].get_node(^"Player").position.x) > Chantre.TOO_CLOSE, "and stands again further off")
	made[0].queue_free()


func test_a_rotten_plank_gives_way_then_grows_back() -> void:
	var world := Node2D.new()
	var plank := Crumble.new()
	plank.position = Vector2(0, 40)
	world.add_child(plank)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(0, 0)
	world.add_child(player)
	t.root.add_child(world)
	await t.physics_frames(20)
	t.ok(player.is_on_floor(), "it bears her for a breath")
	await t.physics_frames(int(Crumble.BEARS * 60.0) + 10)
	t.ok(not player.is_on_floor(), "then gives way")
	player.position = Vector2(300, 0)
	await t.physics_frames(int(Crumble.GONE * 60.0) + 10)
	t.ok(not plank.get_child(0).disabled, "and grows back")
	world.queue_free()


func test_hearts_and_the_griffes_change_ysolde_for_good() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	var before := player.health.max_hp
	player.arsenal.collect("coeur:nef_01:5:24")
	player.arsenal.collect("coeur:nef_02:1:31")
	t.eq(player.health.max_hp, before + 2 * Arsenal.HEART_HP, "each Cœur de bronze adds to her life")
	t.ok(not player.motor.climbs, "no claws yet")
	t.eq(player.motor.max_air_jumps, 0, "nor wings: one jump only")
	player.arsenal.collect(Arsenal.ABILITY_CLAWS)
	player.arsenal.collect(Arsenal.ABILITY_WINGS)
	t.ok(player.motor.climbs, "the Griffes let her climb walls")
	t.eq(player.motor.max_air_jumps, 1, "the Ailes give her a second jump")
	player.respawn_at(Vector2.ZERO)
	t.ok(player.motor.climbs and player.motor.max_air_jumps == 1 and player.health.max_hp == before + 2 * Arsenal.HEART_HP, "kept after a death")
	player.queue_free()


func test_the_risen_skeleton_rears_back_then_rakes_her() -> void:
	var made := _world("res://scenes/enemies/skeleton.tscn", Vector2(0, 20), 20.0)
	var skeleton: Skeleton = made[1]
	var player: Player = made[0].get_node(^"Player")
	for i in 120:
		await t.physics_frames(1)
		if skeleton.state == &"windup":
			break
	t.eq(skeleton.state, &"windup", "at arm's length it rears back")
	var hp := player.health.hp
	await t.physics_frames(int(Skeleton.SWIPE_WINDUP * 60.0) + 2)
	t.ok(player.health.hp < hp, "then the rake lands")
	made[0].queue_free()


func test_walkers_take_spikes_for_a_ledge() -> void:
	var room := Room.new()
	room.layout = "........\n........\n........\n...^^...\n########"
	t.root.add_child(room)
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.position = Vector2(24, 56)
	room.add_child(hound)
	await t.physics_frames(10)
	t.ok(hound.safe_ground_ahead(-1.0, 12.0, Hound.BODY_HEIGHT), "stone behind it")
	t.ok(not hound.safe_ground_ahead(1.0, 28.0, Hound.BODY_HEIGHT), "spikes ahead are no floor")
	room.queue_free()


func test_a_champion_shuts_its_arena_until_it_falls() -> void:
	var made := _world("res://scenes/enemies/hound.tscn", Vector2(-300, 20), 60.0)
	made[1].queue_free()
	var champion := Champion.make("7")
	champion.position = Vector2(0, 0)
	made[0].add_child(champion)
	await t.physics_frames(10)
	var walls: Array = made[0].get_children().filter(func(node: Node) -> bool: return node is ArenaWall)
	t.eq(walls.size(), 2, "walls of light either side")
	t.ok(walls.all(func(wall: ArenaWall) -> bool: return absf(wall.global_position.x) > 100.0), "out of the fight's way")
	champion.take_hit(10000, 0.0)
	await t.physics_frames(2)
	t.ok(walls.all(func(wall: ArenaWall) -> bool: return not is_instance_valid(wall) or wall.collision_layer == 0), "felled, it lets her go")
	made[0].queue_free()
