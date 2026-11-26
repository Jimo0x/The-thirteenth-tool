class_name WingsFx
extends Node2D
## Two pale wings of light that open behind Ysolde's shoulders on a double jump, beat once
## downward and fade, shedding a few feathers.

const LIFETIME := 0.42
const FEATHERS := 7
const LENGTH := 36.0
const COLOR := Color(1.15, 1.05, 0.88)
const SHOULDER := Vector2(0, -8)

var _age := 0.0


static func spawn(on: Node2D) -> WingsFx:
	var wings := WingsFx.new()
	wings.material = Combat.additive()
	wings.z_index = -1
	on.add_child(wings)
	wings.add_child(_shed())
	return wings


static func _shed() -> CPUParticles2D:
	var feathers := CPUParticles2D.new()
	feathers.one_shot = true
	feathers.explosiveness = 0.9
	feathers.amount = 8
	feathers.lifetime = 0.9
	feathers.position = SHOULDER
	feathers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	feathers.emission_rect_extents = Vector2(16, 4)
	feathers.direction = Vector2.DOWN
	feathers.spread = 60.0
	feathers.gravity = Vector2(0, 40)
	feathers.initial_velocity_min = 10.0
	feathers.initial_velocity_max = 30.0
	feathers.angular_velocity_min = -180.0
	feathers.angular_velocity_max = 180.0
	feathers.scale_amount_min = 1.0
	feathers.scale_amount_max = 2.0
	feathers.color = Color(COLOR, 0.8)
	feathers.color_ramp = Gradient.new()
	feathers.color_ramp.set_color(1, Color(1, 1, 1, 0))
	feathers.emitting = true
	return feathers


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME + 0.9:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _age >= LIFETIME:
		return
	var t := _age / LIFETIME
	# Opens fast, then the beat sweeps the wings down while they fade.
	var spread := minf(t * 4.0, 1.0)
	var beat := smoothstep(0.25, 1.0, t) * 0.9
	var alpha := 1.0 - smoothstep(0.5, 1.0, t)
	for side in [-1.0, 1.0]:
		for i in FEATHERS:
			var f := float(i) / (FEATHERS - 1)
			var angle := lerpf(-1.15, 0.45, f) * spread - (1.0 - spread) * 1.3 + beat
			var direction := Vector2.from_angle(angle) * Vector2(side, 1.0)  # 0 rad points out to the side
			var length := LENGTH * lerpf(1.0, 0.4, f) * (0.4 + 0.6 * spread)
			var base := SHOULDER + Vector2(side * 2.0, 0)
			var tip := base + direction * length
			var width := direction.orthogonal() * lerpf(5.0, 3.0, f)
			var feather := PackedVector2Array([base, base + direction * length * 0.45 + width, tip, base + direction * length * 0.45 - width])
			draw_colored_polygon(feather, Color(COLOR, alpha * lerpf(0.5, 0.3, f)))
			draw_line(base, tip, Color(COLOR, alpha * 0.8), 1.0)
