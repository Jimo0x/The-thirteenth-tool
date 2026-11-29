class_name Relic
extends Node2D
## A weapon resting on a stand, or a Gigan on its altar. Touched, it joins the Arsenal. An altar
## holds the first Gigan Ysolde does not own yet, once: emptied, it stays empty for good (kept in
## Arsenal.found as its `id`), so no Gigan turns up again where one was already taken.

const PICKUP_RANGE := 14.0
const BOB := 2.0
const GIGAN_COLOR := Color(1.05, 0.85, 1.35)

## A weapon id, or &"" for a Gigan altar.
@export var weapon := &""
## "altar:room_id:x:y" for a Gigan altar, set by Room.
var id := ""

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
	_label.text = Lang.t(_name())
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(160, 12)
	_label.position = Vector2(-80, -30)
	_label.visible = false
	add_child(_label)


func _name() -> String:
	return Weapons.ALL[weapon].name if weapon != &"" else Gigans.ALL.get(_gigan, {name = "Autel des Gigans"}).name


func _next_gigan(arsenal: Arsenal) -> StringName:
	for id: StringName in Gigans.ALL:
		if id not in arsenal.gigans_owned:
			return id
	return &""


func _taken(arsenal: Arsenal) -> bool:
	return arsenal.levels.has(weapon) if weapon != &"" else (_gigan == &"" or id in arsenal.found)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var distance := player.global_position.distance_to(global_position)
	_label.visible = distance < PICKUP_RANGE * 4.0
	var sealed := weapon != &"" and not player.arsenal.unlocked(weapon)
	_label.text = Lang.t("Scellé · niveau %d" % Weapons.ALL[weapon].unlock if sealed else _name())
	if distance > PICKUP_RANGE or sealed:
		return
	if weapon != &"":
		player.arsenal.give_weapon(weapon)
	else:
		_gigan = player.arsenal.give_next_gigan()
		if _gigan == &"":
			return
		player.arsenal.found.append(id)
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
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var sealed := player != null and not player.arsenal.unlocked(weapon)
	Hud.draw_weapon(self, weapon, Vector2(0, -4) if sealed else bob, Color(0.5, 0.45, 0.5) if sealed else Weapons.level_data(weapon, 1).color)
	if sealed:  # two chains crossed over it, and a lock
		for side in [-1.0, 1.0]:
			draw_line(Vector2(-9 * side, -12), Vector2(9 * side, 4), Color(0.55, 0.5, 0.45), 1.5)
		draw_rect(Rect2(-2.5, -5, 5, 4), Color(0.75, 0.6, 0.3))
		draw_arc(Vector2(0, -5), 2.0, PI, TAU, 6, Color(0.75, 0.6, 0.3), 1.0)
