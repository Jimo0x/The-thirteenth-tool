class_name GravityWell
extends Node2D
## A small black star: it drags the Redites around it into its heart, then collapses in a ring
## that hits and stuns. Without a core it reads as the harpoon's chain whirling (Chaîne tourbillon).

const PULL_SPEED := 200.0
const STUN := 1.2

var radius := 70.0
var damage := 10
var tint := Color.WHITE
var duration := 0.7
var core := true
var _time := 0.0


static func spawn(parent: Node, at: Vector2, well_radius: float, well_damage: int, well_tint: Color, well_duration := 0.7, with_core := true) -> GravityWell:
	var well := GravityWell.new()
	well.radius = well_radius
	well.damage = well_damage
	well.tint = well_tint
	well.duration = well_duration
	well.core = with_core
	well.global_position = at
	parent.add_child(well)
	return well


func _ready() -> void:
	z_index = 4
	material = Combat.additive()
	for enemy: Enemy in get_tree().get_nodes_in_group(&"enemy"):
		if not enemy.is_dead() and enemy.global_position.distance_to(global_position) <= radius:
			enemy.yank_to(global_position, PULL_SPEED)
	Sound.play(&"gigan", 0.0, -2.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time < duration:
		return
	Shockwave.spawn(get_parent(), global_position, tint, radius * 0.6, damage, Combat.ENEMY, {stun = STUN})
	GameFeel.shake(4.0, 0.2)
	Sound.play(&"slam", 0.0, -2.0)
	queue_free()


func _draw() -> void:
	var grow := minf(_time / 0.15, 1.0)
	var collapse := 1.0 - maxf(0.0, (_time - duration * 0.7) / (duration * 0.3))
	var ring := radius * 0.35 * grow * collapse
	if core:
		draw_circle(Vector2.ZERO, ring * 0.5, Color(0.0, 0.0, 0.0, 0.9))
	for i in 3:
		var start := _time * (9.0 + i * 3.0) + i * TAU / 3.0
		draw_arc(Vector2.ZERO, ring * (0.7 + i * 0.25) + (0.0 if core else radius * 0.4), start, start + 2.2, 16, Color(tint, 0.8 - i * 0.2), 1.5)
	# Streaks falling inwards.
	for i in 8:
		var angle := i * TAU / 8.0 + _time * 2.0
		var along := fmod(_time * 3.0 + i * 0.37, 1.0)
		var outer := radius * (1.0 - along)
		draw_line(Vector2.from_angle(angle) * outer, Vector2.from_angle(angle) * maxf(outer - 10.0, ring * 0.5), Color(tint, 0.5 * along), 1.0)
