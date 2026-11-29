class_name Projectile
extends Node2D
## Anything thrown or shot: arrows of the bow, fireballs of the Redites. It flies, hits the first
## target on its mask (or a wall), and can be parried back by the player.

const MAX_LIFETIME := 3.0
const TRAIL_POINTS := 8
const REFLECT_SPEEDUP := 1.4

enum Look { ARROW, FIREBALL, BLADE, STONE }

var velocity := Vector2.ZERO
var gravity := 0.0
var damage := 10
var mask := Combat.ENEMY
var color := Color.WHITE
var look := Look.ARROW
var radius := 3.0
## Targets it can pass through before stopping.
var pierce := 0
var effects := {}
## The Player who loosed it, told of each enemy it strikes (riposte, chain).
var shooter: Player
## Bursts into a shockwave of this radius where it stops (0 = no burst).
var blast_radius := 0.0
## A soul or a shadow that follows its prey, turning towards it at `seek_turn` radians a second.
var seek: Node2D
var seek_turn := 0.0
var _age := 0.0
var _hit: Array[Node] = []
var _trail := PackedVector2Array()


static func shoot(parent: Node, at: Vector2, shot_velocity: Vector2, shot_damage: int, shot_mask: int, tint: Color, shot_look := Look.ARROW) -> Projectile:
	var shot := Projectile.new()
	shot.velocity = shot_velocity
	shot.damage = shot_damage
	shot.mask = shot_mask
	shot.color = tint
	shot.look = shot_look
	if shot_look == Look.STONE:  # a stone does not glow
		shot.z_index = 4
		parent.add_child(shot)
		shot.global_position = at
		return shot
	shot.material = Combat.additive()
	shot.z_index = 4
	parent.add_child(shot)
	shot.global_position = at
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.35 if shot_look == Look.FIREBALL else 0.2
	glow.color = tint.clamp()
	glow.energy = 0.8
	shot.add_child(glow)
	return shot


## Sent back by a parry: it now flies at the Redites.
func reflect() -> void:
	velocity = -velocity * REFLECT_SPEEDUP
	mask = Combat.ENEMY
	color = Color(1.4, 2.0, 2.4)
	damage *= 2
	seek = null
	_hit.clear()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= MAX_LIFETIME:
		queue_free()
		return
	velocity.y += gravity * delta
	if is_instance_valid(seek):
		var wanted := (seek.global_position - global_position).angle()
		velocity = velocity.rotated(clampf(angle_difference(velocity.angle(), wanted), -seek_turn * delta, seek_turn * delta))
	var from := global_position
	var to := from + velocity * delta
	var space := get_world_2d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, Combat.WORLD))
	if not wall.is_empty():
		to = wall.position
	global_position = to
	_trail.append(to)
	if _trail.size() > TRAIL_POINTS:
		_trail.remove_at(0)
	for target in Combat.overlapping(self, Rect2(to - Vector2(radius, radius), Vector2(radius, radius) * 2.0), mask):
		if target in _hit or not is_inside_tree():
			continue
		_hit.append(target)
		if target is Player:
			target.hurt(damage, to.x - velocity.x, self)
			if mask == Combat.ENEMY:
				return  # parried: it turned around and flies on
		else:
			if Combat.strike(target, damage, to.x - signf(velocity.x), effects) and shooter != null and is_instance_valid(shooter):
				shooter.landed_hit(target)
		if _hit.size() > pierce:
			_stop()
			return
	if not wall.is_empty():
		_stop()
		return
	rotation = velocity.angle()
	queue_redraw()


func _stop() -> void:
	ImpactFx.spawn(get_parent(), global_position, color, 8.0 if look == Look.ARROW else 12.0)
	if blast_radius > 0.0:
		Shockwave.spawn(get_parent(), global_position, color, blast_radius, damage, mask, effects)
	queue_free()


func _draw() -> void:
	# Drawn in local space, pointing along +x (the node turns with its velocity).
	var to_local_trail := PackedVector2Array()
	for point in _trail:
		to_local_trail.append(to_local(point))
	if to_local_trail.size() >= 2 and mask != Combat.PLAYER:  # only hers streak; theirs fly bare
		draw_polyline(to_local_trail, Color(color, 0.35), radius)
	match look:
		Look.ARROW:
			draw_line(Vector2(-12, 0), Vector2(2, 0), color, 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(5, 0), Vector2(0, -2.5), Vector2(0, 2.5)]), color)
			draw_line(Vector2(-12, 0), Vector2(-15, -2), Color(color, 0.7), 1.0)
			draw_line(Vector2(-12, 0), Vector2(-15, 2), Color(color, 0.7), 1.0)
		Look.FIREBALL:
			draw_circle(Vector2.ZERO, radius + 2.0, Color(color, 0.35))
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2(1, 0), radius * 0.5, Color(2.5, 2.3, 1.8))
		Look.STONE:
			var rock := PackedVector2Array([Vector2(-4, -2), Vector2(-1, -4), Vector2(3, -3), Vector2(4, 1), Vector2(1, 4), Vector2(-3, 3)])
			draw_colored_polygon(rock, Color("#6e6676"))
			draw_polyline(rock + PackedVector2Array([rock[0]]), Color("#08070b"), 1.0)
			draw_line(Vector2(-2, -2), Vector2(1, -3), Color("#a9a2b3"), 1.0)
		Look.BLADE:
			draw_arc(Vector2(-6, 0), 12.0, -1.1, 1.1, 12, color, 3.0)
			draw_arc(Vector2(-8, 0), 12.0, -0.9, 0.9, 12, Color(color, 0.4), 2.0)
