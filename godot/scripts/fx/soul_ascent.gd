class_name SoulAscent
extends Node2D
## A delivered Redite's soul: a pale wisp leaves the body, a hole of white light opens high above,
## the wisp climbs to it, swaying, and the light closes behind it.

const HEIGHT := 150.0
const OPEN := 0.5
const CLIMB := 1.6
const CLOSE := 0.5
const HOLE := 16.0
const SOUL := Color(1.6, 1.7, 2.2)
const LIGHT := Color(2.2, 2.2, 2.0)

var _age := 0.0
var _trail: Array[Vector2] = []


static func release(parent: Node, at: Vector2) -> void:
	var soul := SoulAscent.new()
	soul.z_index = 6
	soul.material = Combat.additive()
	parent.add_child(soul)
	soul.global_position = at


func _process(delta: float) -> void:
	_age += delta
	if _age >= OPEN + CLIMB + CLOSE:
		queue_free()
		return
	_trail.push_front(_soul_at())
	if _trail.size() > 14:
		_trail.pop_back()
	queue_redraw()


## Where the wisp is now, from the body (origin) to the hole, swaying less as it nears the light.
func _soul_at() -> Vector2:
	var climb := clampf((_age - OPEN * 0.5) / CLIMB, 0.0, 1.0)
	var rise := climb * climb * (3.0 - 2.0 * climb)
	return Vector2(sin(_age * 6.0) * 7.0 * (1.0 - rise), -HEIGHT * rise)


func _draw() -> void:
	var opening := clampf(_age / OPEN, 0.0, 1.0) * clampf((OPEN + CLIMB + CLOSE - _age) / CLOSE, 0.0, 1.0)
	var hole := Vector2(0, -HEIGHT)
	# Rays fanning out from the hole, slowly turning.
	for i in 10:
		var angle := i * TAU / 10.0 + _age * 0.4
		draw_line(hole, hole + Vector2.from_angle(angle) * HOLE * 2.6 * opening, Color(LIGHT, 0.18 * opening), 2.0)
	for ring in [2.2, 1.6, 1.0]:
		draw_circle(hole, HOLE * ring * 0.5 * opening, Color(LIGHT, 0.22 * opening / ring))
	draw_circle(hole, HOLE * 0.5 * opening, Color(LIGHT, 0.95 * opening))
	if _age > OPEN + CLIMB:
		return
	for i in _trail.size():
		draw_circle(_trail[i], 3.0 * (1.0 - float(i) / _trail.size()), Color(SOUL, 0.5 * (1.0 - float(i) / _trail.size())))
	draw_circle(_soul_at(), 3.5, SOUL)
