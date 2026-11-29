class_name CordFx
extends Node2D
## The harpoon in flight: a barbed iron head on a chain that flies out from the hand to `reach`,
## the chain wavering, then reeled back. Drawn every frame from `extent` (0..1) set by the moveset.

const LINKS := 14
const IRON := Color("#9aa1b4")
const OUTLINE := Color("#08070b")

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
	draw_polyline(points, OUTLINE, thickness + 1.5)
	draw_polyline(points, IRON, thickness)
	for i in range(1, LINKS + 1):  # the links, alternately lit
		draw_circle(points[i], thickness * 0.9, IRON.lightened(0.35) if i % 2 == 0 else IRON)
	# The head: a leaf point with two barbs swept back, its edge catching the light.
	var along := (end - points[LINKS - 1]).normalized()
	var side := along.orthogonal()
	var head := PackedVector2Array([end + along * 6.0, end + side * 2.5, end - along * 2.0 + side * 4.5, end - along * 1.0, end - along * 2.0 - side * 4.5, end - side * 2.5])
	draw_polyline(head + PackedVector2Array([head[0]]), OUTLINE, 1.6)
	draw_colored_polygon(head, Color(0.72, 0.76, 0.86))
	draw_line(end + side * 1.5, end + along * 5.5, Color(color, 1.0).lightened(0.4), 1.0)
