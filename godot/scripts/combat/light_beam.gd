class_name LightBeam
extends Node2D
## A ray from `from`: a thin flickering line marks it for `warning` seconds, then it burns at full
## width for `burn` seconds, sweeping from `angle_from` to `angle_to`. The Ange's light and the
## Prieur's shadow (`dark`: drawn in black with a violet edge instead of light).

const DAMAGE := 16

var length := 300.0
var width := 10.0
var warning := 0.8
var burn := 0.5
var angle_from := 0.0
var angle_to := 0.0
var tint := Color(2.4, 2.1, 1.3)
var dark := false
var _age := 0.0
var _hit := false


static func fire(parent: Node, from: Vector2, sweep_from: float, sweep_to: float, beam_length: float, warn_for: float, burn_for: float, color: Color, is_dark := false) -> LightBeam:
	var beam := LightBeam.new()
	beam.angle_from = sweep_from
	beam.angle_to = sweep_to
	beam.length = beam_length
	beam.warning = warn_for
	beam.burn = burn_for
	beam.tint = color
	beam.dark = is_dark
	beam.z_index = 5
	if not is_dark:
		beam.material = Combat.additive()
	parent.add_child(beam)
	beam.global_position = from
	return beam


func _physics_process(delta: float) -> void:
	var was_warning := _age < warning
	_age += delta
	queue_redraw()
	if _age >= warning + burn:
		queue_free()
		return
	if _age < warning:
		return
	if was_warning:
		GameFeel.shake(2.0, 0.15)
		Sound.play(&"fire" if dark else &"gigan", 0.2, -4.0)
	if _hit:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var tip := global_position + Vector2.from_angle(_angle()) * length
	var nearest := Geometry2D.get_closest_point_to_segment(player.global_position, global_position, tip)
	if nearest.distance_to(player.global_position) < width / 2.0 + 8.0:
		_hit = true
		player.hurt(DAMAGE, global_position.x, self)


func _angle() -> float:
	return lerpf(angle_from, angle_to, clampf((_age - warning) / burn, 0.0, 1.0)) if burn > 0.0 else angle_to


func _draw() -> void:
	var tip := Vector2.from_angle(_angle()) * length
	if _age < warning:
		var flicker := 0.4 + 0.4 * sin(_age * 40.0)
		draw_line(Vector2.ZERO, tip, Color(tint, flicker), 1.0)
		draw_circle(Vector2.ZERO, 3.0 + 3.0 * _age / warning, Color(tint, 0.6))
		return
	var fade := clampf((warning + burn - _age) / 0.15, 0.0, 1.0)
	if dark:
		draw_line(Vector2.ZERO, tip, Color(tint, 0.9 * fade), width + 4.0)
		draw_line(Vector2.ZERO, tip, Color(0.02, 0.0, 0.05, fade), width)
		draw_line(Vector2.ZERO, tip, Color(tint.lightened(0.3), fade), 1.0)
		return
	draw_line(Vector2.ZERO, tip, Color(tint, 0.35 * fade), width * 1.8)
	draw_line(Vector2.ZERO, tip, Color(tint, 0.9 * fade), width)
	draw_line(Vector2.ZERO, tip, Color(2.5, 2.5, 2.5, fade), width * 0.35)
