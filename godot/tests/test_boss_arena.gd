extends RefCounted
## Bosses past the first two draw their attacks; every arena reshapes itself with its boss.

var t


func test_a_late_boss_never_plays_the_same_attack_twice_running() -> void:
	var boss: Boss = load("res://scenes/enemies/nightmare.tscn").instantiate()
	t.ok(boss.random_patterns, "the Jument draws her attacks")
	var played: Array = []
	for i in 40:
		played.append(boss.next_attack([&"gallop", &"stamp", &"embers"]))
	t.ok(range(1, played.size()).all(func(i: int) -> bool: return played[i] != played[i - 1]), "never twice running")
	t.eq(played.reduce(func(seen: Array, attack: StringName) -> Array: return seen if attack in seen else seen + [attack], []).size(), 3, "but all of them in turn")
	boss.free()
	var cocher: Boss = load("res://scenes/enemies/cocher.tscn").instantiate()
	t.ok(not cocher.random_patterns, "the first bosses keep to their cycle")
	cocher.free()


func test_the_arena_moves_its_planks_then_raises_spikes() -> void:
	var room: Room = load("res://scenes/rooms/crypte_03.tscn").instantiate()
	room.boss_down = false
	t.root.add_child(room)
	await t.physics_frames(2)
	var boss: Boss = room.find_children("*", "Boss", true, false)[0]
	boss.set_physics_process(false)
	var planks := room.get_node(^"Planks") as TileMapLayer
	var before := planks.get_used_cells()
	room.reshape(2, boss)
	var after := planks.get_used_cells()
	t.eq(after.size(), before.size(), "as many planks")
	t.ok(after != before and after.all(func(cell: Vector2i) -> bool: return before.any(func(old: Vector2i) -> bool: return old.y == cell.y)), "moved along, at the same heights")
	room.reshape(3, boss)
	await t.physics_frames(int(Room.SPIKE_WARNING * 60.0) + 5)
	var hazards := room.get_node(^"Hazards") as TileMapLayer
	t.eq(hazards.get_used_cells().size(), Room.SIDE_SPIKES * 2, "spikes against both sides")
	boss.died.emit(false)  # its knees and phases aside: what the room does when it falls
	t.eq(hazards.get_used_cells().size(), 0, "the boss down, they sink back")
	room.queue_free()
