class_name BronzeCoin
extends Node2D
## A shard of bell bronze dropped by a Redite: pops out, falls, then flies to Ysolde when she is
## close and adds to her Bronze.

const VALUE := 1
const GRAVITY := 600.0
const MAGNET_RANGE := 96.0
const MAGNET_SPEED := 260.0
const PICKUP_RANGE := 10.0
const COLOR := Color(2.0, 1.3, 0.55)
const SETTLE_TIME := 0.35

var velocity := Vector2.ZERO
var _age := 0.0
var _resting := false


static func scatter(parent: Node, at: Vector2, count: int) -> void:
	for i in count:
		var coin := BronzeCoin.new()
		coin.velocity = Vector2(randf_range(-80, 80), randf_range(-220, -120))
		coin.material = Combat.additive()
		coin.z_index = 3
		parent.add_child(coin)
		coin.global_position = at


func _physics_process(delta: float) -> void:
	_age += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and not player.is_dead() and _age > SETTLE_TIME:
		var to_player := player.global_position - global_position
		if to_player.length() <= PICKUP_RANGE:
			player.arsenal.bronze += VALUE
			Sound.play(&"coin", 0.15, -10.0)
			player.arsenal.changed.emit()
			queue_free()
			return
		if to_player.length() <= MAGNET_RANGE * (3.0 if player.arsenal.wears(&"aimant") else 1.0):
			global_position += to_player.normalized() * MAGNET_SPEED * delta
			queue_redraw()
			return
	if _resting:
		queue_redraw()
		return
	velocity.y += GRAVITY * delta
	var from := global_position
	var to := from + velocity * delta
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to + Vector2(0, 2), Combat.WORLD))
	if floor_hit.is_empty():
		global_position = to
	else:
		global_position = floor_hit.position - Vector2(0, 2)
		_resting = true
	queue_redraw()


func _draw() -> void:
	var glint := 0.6 + 0.4 * sin(_age * 9.0 + get_instance_id())
	draw_colored_polygon(PackedVector2Array([Vector2(0, -3), Vector2(2, 0), Vector2(0, 3), Vector2(-2, 0)]), Color(COLOR, glint))
