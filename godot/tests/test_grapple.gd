extends RefCounted

var t


func test_a_row_of_rings_is_climbed_forward() -> void:
	var world := Node2D.new()
	var rings: Array[GrappleRing] = []
	for x in [0.0, 80.0, 160.0]:
		var ring := GrappleRing.new()
		ring.position = Vector2(x, 0)
		world.add_child(ring)
		rings.append(ring)
	var hanging := Node2D.new()
	world.add_child(hanging)
	t.root.add_child(world)
	await t.physics_frames(1)
	hanging.global_position = rings[1].global_position + Vector2(0, 6)
	t.eq(GrappleRing.pick(hanging, 120.0, 1), rings[2], "facing right from the middle ring: the next one")
	t.eq(GrappleRing.pick(hanging, 120.0, -1), rings[0], "facing left: the one before")
	hanging.global_position = rings[2].global_position + Vector2(0, 6)
	t.eq(GrappleRing.pick(hanging, 120.0, 1), rings[1], "at the end of the row, back is the only way")
	world.queue_free()
