class_name OverlapResolver
## Finds the smallest push that frees a body from the shadows it overlaps without
## sending it into a wall or another shadow.

## Tried in this order at each distance, so the player is lifted before shoved.
const DIRECTIONS: Array[Vector2] = [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]
## Below this the intersection is an edge contact, like a player standing on a shadow.
const MIN_OVERLAP_AREA := 0.001


## Vector2 offset (ZERO when already free), or null when no free spot is within max_push.
static func resolve(body: Rect2, shadows: Array[PackedVector2Array], solids: Array[Rect2], max_push: int = 48) -> Variant:
	if not _overlaps_any_shadow(body, shadows):
		return Vector2.ZERO
	for distance in range(1, max_push + 1):
		for direction in DIRECTIONS:
			var offset := direction * distance
			var moved := Rect2(body.position + offset, body.size)
			if _is_free(moved, body.merge(moved), shadows, solids):
				return offset
	return null


static func overlaps(body: Rect2, polygon: PackedVector2Array) -> bool:
	var corners := PackedVector2Array([body.position, Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)])
	for piece in Geometry2D.intersect_polygons(corners, polygon):
		if absf(_doubled_area(piece)) / 2.0 > MIN_OVERLAP_AREA:
			return true
	return false


## Checks the whole swept path against solids, or a push could tunnel through a
## one-tile wall and out of the room.
static func _is_free(body: Rect2, swept: Rect2, shadows: Array[PackedVector2Array], solids: Array[Rect2]) -> bool:
	for solid in solids:
		if swept.intersects(solid):  # strict: touching a wall is fine
			return false
	return not _overlaps_any_shadow(body, shadows)


static func _overlaps_any_shadow(body: Rect2, shadows: Array[PackedVector2Array]) -> bool:
	for shadow in shadows:
		if overlaps(body, shadow):
			return true
	return false


static func _doubled_area(points: PackedVector2Array) -> float:
	var doubled := 0.0
	for i in points.size():
		doubled += points[i].cross(points[(i + 1) % points.size()])
	return doubled
