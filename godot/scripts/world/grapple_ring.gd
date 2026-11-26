class_name GrappleRing
extends Node2D
## An iron ring set in the stone: the Lacot catches it and hauls Ysolde up to it.

const RADIUS := 5.0
const COLOR := Color(1.6, 1.3, 0.8)


func _ready() -> void:
	add_to_group(&"grapple_ring")
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.2
	glow.color = Color(1.0, 0.8, 0.5)
	glow.energy = 0.6
	add_child(glow)


func _draw() -> void:
	draw_line(Vector2(0, -RADIUS - 4), Vector2(0, -RADIUS), Color(0.5, 0.45, 0.4), 2.0)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 16, COLOR, 2.0)


## The closest ring within `reach` that is not below the wielder and is in plain view.
static func nearest(from: Node2D, reach: float) -> GrappleRing:
	var best: GrappleRing
	var space := from.get_world_2d().direct_space_state
	for ring: GrappleRing in from.get_tree().get_nodes_in_group(&"grapple_ring"):
		var to_ring := ring.global_position - from.global_position
		if to_ring.length() > reach or to_ring.y > 0.0:
			continue
		var blocked := space.intersect_ray(PhysicsRayQueryParameters2D.create(from.global_position, ring.global_position, Combat.WORLD))
		if not blocked.is_empty():
			continue
		if best == null or to_ring.length() < best.global_position.distance_to(from.global_position):
			best = ring
	return best
