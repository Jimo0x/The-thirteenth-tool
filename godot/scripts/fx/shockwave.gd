class_name Shockwave
extends Node2D
## A ring that grows from a point and hits each target once as it sweeps over it.

const LIFETIME := 0.35

var color := Color.WHITE
var max_radius := 70.0
var damage := 10
var mask := Combat.ENEMY
var source_x := 0.0
var effects := {}
var _age := 0.0
var _hit: Array[Node] = []


static func spawn(parent: Node, at: Vector2, tint: Color, radius: float, hit_damage: int, hit_mask: int, hit_effects := {}) -> Shockwave:
	var wave := Shockwave.new()
	wave.color = tint
	wave.max_radius = radius
	wave.damage = hit_damage
	wave.mask = hit_mask
	wave.effects = hit_effects
	wave.material = Combat.additive()
	wave.z_index = 5
	parent.add_child(wave)
	wave.global_position = at
	wave.source_x = at.x
	GameFeel.shake(3.0, 0.2)
	return wave


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	var radius := max_radius * _age / LIFETIME
	for target in Combat.overlapping(self, Rect2(global_position - Vector2(radius, radius), Vector2(radius, radius) * 2.0), mask):
		if target in _hit:
			continue
		_hit.append(target)
		if target is Player:
			target.hurt(damage, source_x, self)
		else:
			Combat.strike(target, damage, source_x, effects)
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	var radius := max_radius * t
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color, 1.0 - t), 3.0 * (1.0 - t) + 1.0)
	draw_arc(Vector2.ZERO, radius * 0.8, 0.0, TAU, 40, Color(color, (1.0 - t) * 0.4), 1.0)
