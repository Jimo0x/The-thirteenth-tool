extends RefCounted
## Champions and the townsfolk's quests.

var t


func _layouts() -> Dictionary:
	var layouts := {}
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if file.ends_with(".tscn"):
			var room: Room = load("res://scenes/rooms/" + file).instantiate()
			layouts[room.room_id] = room.layout
			room.free()
	return layouts


func test_each_champion_stands_in_exactly_one_room() -> void:
	var layouts := _layouts()
	for glyph: String in Champion.ALL:
		var rooms := layouts.keys().filter(func(id: StringName) -> bool: return glyph in layouts[id])
		t.eq(rooms.size(), 1, "%s stands in one room %s" % [Champion.ALL[glyph].name, rooms])


func test_every_quest_item_lies_in_its_room() -> void:
	var layouts := _layouts()
	for room_id: StringName in Quests.ITEMS_BY_ROOM:
		t.ok(layouts.has(room_id) and "&" in layouts[room_id], "%s holds its %s" % [room_id, Quests.ITEMS_BY_ROOM[room_id]])
	for room_id: StringName in layouts:
		if "&" in layouts[room_id]:
			t.ok(Quests.ITEMS_BY_ROOM.has(room_id), "%s's item belongs to a quest" % room_id)
	for id: StringName in Quests.ALL:
		var goal: Dictionary = Quests.ALL[id].goal
		if goal.has("found") and goal.found.begins_with("champion:"):
			t.ok(Champion.ALL.has(goal.found.get_slice(":", 1)), "%s's champion exists" % id)
		elif goal.has("found") and goal.found.begins_with("boss:"):
			var targets := Completion.targets()
			t.ok(goal.found in targets.base + targets.hidden, "%s's boss stands somewhere" % id)
		elif goal.has("found"):
			var items: int = Quests.ITEMS_BY_ROOM.keys().filter(func(room_id: StringName) -> bool: return goal.found == "%s:" % Quests.ITEMS_BY_ROOM[room_id]).reduce(func(count: int, room_id: StringName) -> int: return count + layouts[room_id].count("&"), 0)
			t.eq(items, goal.count, "%s: as many items in the world as it asks for" % id)
		t.ok(Townsfolk.PEOPLE.has(Quests.ALL[id].giver), "%s's giver lives somewhere" % id)


func test_a_quest_is_offered_then_settled_and_paid() -> void:
	var arsenal := Arsenal.new()
	t.eq(Quests.talk(&"heloise", arsenal), Quests.ALL[&"echarpe"].ask, "Héloïse asks for the scarf")
	t.ok(Quests.offered(&"echarpe", arsenal), "offered")
	t.eq(Quests.talk(&"heloise", arsenal), "", "nothing more to say about it until it is found")
	arsenal.collect("echarpe:marais_03:1:1")
	var hearts := arsenal.hearts()
	t.eq(Quests.talk(&"heloise", arsenal), Quests.ALL[&"echarpe"].done, "she thanks Ysolde")
	t.ok(Quests.settled(&"echarpe", arsenal), "settled")
	t.eq(arsenal.hearts(), hearts + 1, "and pays a Cœur de bronze")
	t.eq(Quests.talk(&"heloise", arsenal), Quests.ALL[&"chien"].ask, "then asks the next thing")


func test_the_registry_counts_the_delivered() -> void:
	var arsenal := Arsenal.new()
	Quests.talk(&"corentin", arsenal)
	arsenal.delivered = 14
	t.eq(Quests.progress(&"registre", arsenal), [14, 15], "fourteen of fifteen")
	t.eq(Quests.talk(&"corentin", arsenal), "", "not yet")
	arsenal.delivered = 15
	var capacity := arsenal.flask_capacity()
	t.eq(Quests.talk(&"corentin", arsenal), Quests.ALL[&"registre"].done, "settled at fifteen")
	t.eq(arsenal.flask_capacity(), capacity + 1, "with a Larme: one sip more in the gourd")


func test_a_champion_is_big_falls_for_good_and_leaves_its_prize() -> void:
	var world := Node2D.new()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	world.add_child(player)
	t.root.add_child(world)
	var champion := Champion.make("1")
	world.add_child(champion)
	await t.physics_frames(2)
	t.eq(champion.health.max_hp, Champion.ALL["1"].hp, "much tougher than its kind")
	t.ok(champion.scale.x > 1.5 and champion.heavy, "huge and unmoved by blows")
	t.ok(not champion.can_be_delivered_kind(), "too far gone to be delivered")
	champion.take_hit(champion.max_hp / 2, 0.0)
	await t.physics_frames(1)
	var crown := champion.get_children().filter(func(child: Node) -> bool: return child is Champion)[0] as Champion
	t.ok(crown.enraged, "at half its life it rages")
	champion.take_hit(champion.max_hp, 0.0)
	await t.physics_frames(2)
	t.ok("champion:1" in player.arsenal.found, "felled for good")
	t.ok(Champion.felled("1", t.root.get_tree()), "and known as such")
	var prizes := world.get_children().filter(func(node: Node) -> bool: return node is Pickup)
	t.ok(prizes.size() == 1 and prizes[0].kind == Champion.ALL["1"].reward, "it leaves its prize")
	world.queue_free()
