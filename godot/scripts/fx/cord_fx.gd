class_name CordFx
extends Node2D
## The Lacot in flight: a cord that whips out from the hand to `reach`, wavering, then snaps back.
## Drawn every frame from `extent` (0..1) set by the moveset.

const LINKS := 14
const OUTLINE := Color("#08070b")
const HOOK := Color(1.9, 1.3, 0.6)

var color := Color.WHITE
var reach := 96.0
var thickness := 1.5
## 0 = coiled in the hand, 1 = fully out. The moveset drives it.
var extent := 0.0
## Where the tip is pulled to instead of straight ahead (grapple), in local space.
var target := Vector2.INF
var _time := 0.0


func _ready() -> void:
	z_index = 5


func tip() -> Vector2:
	if target != Vector2.INF:
		return target * extent
	return Vector2(reach * extent, 0.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if extent <= 0.01:
		return
	var end := tip()
	var normal := end.orthogonal().normalized()
	var points := PackedVector2Array()
	for i in LINKS + 1:
		var along := float(i) / LINKS
		# The wave travels down the cord and dies out as it straightens.
		var sway := sin(along * PI) * sin(_time * 40.0 - along * 6.0) * 6.0 * (1.0 - extent * 0.7)
		points.append(end * along + normal * sway)
	draw_polyline(points, OUTLINE, thickness + 2.0)
	draw_polyline(points, color, thickness)
	for i in range(1, LINKS + 1, 2):  # the braid's knots
		draw_circle(points[i], thickness * 0.8, color.lightened(0.25))
	var ahead := (end - points[LINKS - 1]).normalized()
	draw_circle(end, thickness * 2.0 + 1.0, OUTLINE)
	draw_arc(end + ahead * 1.5, thickness * 2.0, ahead.angle() - 2.2, ahead.angle() + 2.2, 8, HOOK, 1.5)
