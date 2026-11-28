class_name Veuve
extends Node2D
## The Veuve, the great bell, hanging at the top of the belfry with the crack Ysolde rang into
## her. While the Prieur Ailé stands she only sways; once he is down, Up beside her offers the
## endings (Ending).

const RANGE := 56.0
const BRONZE := Color("#8a5a24")
const BRONZE_LIGHT := Color("#d9a441")
const SIZE := 30.0

var _time := 0.0
var _prompt := Label.new()


func _ready() -> void:
	_prompt.text = "Haut : la Veuve"
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-34, SIZE * 2.2)
	_prompt.modulate = Color(2.0, 1.6, 0.9)
	_prompt.visible = false
	add_child(_prompt)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and not player.is_dead() and _keeper_down() \
		and absf(player.global_position.x - global_position.x) <= RANGE and player.global_position.y > global_position.y
	_prompt.visible = near
	if near and Input.is_action_just_pressed(&"move_up") and not get_tree().paused:
		Ending.offer(get_tree().current_scene, player.arsenal)


## Every boss in her chamber is down.
func _keeper_down() -> bool:
	return get_parent().find_children("*", "Boss", true, false).all(func(boss: Boss) -> bool: return boss.is_dead())


func _draw() -> void:
	draw_bell(self, Vector2.ZERO, SIZE, _time)


## The Veuve hung from `at` (her yoke), `size` px to the shoulder: also drawn by the Cinematic.
static func draw_bell(canvas: CanvasItem, at: Vector2, size: float, time: float) -> void:
	var sway := sin(time * 0.9) * 0.05
	canvas.draw_set_transform(at, sway)
	canvas.draw_line(Vector2(0, -size), Vector2.ZERO, Color("#2a1a10"), 3.0)  # the yoke
	var bell := PackedVector2Array()
	for point in [Vector2(-0.35, 0.1), Vector2(0.35, 0.1), Vector2(0.5, 0.5), Vector2(0.58, 1.2), Vector2(0.85, 1.6), Vector2(-0.85, 1.6), Vector2(-0.58, 1.2), Vector2(-0.5, 0.5)]:
		bell.append(point * size)
	canvas.draw_colored_polygon(bell, BRONZE)
	canvas.draw_polyline(bell + PackedVector2Array([bell[0]]), Color("#2a1a10"), 1.5)
	canvas.draw_line(Vector2(-0.45, 0.4) * size, Vector2(-0.55, 1.4) * size, Color(BRONZE_LIGHT, 0.7), 2.0)  # shine
	canvas.draw_line(Vector2(-0.8, 1.45) * size, Vector2(0.8, 1.45) * size, Color(BRONZE_LIGHT, 0.5), 1.0)  # the lip
	# The crack, from the lip up towards the shoulder, glowing like a vein.
	var crack := PackedVector2Array([Vector2(0.3, 1.6), Vector2(0.22, 1.3), Vector2(0.3, 1.05), Vector2(0.18, 0.75), Vector2(0.24, 0.5)])
	for i in crack.size():
		crack[i] *= size
	canvas.draw_polyline(crack, Color(2.4, 1.4, 0.5, 0.7 + 0.3 * sin(time * 2.0)), 1.2)
	canvas.draw_circle(Vector2(0, 1.75) * size, 3.0, Color("#2a1a10"))  # the clapper
	canvas.draw_set_transform(Vector2.ZERO)
