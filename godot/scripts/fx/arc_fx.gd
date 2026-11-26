class_name ArcFx
extends Node2D
## A jagged spark between two points, redrawn each frame until it fades.

const LIFETIME := 0.18
const SEGMENTS := 7

var from := Vector2.ZERO
var to := Vector2.ZERO
var color := Color.WHITE
var _age := 0.0


static func spawn(parent: Node, start: Vector2, end: Vector2, tint: Color) -> ArcFx:
	var arc := ArcFx.new()
	arc.from = start
	arc.to = end
	arc.color = tint
	arc.material = Combat.additive()
	arc.z_index = 6
	parent.add_child(arc)
	return arc


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var points := PackedVector2Array([from])
	var normal := (to - from).orthogonal().normalized()
	for i in range(1, SEGMENTS):
		points.append(from.lerp(to, float(i) / SEGMENTS) + normal * randf_range(-6.0, 6.0))
	points.append(to)
	draw_polyline(points, Color(color, 1.0 - _age / LIFETIME), 1.5)
