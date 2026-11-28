class_name GrappleRing
extends Node2D
## A ring of light set in the stone. Dead iron until the Cocher's lantern is Ysolde's; then it
## burns, and her harpoon catches it and hauls her up to it.

const RADIUS := 5.0
const COLOR := Color(1.6, 1.3, 0.8)
const DEAD := Color(0.42, 0.4, 0.42)

var _glow: PointLight2D
var _lit := false


func _ready() -> void:
	add_to_group(&"grapple_ring")
	_glow = PointLight2D.new()
	_glow.texture = Ambience.light_texture()
	_glow.texture_scale = 0.2
	_glow.color = Color(1.0, 0.8, 0.5)
	_glow.energy = 0.6
	add_child(_glow)
	_light()


func _process(_delta: float) -> void:
	_light()


## Burns once the lantern is hers (it can be taken while she stands in the room).
func _light() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var lit := player != null and player.arsenal.has_light()
	_glow.visible = lit
	if lit != _lit:
		_lit = lit
		queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, -RADIUS - 4), Vector2(0, -RADIUS), Color(0.5, 0.45, 0.4), 2.0)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 16, COLOR if _lit else DEAD, 2.0)


## Rings closer than this are the one Ysolde is hanging from: never caught again.
const HELD := 20.0
## A ring a little below still counts (the next one of a row hangs at the same height).
const BELOW := 16.0


## The ring to catch: the nearest one ahead (in `facing`) within `reach` and in plain view, or
## the nearest one behind when there is none ahead. Never the one she is already on.
static func pick(from: Node2D, reach: float, facing: int) -> GrappleRing:
	var ahead: GrappleRing
	var behind: GrappleRing
	var space := from.get_world_2d().direct_space_state
	for ring: GrappleRing in from.get_tree().get_nodes_in_group(&"grapple_ring"):
		var to_ring := ring.global_position - from.global_position
		if to_ring.length() > reach or to_ring.length() < HELD or to_ring.y > BELOW:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from.global_position, ring.global_position, Combat.WORLD)).is_empty():
			continue
		if signf(to_ring.x) == facing or absf(to_ring.x) < 4.0:
			if ahead == null or to_ring.length() < ahead.global_position.distance_to(from.global_position):
				ahead = ring
		elif behind == null or to_ring.length() < behind.global_position.distance_to(from.global_position):
			behind = ring
	return ahead if ahead != null else behind
