extends RefCounted
## The far shore: the ferry, the Clown and his masks, and the hidden part of the night.

var t


## A long floor with its top at y = 40, walls far either side, and Ysolde.
func _ring() -> Array:
	var world := Node2D.new()
	for part in [[Vector2(0, 50), Vector2(2000, 20)], [Vector2(-500, -100), Vector2(20, 400)], [Vector2(500, -100), Vector2(20, 400)]]:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = part[1]
		body.add_child(shape)
		body.position = part[0]
		world.add_child(body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-150, 24)
	world.add_child(player)
	t.root.add_child(world)
	return [world, player]


func test_the_clown_wears_a_beaten_boss_and_shares_its_life() -> void:
	var made := _ring()
	made[1].arsenal.found.append("boss:nightmare")
	var clown: Clown = load("res://scenes/enemies/clown.tscn").instantiate()
	clown.position = Vector2(0, 16)
	made[0].add_child(clown)
	await t.physics_frames(2)
	t.eq(Clown.faces(t.root.get_tree()), [&"nightmare"], "only the faces she has beaten")
	clown.phase = 2
	clown.put_on(&"nightmare")
	await t.physics_frames(2)
	t.ok(clown.mask is Nightmare and not clown.visible, "the Jument fights in his place")
	var hp := clown.health.hp
	clown.mask.take_hit(50, -150.0)
	t.eq(clown.health.hp, hp - 50, "her blows land on the Clown")
	clown.take_off()
	await t.physics_frames(2)
	t.ok(clown.mask == null and clown.visible, "the mask comes off")
	t.eq(made[0].get_children().filter(func(node: Node) -> bool: return node is Nightmare and not node.is_queued_for_deletion()).size(), 0, "and the Jument is gone")
	made[0].queue_free()


func test_a_kneeling_mask_hands_the_next_phase_to_the_clown() -> void:
	var made := _ring()
	var clown: Clown = load("res://scenes/enemies/clown.tscn").instantiate()
	clown.position = Vector2(0, 16)
	made[0].add_child(clown)
	await t.physics_frames(2)
	clown.phase = 2
	clown.put_on(&"angel")
	await t.physics_frames(2)
	clown.mask.take_hit(clown.max_hp, -150.0)
	await t.physics_frames(2)
	t.ok(clown.mask == null and clown.kneeling(), "the mask on its knees: he kneels in its place")
	await t.physics_frames(int(Boss.KNEEL_TIME * 60.0) + 5)
	t.eq(clown.phase, 3, "and rises in his last form")
	made[0].queue_free()


func test_the_ferryman_waits_for_the_end_of_the_night() -> void:
	var arsenal := Arsenal.new()
	t.ok(not Ferry.open(arsenal), "no crossing while the night lasts")
	arsenal.found.append("ending:briser")
	t.ok(Ferry.open(arsenal), "once an ending is told, he rows")
	var quay: Room = load("res://scenes/rooms/ville_01.tscn").instantiate()
	t.root.add_child(quay)
	var ferries: Array = quay.find_children("*", "Ferry", false, false)
	t.eq(ferries.size(), 1, "a ferry at the quay")
	t.ok(ferries[0].target_room.ends_with("rive_01.tscn"), "to the far shore")
	t.ok(quay.has_spawn(&"ferry"), "and a place to land on the way back")
	quay.queue_free()


func test_the_night_counts_to_a_hundred_then_twelve_more_once_over() -> void:
	var arsenal := Arsenal.new()
	var targets := Completion.targets()
	t.ok(targets.base.size() > 30 and targets.hidden.size() >= 6, "much to find, some of it across the water")
	t.ok("boss:clown" in targets.hidden and "boss:prieur" in targets.base, "the Clown is the hidden part")
	for id: String in targets.base + targets.hidden:
		if id.begins_with("weapon:"):
			arsenal.levels[StringName(id.trim_prefix("weapon:"))] = 1
		else:
			arsenal.found.append(id)
	t.eq(Completion.label(arsenal), "100 %", "everything seen, the night not over: a hundred")
	arsenal.found.append("ending:treizieme")
	t.eq(Completion.label(arsenal), "112 %", "over, the far shore shows")


func test_an_emptied_gigan_altar_stays_empty() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	var altar := Relic.new()
	altar.id = "altar:test:1:1"
	t.root.add_child(altar)
	await t.process_frame
	t.ok("altar:test:1:1" in player.arsenal.found, "taken where she stands, and remembered")
	var again := Relic.new()
	again.id = "altar:test:1:1"
	again.position = Vector2(500, 0)
	t.root.add_child(again)
	await t.process_frame
	t.ok(not is_instance_valid(again) or again.is_queued_for_deletion(), "back in the room, no new Gigan waits on it")
	player.queue_free()
