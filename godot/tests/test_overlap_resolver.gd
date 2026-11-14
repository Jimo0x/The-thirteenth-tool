extends RefCounted

var t

const BODY := Rect2(0, 0, 10, 14)


func _box(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


func _shadows(rects: Array[Rect2]) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	for rect in rects:
		polygons.append(_box(rect))
	return polygons


func test_no_overlap_returns_zero() -> void:
	t.eq(OverlapResolver.resolve(BODY, _shadows([Rect2(40, 40, 20, 20)]), []), Vector2.ZERO, "nothing to push out of")


func test_standing_on_shadow_is_not_overlap() -> void:
	t.eq(OverlapResolver.resolve(BODY, _shadows([Rect2(-20, 14, 50, 10)]), []), Vector2.ZERO, "edge contact is not overlap")


func test_pushes_up_when_shadow_grows_under_feet() -> void:
	t.eq(OverlapResolver.resolve(BODY, _shadows([Rect2(-20, 11, 50, 10)]), []), Vector2(0, -3), "lifted onto the shadow")


func test_avoids_walls_when_pushing() -> void:
	var wall := Rect2(-50, -20, 110, 20)
	var offset = OverlapResolver.resolve(BODY, _shadows([Rect2(2, 11, 6, 30)]), [wall])
	t.eq(offset, Vector2(-8, 0), "sidesteps instead of going up into the wall")


func test_returns_null_when_boxed_in() -> void:
	# Walls thicker than max_push, so no push can tunnel through them.
	var solids: Array[Rect2] = [Rect2(-61, -61, 60, 136), Rect2(11, -61, 60, 136), Rect2(-61, -61, 132, 60), Rect2(-61, 15, 132, 60)]
	t.eq(OverlapResolver.resolve(BODY, _shadows([Rect2(-100, -100, 210, 214)]), solids), null, "no free spot within reach")


func test_never_tunnels_through_a_thin_wall() -> void:
	var ceiling := Rect2(-50, -16, 110, 16)
	var floor := Rect2(-50, 14, 110, 16)
	# Free space starts above the ceiling at 30 px up; sideways is out of reach.
	var offset = OverlapResolver.resolve(BODY, _shadows([Rect2(-100, -10, 210, 30)]), [ceiling, floor])
	t.eq(offset, null, "the push would cross the ceiling")
