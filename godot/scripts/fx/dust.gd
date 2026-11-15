class_name Dust
extends CPUParticles2D
## A one-shot puff of dark dust kicked up by the player's feet; frees itself once settled.

const COLOR := Color("#1b1726")
## kind: [amount, direction, spread in degrees, speed, lifetime]
const KINDS := {
	&"land": [10, Vector2.UP, 80.0, 40.0, 0.4],
	&"run": [3, Vector2.UP, 40.0, 18.0, 0.3],
	&"jump": [6, Vector2.DOWN, 70.0, 30.0, 0.3],
	&"dash": [8, Vector2.UP, 25.0, 35.0, 0.35],
}


static func spawn(parent: Node, at: Vector2, kind: StringName) -> Dust:
	if not KINDS.has(kind):
		push_error("Unknown dust kind '%s'; use one of %s." % [kind, KINDS.keys()])
		return null
	var settings: Array = KINDS[kind]
	var dust := Dust.new()
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.amount = settings[0]
	dust.direction = settings[1]
	dust.spread = settings[2]
	dust.initial_velocity_min = settings[3] * 0.5
	dust.initial_velocity_max = settings[3]
	dust.lifetime = settings[4]
	dust.gravity = Vector2(0, 60)
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.0
	dust.color_ramp = Gradient.new()
	dust.color_ramp.set_color(0, COLOR)
	dust.color_ramp.set_color(1, Color(COLOR, 0.0))
	dust.finished.connect(dust.queue_free)
	parent.add_child(dust)
	dust.global_position = at
	dust.emitting = true
	return dust
