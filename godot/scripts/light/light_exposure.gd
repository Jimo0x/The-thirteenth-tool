class_name LightExposure
extends RefCounted
## A light is a Dictionary {pos, radius, direction, cone_half_angle, enabled}.

const EDGE_EPSILON := 0.01


static func from_node(light: LightSource) -> Dictionary:
	return {
		pos = light.global_position,
		radius = light.radius,
		direction = light.direction,
		cone_half_angle = light.cone_half_angle,
		enabled = light.enabled,
	}


## Shadow casters plus the room's solid tiles within `reach`: everything that blocks light.
static func occluders(room: Room, reach: Rect2) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for caster: ShadowCaster in room.get_tree().get_nodes_in_group(&"shadow_caster"):
		result.append(caster.global_polygon())
	for rect in room.solid_rects(reach):
		result.append(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]))
	return result


static func is_lit(point: Vector2, lights: Array[Dictionary], occluders: Array[PackedVector2Array]) -> bool:
	for light in lights:
		if reaches(light, point) and not _blocked(point, light.pos, occluders):
			return true
	return false


## Within the radius and, for a cone, within its half-angle; occlusion is not checked.
static func reaches(light: Dictionary, point: Vector2) -> bool:
	if not light.enabled or point.distance_to(light.pos) > light.radius:
		return false
	return light.cone_half_angle >= PI or absf((point - light.pos).angle_to(light.direction)) <= light.cone_half_angle


## A point on an occluder's edge counts as blocked: it errs on the side of darkness.
static func _blocked(from: Vector2, to: Vector2, occluders: Array[PackedVector2Array]) -> bool:
	for polygon in occluders:
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from, to]), polygon).is_empty():
			return true
		if Geometry2D.is_point_in_polygon(from, polygon) or _on_edge(from, polygon):
			return true
	return false


static func _on_edge(point: Vector2, polygon: PackedVector2Array) -> bool:
	for i in polygon.size():
		var closest := Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])
		if closest.distance_to(point) <= EDGE_EPSILON:
			return true
	return false
