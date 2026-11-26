class_name ImpactFx
extends Node2D
## Where a blow lands: an expanding ring and a spray of sparks in the weapon's colour.

const LIFETIME := 0.22

var color := Color.WHITE
var size := 10.0
var _age := 0.0


static func spawn(parent: Node, at: Vector2, tint: Color, burst_size := 10.0) -> ImpactFx:
	var impact := ImpactFx.new()
	impact.color = tint
	impact.size = burst_size
	impact.material = Combat.additive()
	impact.z_index = 6
	parent.add_child(impact)
	impact.global_position = at
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 10
	sparks.lifetime = 0.35
	sparks.spread = 180.0
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 140.0
	sparks.gravity = Vector2(0, 200)
	sparks.color = tint
	sparks.color_ramp = Gradient.new()
	sparks.color_ramp.set_color(0, Color.WHITE)
	sparks.color_ramp.set_color(1, Color(1, 1, 1, 0))
	sparks.emitting = true
	impact.add_child(sparks)
	return impact


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME * 2.0:
		queue_free()  # leaves time for the sparks
		return
	queue_redraw()


func _draw() -> void:
	var t := minf(_age / LIFETIME, 1.0)
	if t >= 1.0:
		return
	draw_arc(Vector2.ZERO, size * (0.4 + t), 0.0, TAU, 20, Color(color, 1.0 - t), 2.0 * (1.0 - t) + 0.5)
	draw_circle(Vector2.ZERO, size * 0.35 * (1.0 - t), Color(color, 1.0 - t))
