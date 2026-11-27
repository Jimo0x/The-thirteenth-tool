class_name Tear
extends Node2D
## A Larme de cierge: a drop of holy wax hidden off the beaten path. Touched, it makes the gourd
## hold one sip more. Each one is found once.

const PICKUP_RANGE := 14.0
const COLOR := Color(1.5, 1.7, 1.0)

## "room_id:x:y", set by Room.
var id := ""
var _time := randf() * TAU


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and id in player.arsenal.tears:
		queue_free()
		return
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.3
	glow.color = Color(0.9, 1.0, 0.7)
	glow.energy = 0.8
	add_child(glow)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead() or player.global_position.distance_to(global_position) > PICKUP_RANGE:
		return
	player.arsenal.add_tear(id)
	ImpactFx.spawn(get_parent(), global_position, COLOR, 26.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -18), "Larme de cierge : la gourde s'agrandit", COLOR)
	GameFeel.hit_stop(0.08)
	Sound.play(&"gigan")
	queue_free()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.2) * 2.0 - 2.0)
	draw_colored_polygon(PackedVector2Array([bob + Vector2(0, -6), bob + Vector2(3, 0), bob + Vector2(0, 3), bob + Vector2(-3, 0)]), Color(COLOR, 0.85))
	draw_circle(bob + Vector2(-1, -1), 1.0, Color(2.0, 2.0, 1.8))
