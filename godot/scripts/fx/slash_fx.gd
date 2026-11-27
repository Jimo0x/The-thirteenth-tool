class_name SlashFx
extends Node2D
## A crescent smear left by a swing in the weapon's colour: a soft halo, the smear itself, and a
## white-hot rim along its leading half.

const LIFETIME := 0.2
const STEPS := 14

var radius := 24.0
var width := 8.0
## Angles in radians for a swing to the right; `facing` mirrors it.
var from_angle := -1.2
var to_angle := 1.0
var color := Color.WHITE
var _age := 0.0


static func spawn(parent: Node, at: Vector2, facing: int, arc_radius: float, arc_from: float, arc_to: float, tint: Color, thickness: float) -> SlashFx:
	var slash := SlashFx.new()
	slash.radius = arc_radius
	slash.width = thickness
	slash.from_angle = arc_from
	slash.to_angle = arc_to
	slash.color = tint
	slash.scale.x = facing
	slash.material = Combat.additive()
	slash.z_index = 5
	parent.add_child(slash)
	slash.global_position = at
	return slash


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _age / LIFETIME
	_draw_band(radius + width * 0.5, width * 2.2, Color(color, 0.55), fade)
	_draw_band(radius, width * 1.3, color.lerp(Color(1.6, 1.6, 1.6), 0.4), fade)
	var rim := PackedVector2Array()
	for i in range(STEPS / 2, STEPS + 1):
		rim.append(Vector2.from_angle(lerpf(from_angle, to_angle, float(i) / STEPS)) * radius)
	draw_polyline(rim, Color(1.8, 1.8, 1.8, fade), 1.5)


func _draw_band(band_radius: float, band_width: float, tint: Color, fade: float) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var colors := PackedColorArray()
	for i in STEPS + 1:
		var along := float(i) / STEPS
		var angle := lerpf(from_angle, to_angle, along)
		# Thickest at the leading edge, thin at the tail; it also thins as it fades.
		var thickness := band_width * along * fade
		outer.append(Vector2.from_angle(angle) * band_radius)
		inner.append(Vector2.from_angle(angle) * (band_radius - thickness))
		colors.append(Color(tint, tint.a * along * fade))
	inner.reverse()
	var inner_colors := colors.duplicate()
	inner_colors.reverse()
	draw_polygon(outer + inner, colors + inner_colors)
