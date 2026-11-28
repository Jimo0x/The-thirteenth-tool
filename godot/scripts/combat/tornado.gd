class_name Tornado
extends Node2D
## The Jument's wind: a whirling column that runs along the floor, turning back at walls. It drags
## Ysolde towards its heart; caught in it, she is hurt and thrown up.

const DAMAGE := 14
const CORE := Vector2(26, 70)
const PULL_REACH := 110.0
const PULL_SPEED := 70.0
const THROW := Vector2(160, -320)
const COLOR := Color(0.85, 0.95, 1.15)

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
	# Rings of wind stacked up the column, wider at the top, each spinning on its own.
	for i in 9:
		var along := i / 8.0
		var y := -along * CORE.y
		var width := lerpf(5.0, CORE.x * 0.9, along)
		var spin := _age * (9.0 + i) + i * 1.3
		var sway := sin(_age * 5.0 + along * 3.0) * 4.0 * along
		var a := Color(COLOR, (0.25 + 0.45 * along) * fade)
		draw_arc(Vector2(sway, y), width, spin, spin + PI * 1.2, 14, a, 2.0)
		draw_arc(Vector2(sway, y), width * 0.6, -spin, -spin + PI * 0.9, 10, Color(COLOR, 0.6 * fade), 1.0)
	for i in 6:  # leaves and grit caught in it
		var t := fmod(_age * 1.5 + i / 6.0, 1.0)
		var angle := _age * 12.0 + i * 2.0
		draw_rect(Rect2(Vector2(cos(angle) * lerpf(6.0, 22.0, t), -t * CORE.y), Vector2(2, 2)), Color(0.55, 0.5, 0.42, fade))
	draw_line(Vector2(-14, 0), Vector2(14, 0), Color(COLOR, 0.4 * fade), 2.0)
