extends RefCounted

var t


func _light(pos := Vector2.ZERO, radius := 100.0, cone := PI, enabled := true) -> Dictionary:
	return {pos = pos, radius = radius, direction = Vector2.RIGHT, cone_half_angle = cone, enabled = enabled}


func _lit(point: Vector2, light: Dictionary, occluders: Array[PackedVector2Array] = []) -> bool:
	return LightExposure.is_lit(point, [light] as Array[Dictionary], occluders)


func test_inside_radius_is_lit() -> void:
	t.ok(_lit(Vector2(50, 0), _light()), "point 50 px from a 100 px light is lit")


func test_outside_radius_is_dark() -> void:
	t.ok(not _lit(Vector2(150, 0), _light()), "point 150 px from a 100 px light is dark")


func test_occluder_blocks_light() -> void:
	var square := PackedVector2Array([Vector2(20, -10), Vector2(30, -10), Vector2(30, 10), Vector2(20, 10)])
	t.ok(not _lit(Vector2(50, 0), _light(), [square] as Array[PackedVector2Array]), "square between point and light blocks it")


func test_outside_cone_is_dark() -> void:
	t.ok(not _lit(Vector2(-50, 0), _light(Vector2.ZERO, 100.0, 0.3)), "point behind a narrow cone is dark")
	t.ok(_lit(Vector2(50, 0), _light(Vector2.ZERO, 100.0, 0.3)), "point inside the cone is lit")


func test_disabled_light_is_dark() -> void:
	t.ok(not _lit(Vector2(50, 0), _light(Vector2.ZERO, 100.0, PI, false)), "disabled light does not light")


func test_point_on_occluder_edge_is_dark() -> void:
	var square := PackedVector2Array([Vector2(50, -10), Vector2(60, -10), Vector2(60, 10), Vector2(50, 10)])
	t.ok(not _lit(Vector2(50, 0), _light(), [square] as Array[PackedVector2Array]), "point on an occluder edge counts as occluded")
