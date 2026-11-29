class_name BlackStar
extends Node2D
## The Bailli's verdict made weight: a black star opens where he points, grows for `grow`
## seconds, then drags Ysolde towards its heart for as long as it lasts; touching its heart hurts.
## It ends by collapsing into a ring that strikes whatever is still near.

const PULL_REACH := 150.0
const PULL_SPEED := 85.0
const HEART := 14.0
const DAMAGE := 14
const COLLAPSE_RING := 56.0
const COLLAPSE_DAMAGE := 12
const VOID := Color("#07040c")
const RIM := Color(1.3, 0.8, 2.4)
const DUST := Color("#b9a7e0")

var grow := 0.6
var lasts := 3.0
var _age := 0.0
var _hit_cooldown := 0.0


static func open(parent: Node, at: Vector2, grow_for: float, lasting: float) -> BlackStar:
	var well := BlackStar.new()
	well.grow = grow_for
	well.lasts = lasting
	well.z_index = 4
	parent.add_child(well)
	well.global_position = at
	Sound.play(&"wings", 0.2, -2.0)
	return well


func _physics_process(delta: float) -> void:
	_age += delta
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	queue_redraw()
	if _age >= grow + lasts:
		Shockwave.spawn(get_parent(), global_position, RIM, COLLAPSE_RING, COLLAPSE_DAMAGE, Combat.PLAYER)
		GameFeel.shake(4.0, 0.25)
		Sound.play(&"slam", 0.1, -2.0)
		queue_free()
		return
	if _age < grow:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var to_heart := global_position - player.global_position
	if to_heart.length() < PULL_REACH:
		var drag := to_heart.normalized() * minf(PULL_SPEED * delta, to_heart.length())
		if not player.test_move(player.global_transform, drag):
			player.global_position += drag
	if _hit_cooldown <= 0.0 and to_heart.length() < HEART + 6.0:
		_hit_cooldown = 0.8
		player.hurt(DAMAGE, global_position.x, self)


func _draw() -> void:
	var size := clampf(_age / grow, 0.0, 1.0) * clampf((grow + lasts - _age) / 0.3, 0.0, 1.0)
	# Dust and grit drawn in, spiralling down into it.
	for i in 12:
		var t := fmod(_age * 0.7 + i / 12.0, 1.0)
		var angle := i * 2.4 - t * 5.0
		var reach := lerpf(PULL_REACH * 0.7, HEART, t) * size
		draw_rect(Rect2(Vector2.from_angle(angle) * reach, Vector2(1.5, 1.5)), Color(DUST, t * 0.9))
	# The ring of light it bends round itself, flattened, turning.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	for i in 3:
		var spin := _age * (3.0 + i) + i * 2.0
		draw_arc(Vector2.ZERO, (HEART + 8.0 + i * 5.0) * size, spin, spin + PI * 1.3, 24, Color(RIM, 0.75 - i * 0.2), 2.0)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2.ZERO, (HEART + 2.0) * size, Color(RIM, 0.5))
	draw_circle(Vector2.ZERO, HEART * size, VOID)
