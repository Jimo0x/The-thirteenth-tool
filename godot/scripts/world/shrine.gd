class_name Shrine
extends Node2D
## A Cierge votif: a stand of candles before a niche. Up lights it: Ysolde heals, her gourd is
## filled, the game is saved, and she wakes here after a death.

signal rested

const RANGE := 18.0
const FLAME := Color(2.1, 1.5, 0.7)
const CANDLES := [Vector2(-6, -6), Vector2(-2, -9), Vector2(2, -11), Vector2(6, -7)]

## Lit when this is where Ysolde wakes up.
var lit := false
var _label: Label
var _glow: PointLight2D
var _time := randf() * TAU


func _ready() -> void:
	_glow = PointLight2D.new()
	_glow.texture = Ambience.light_texture()
	_glow.color = Color(1.0, 0.78, 0.45)
	_glow.texture_scale = 0.55
	_glow.position = Vector2(0, -12)
	add_child(_glow)
	_label = Label.new()
	_label.text = "Haut : se recueillir"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(160, 12)
	_label.position = Vector2(-80, -40)
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	_glow.energy = (1.0 + 0.15 * sin(_time * 9.0)) if lit else 0.25
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_label.visible = player != null and not player.is_dead() and absf(player.global_position.x - global_position.x) < RANGE and absf(player.global_position.y - global_position.y) < 24.0
	if _label.visible and Input.is_action_just_pressed(&"move_up"):
		rest(player)


func rest(player: Player) -> void:
	player.health.hp = player.health.max_hp
	player.second_wind = true
	player.arsenal.refill_flask()
	lit = true
	rested.emit()
	ImpactFx.spawn(get_parent(), global_position + Vector2(0, -10), FLAME, 26.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -28), "Partie sauvegardée", Color(1.6, 1.3, 0.8))
	Sound.play(&"bell", 0.0, -8.0)


func _draw() -> void:
	draw_rect(Rect2(-10, 4, 20, 4), Color(0.3, 0.28, 0.3))
	draw_rect(Rect2(-8, -2, 16, 6), Color(0.22, 0.2, 0.23))
	draw_rect(Rect2(-10, -3, 20, 1), Color(0.45, 0.4, 0.38))
	for i in CANDLES.size():
		var top: Vector2 = CANDLES[i]
		draw_rect(Rect2(top.x - 1, top.y, 2, -2 - top.y), Color(0.86, 0.82, 0.7))
		if not lit:
			draw_rect(Rect2(top.x - 0.5, top.y - 1, 1, 1), Color(0.15, 0.12, 0.1))
			continue
		var sway := sin(_time * 7.0 + i * 1.7) * 0.6
		draw_colored_polygon(PackedVector2Array([top + Vector2(-1.5, 0), top + Vector2(sway, -5), top + Vector2(1.5, 0)]), FLAME)
