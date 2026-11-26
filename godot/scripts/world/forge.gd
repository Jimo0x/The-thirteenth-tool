class_name Forge
extends Node2D
## Fondeur's anvil, still warm. Standing at it, up spends Bronze to raise the drawn weapon one
## level (its look and its techniques change with it).

const RANGE := 22.0
const FIRE := Color(2.2, 0.9, 0.35)

var _label: Label
var _glow: PointLight2D
var _time := 0.0


func _ready() -> void:
	_glow = PointLight2D.new()
	_glow.texture = Ambience.light_texture()
	_glow.color = Color(1.0, 0.55, 0.25)
	_glow.texture_scale = 0.5
	_glow.energy = 1.2
	_glow.position = Vector2(0, -4)
	add_child(_glow)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(200, 24)
	_label.position = Vector2(-100, -44)
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	_glow.energy = 1.1 + 0.2 * sin(_time * 7.0) + randf() * 0.1
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_label.visible = player != null and not player.is_dead() and absf(player.global_position.x - global_position.x) < RANGE and absf(player.global_position.y - global_position.y) < 32.0
	if not _label.visible:
		return
	var arsenal := player.arsenal
	var weapon := arsenal.weapon()
	_label.text = _offer(arsenal, weapon)
	if Input.is_action_just_pressed(&"move_up") and arsenal.upgrade(weapon):
		ImpactFx.spawn(get_parent(), global_position + Vector2(0, -8), Weapons.level_data(weapon, arsenal.level(weapon)).color, 30.0)
		GameFeel.shake(3.0, 0.2)
		Sound.play(&"forge")
		GameFeel.hit_stop(0.1)


func _offer(arsenal: Arsenal, weapon: StringName) -> String:
	var level := arsenal.level(weapon)
	if level >= Weapons.MAX_LEVEL:
		return "%s — niveau max" % Weapons.level_data(weapon, level).title
	var next := Weapons.level_data(weapon, level + 1)
	return "Haut : forger %s\n%d / %d Bronze" % [next.title, arsenal.bronze, arsenal.upgrade_cost(weapon)]


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -2), Vector2(10, -2), Vector2(12, -6), Vector2(-12, -6)]), Color(0.32, 0.3, 0.33))
	draw_rect(Rect2(-5, -2, 10, 6), Color(0.25, 0.23, 0.26))
	draw_rect(Rect2(-8, 4, 16, 4), Color(0.3, 0.27, 0.3))
	draw_rect(Rect2(-12, -6, 24, 1), Color(FIRE, 0.5 + 0.2 * sin(_time * 5.0)))
