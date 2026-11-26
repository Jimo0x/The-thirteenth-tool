class_name Relic
extends Node2D
## A weapon resting on a stand, or a Gigan on its altar. Touched, it joins the Arsenal. An altar
## holds the first Gigan Ysolde does not own yet; once she owns them all it stays empty.

const PICKUP_RANGE := 14.0
const BOB := 2.0
const GIGAN_ORDER: Array[StringName] = [&"battant", &"corde_longue", &"pelerin", &"glas_juste", &"roulade", &"aube_pale", &"meche", &"riposte", &"sang_bronze", &"empenne", &"poing_bronze", &"cloche_felee"]
const GIGAN_COLOR := Color(1.05, 0.85, 1.35)

## A weapon id, or &"" for a Gigan altar.
@export var weapon := &""

var _gigan := &""
var _time := 0.0
var _label: Label


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		_gigan = _next_gigan(player.arsenal)
		if _taken(player.arsenal):
			set_process(false)
			queue_free()
			return
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.3
	glow.color = Color(0.9, 0.8, 1.0) if weapon == &"" else Color(1.0, 0.85, 0.6)
	glow.energy = 0.5
	add_child(glow)
	_label = Label.new()
	_label.text = Weapons.ALL[weapon].name if weapon != &"" else Gigans.ALL.get(_gigan, {name = "Autel des Gigans"}).name
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(160, 12)
	_label.position = Vector2(-80, -30)
	_label.visible = false
	add_child(_label)


func _next_gigan(arsenal: Arsenal) -> StringName:
	for id in GIGAN_ORDER:
		if id not in arsenal.gigans_owned:
			return id
	return &""


func _taken(arsenal: Arsenal) -> bool:
	return arsenal.levels.has(weapon) if weapon != &"" else _gigan == &""


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var distance := player.global_position.distance_to(global_position)
	_label.visible = distance < PICKUP_RANGE * 4.0
	if distance > PICKUP_RANGE:
		return
	if weapon != &"":
		player.arsenal.give_weapon(weapon)
	else:
		_gigan = _next_gigan(player.arsenal)
		if _gigan == &"":
			return
		player.arsenal.give_gigan(_gigan)
	ImpactFx.spawn(get_parent(), global_position, GIGAN_COLOR if weapon == &"" else Weapons.level_data(weapon, 1).color, 24.0)
	GameFeel.hit_stop(0.08)
	Sound.play(&"pickup" if weapon != &"" else &"gigan")
	queue_free()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.5) * BOB - 4)
	if weapon == &"":
		draw_rect(Rect2(-7, 4, 14, 4), Color(0.35, 0.3, 0.35))
		draw_circle(bob, 4.0, Color(GIGAN_COLOR, 0.35 + 0.15 * sin(_time * 4.0)))
		draw_arc(bob, 3.0, 0.0, TAU, 12, GIGAN_COLOR, 1.5)
		return
	draw_rect(Rect2(-6, 6, 12, 2), Color(0.4, 0.33, 0.28))
	Hud.draw_weapon(self, weapon, bob, Weapons.level_data(weapon, 1).color)
