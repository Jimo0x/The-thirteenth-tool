class_name Tornado
extends Node2D
## The Jument's wind, black with the night she runs in: a whirling column that runs along the floor, turning back at walls. It drags
## Ysolde towards its heart; caught in it, she is hurt and thrown up.

const DAMAGE := 14
const CORE := Vector2(26, 70)
const PULL_REACH := 110.0
const PULL_SPEED := 70.0
const THROW := Vector2(160, -320)
## Wind and night: a dark funnel, pale streaks wrapping round it.
const NIGHT := Color("#140c1e")
const DUSK := Color("#4b3470")
const STREAK := Color("#c9bdf0")
const DUST := Color("#3a3340")
const GRIT := Color("#8a7a60")
const SLICES := 16
## How flat each band of it looks: it is seen from the side.
const FLAT := 0.3

var speed := 120.0
var life := 4.0
var _age := 0.0
var _hit_cooldown := 0.0


## `feet` on the floor; `direction` -1 or 1.
static func spawn(parent: Node, feet: Vector2, direction: float, run_speed: float, lasts: float) -> Tornado:
	var tornado := Tornado.new()
	tornado.speed = run_speed * signf(direction)
	tornado.life = lasts
	tornado.z_index = 4
	parent.add_child(tornado)
	tornado.global_position = feet
	Sound.play(&"wings", 0.2, -2.0)
	return tornado


func _physics_process(delta: float) -> void:
	_age += delta
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	queue_redraw()
	if _age >= life:
		queue_free()
		return
	var step := Vector2(speed * delta, 0)
	var ahead := global_position + Vector2(signf(speed) * CORE.x / 2.0, -CORE.y / 2.0)
	var space := get_world_2d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(ahead, ahead + step, Combat.WORLD)).is_empty():
		speed = -speed  # the wall turns it back
	else:
		global_position += step
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var to_heart := global_position + Vector2(0, -CORE.y / 2.0) - player.global_position
	if absf(to_heart.x) < PULL_REACH and absf(to_heart.y) < CORE.y:
		var drag := Vector2(signf(to_heart.x) * minf(PULL_SPEED * delta, absf(to_heart.x)), 0)
		if not player.test_move(player.global_transform, drag):
			player.global_position += drag
	if _hit_cooldown <= 0.0 and absf(to_heart.x) < CORE.x / 2.0 and absf(to_heart.y) < CORE.y / 2.0:
		_hit_cooldown = 0.8
		player.hurt(DAMAGE, global_position.x, self)
		player.launch(Vector2(signf(speed) * THROW.x, THROW.y))


func _draw() -> void:
	var fade := clampf(minf(_age / 0.3, (life - _age) / 0.4), 0.0, 1.0)
	# The dust it tears up from the cobbles, rolling out at its foot.
	for i in 6:
		var puff := fmod(_age * 1.3 + i / 6.0, 1.0)
		var x := (i - 2.5) * 8.0 + sin(_age * 3.0 + i) * 3.0
		draw_circle(Vector2(x * (1.0 + puff * 0.6), -3.0 - puff * 7.0), 5.0 + puff * 6.0, Color(DUST, (1.0 - puff) * 0.7 * fade))
	# The funnel: dark bands of night wound up the column, narrow at its foot, flaring at the top,
	# each swaying a beat behind the one below. Pale streaks wrap round its front.
	for i in SLICES:
		var along := i / float(SLICES - 1)
		var centre := _centre(along)
		var width := _width(along)
		var spin := _age * (11.0 - along * 5.0) + i * 0.8
		draw_set_transform(centre, 0.0, Vector2(1.0, FLAT))
		draw_circle(Vector2.ZERO, width, Color(NIGHT.lerp(DUSK, along), (0.45 + 0.3 * along) * fade))
		draw_arc(Vector2.ZERO, width, 0.0, TAU, 20, Color(DUSK.lightened(0.2), 0.5 * fade), 1.0)
		draw_arc(Vector2.ZERO, width * 0.9, spin, spin + 1.5, 10, Color(STREAK, 0.85 * fade), 2.0)
		draw_arc(Vector2.ZERO, width * 0.55, -spin * 1.3, -spin * 1.3 + 1.0, 8, Color(STREAK, 0.45 * fade), 1.0)
	draw_set_transform(Vector2.ZERO)
	# Its black heart, twisting.
	var heart := PackedVector2Array()
	for i in SLICES:
		heart.append(_centre(i / float(SLICES - 1)))
	draw_polyline(heart, Color(NIGHT.darkened(0.6), 0.9 * fade), 3.0)
	# Grit and leaves whirled round it: in front of it bright, behind it dimmed.
	for i in 9:
		var along := fmod(_age * 0.8 + i / 9.0, 1.0)
		var angle := _age * 9.0 + i * 2.3
		var at := _centre(along) + Vector2(cos(angle) * _width(along), sin(angle) * _width(along) * FLAT)
		draw_rect(Rect2(at, Vector2(2, 2)), Color(GRIT if sin(angle) > 0.0 else GRIT.darkened(0.6), fade))
	# Violet sparks flung off its crown.
	for i in 4:
		var t := fmod(_age * 2.0 + i / 4.0, 1.0)
		var crown := _centre(1.0) + Vector2(cos(i * 1.9 + _age * 4.0) * (_width(1.0) + t * 10.0), -t * 8.0)
		draw_circle(crown, 1.2, Color(STREAK, (1.0 - t) * fade))


## The middle of the column `along` its height (0 at the floor, 1 at the top).
func _centre(along: float) -> Vector2:
	return Vector2(sin(_age * 4.0 + along * 3.0) * 6.0 * along, -along * CORE.y)


func _width(along: float) -> float:
	return 4.0 + pow(along, 1.5) * CORE.x * 0.85
