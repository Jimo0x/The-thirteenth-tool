class_name BossRemains
extends Node2D
## What is left of a boss once it falls: its body on the floor and, on it, the part Ysolde takes
## for her own (PARTS). Up beside it, she kneels and tears the part off; its power is hers, told
## by her words and a card. Left untaken, it waits there, after a rest or a death too (see Room).
## While one of these bosses still stands, the Beffroi stays sealed (see RoomExit).

const FINAL_ROOM := "res://scenes/rooms/beffroi_01.tscn"
const PARTS := {
	&"cocher": {ability = Arsenal.ABILITY_LIGHT, boss = "le Cocher", look = &"lantern", verb = "prendre sa lanterne", fallen = PI / 2.0,
		title = "Lumière", origin = "La lanterne du Cocher",
		help = "Les anneaux de lumière répondent à la lanterne : le harpon s'y accroche.",
		line = "Il menait les noyés jusqu'à la barque avec ça. Sa flamme brûle encore. Elle me montrera le chemin."},
	&"hell_beast": {ability = Arsenal.ABILITY_ELAN, boss = "la Bête de Cierge", look = &"horn", verb = "arracher sa corne", fallen = 0.35,
		title = "Élan", origin = "La corne de la Bête",
		help = "En l'air, Roulade : Ysolde fonce droit devant et brise les murs fêlés.",
		line = "Elle a enfoncé trois portes de l'église avec ça. À moi d'enfoncer les siennes."},
	&"nightmare": {ability = Arsenal.ABILITY_CLAWS, boss = "la Jument de Minuit", look = &"claws", verb = "arracher ses fers", fallen = 0.35,
		title = "Griffes", origin = "Les fers à crampons de la Jument",
		help = "Saute contre un mur : Ysolde s'y agrippe, puis bondit de l'un à l'autre.",
		line = "Des fers à crampons. C'est comme ça qu'elle courait sur les toits, cette nuit-là."},
	&"angel": {ability = Arsenal.ABILITY_WINGS, boss = "l'Ange du Vitrail", look = &"wings", verb = "arracher ses ailes", fallen = PI / 2.0,
		title = "Double saut", origin = "Les ailes de l'Ange",
		help = "Saute une seconde fois en plein air.",
		line = "Du verre et des plumes. Ça déchire en entrant… mais ça porte."},
}
const REACH := 30.0
const WALK := 0.35
const KNEEL := 0.5
const FLIGHT := 0.5
const FADE := 1.0
const GLOW := Color(2.2, 1.8, 1.0)
const DEAD := Color(0.8, 0.72, 0.78)

var boss_id: StringName
var _part: Dictionary
var _player: Player
var _body := Sprite2D.new()
var _prompt := Label.new()
## Physics frames left to find the floor: a room's tiles take a frame or two to be solid.
var _floor_tries := 10
var _taking := false
## Where the part sits on the body; 0..1 while it flies to her, then 2 once it is hers.
var _part_at := Vector2.ZERO
var _flight := 0.0
var _time := 0.0


## Lays `id`'s remains under `parent` at `at` (in its space); they fall to the floor below.
static func lay(parent: Node2D, id: StringName, at: Vector2) -> BossRemains:
	var remains := BossRemains.new()
	remains.boss_id = id
	remains.position = at
	parent.add_child(remains)
	return remains


## Names of the bosses who keep the Beffroi sealed: those with a part, still standing.
static func guardians_left(arsenal: Arsenal) -> Array[String]:
	var left: Array[String] = []
	for id: StringName in PARTS:
		if "boss:%s" % id not in arsenal.found:
			left.append(PARTS[id].boss)
	return left


func _ready() -> void:
	_part = PARTS[boss_id]
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null and _part.ability in _player.arsenal.found:
		queue_free()
		return
	z_index = Room.DECO_Z + 1
	_lay_body()
	_prompt.text = "Haut : %s" % _part.verb
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-40, -48)
	_prompt.modulate = Color(1.6, 1.3, 0.8)
	_prompt.visible = false
	add_child(_prompt)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


## The boss's first frame, darkened, fallen over and resting on the floor line (y = 0).
func _lay_body() -> void:
	var script: GDScript = load("res://scripts/enemies/%s.gd" % boss_id)
	var frames := SpriteSheet.build(script.ANIMS, script.BODY_HEIGHT)
	_body.texture = frames.get_frame_texture(script.ANIMS[0].name, 0)
	_body.rotation = _part.fallen
	_body.modulate = DEAD
	add_child(_body)
	# The frame carries a wide transparent margin: rest the pixels actually drawn on the floor.
	var drawn := Rect2(_body.texture.get_image().get_used_rect())
	drawn.position += (_body.texture as AtlasTexture).margin.position - _body.texture.get_size() / 2.0
	var turned := Transform2D(_body.rotation, Vector2.ZERO) * drawn
	_body.position = Vector2(-turned.get_center().x, 2.0 - turned.end.y)
	_part_at = Vector2(0, 2.0 - turned.size.y / 2.0)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _floor_tries > 0:
		_fall_to_floor()
	if _taking or _player == null:
		return
	var near := global_position.distance_to(_player.global_position) < REACH and not _player.is_dead()
	_prompt.visible = near
	if near and Input.is_action_just_pressed(&"move_up") and not get_tree().paused:
		_take()


## A boss that died in the air (the Ange) drops to the floor under it.
func _fall_to_floor() -> void:
	_floor_tries -= 1
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -8), global_position + Vector2(0, 400), Combat.WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		if _floor_tries > 0:
			return
		push_error("BossRemains %s: no floor under %s; they stay where the boss fell." % [boss_id, global_position])
		return
	_floor_tries = 0
	if hit.position.y - global_position.y > 2.0:
		create_tween().tween_property(self, "global_position:y", hit.position.y, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## She walks up, kneels, tears the part off; it flies to her and the power is hers.
func _take() -> void:
	_taking = true
	_prompt.visible = false
	_player.set_physics_process(false)
	var side := 1.0 if _player.global_position.x >= global_position.x else -1.0
	_player.stand_facing(global_position.x, &"run")
	var scene := create_tween()
	scene.tween_property(_player, "global_position:x", global_position.x + side * 18.0, WALK).set_trans(Tween.TRANS_SINE)
	scene.tween_callback(func() -> void: _player.stand_facing(global_position.x, &"crouch"))
	scene.tween_interval(KNEEL)
	scene.tween_callback(_tear)
	scene.tween_property(self, "_flight", 1.0, FLIGHT).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	scene.tween_callback(_receive)
	scene.tween_property(_body, "modulate:a", 0.0, FADE)
	scene.tween_callback(queue_free)


func _tear() -> void:
	GameFeel.shake(5.0, 0.3)
	GameFeel.hit_stop(0.1)
	Sound.play(&"slam", 0.1, -4.0)
	ImpactFx.spawn(get_parent(), to_global(_part_at), GLOW, 22.0)
	var jolt := create_tween()
	jolt.tween_property(_body, "position:x", 3.0, 0.05)
	jolt.tween_property(_body, "position:x", 0.0, 0.15)
	_player.stand_facing(global_position.x)


func _receive() -> void:
	_flight = 2.0
	_player.arsenal.collect(_part.ability)
	ImpactFx.spawn(get_parent(), _player.global_position + Vector2(0, -16), GLOW, 30.0)
	Shockwave.spawn(get_parent(), _player.global_position + Vector2(0, -16), GLOW, 40.0, 0, 0)
	Sound.play(&"bell", 0.0, -6.0)
	_player.set_physics_process(true)
	var host: Node = get_parent()
	while host != null and not host is Game:
		host = host.get_parent()
	ZoneCard.strike(host if host != null else get_tree().root, {hour = _part.title, name = _part.origin, line = _part.help})
	SpeechBox.say(get_tree(), BossIntro.YSOLDE, _part.line)


## The part, glowing on the body, then on its way to her chest.
func _draw() -> void:
	if _flight > 1.0:
		return
	var at := _part_at
	if _flight > 0.0:
		at = _part_at.lerp(to_local(_player.global_position + Vector2(0, -16)), _flight)
	var pulse := 0.6 + 0.4 * sin(_time * 4.0)
	draw_circle(at, 9.0, Color(GLOW, 0.12 * pulse))
	draw_circle(at, 5.0, Color(GLOW, 0.2 * pulse))
	match _part.look:
		&"lantern":
			draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 8)), Color("#3a2c1e"), false, 1.0)
			draw_line(at + Vector2(0, -4), at + Vector2(0, -7), Color("#3a2c1e"), 1.0)
			draw_circle(at, 2.0, Color(2.4, 1.8, 0.8))
		&"horn":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 3), at + Vector2(3, 3), at + Vector2(5, -3), at + Vector2(2, -7)]), Color(1.5, 1.3, 1.0))
		&"claws":
			for i in 3:
				var x := -3.0 + i * 3.0
				draw_polyline(PackedVector2Array([at + Vector2(x, 3), at + Vector2(x, -2), at + Vector2(x + 2, -5)]), Color(1.4, 1.4, 1.6), 1.0)
		&"wings":
			for side in [-1.0, 1.0]:
				for i in 3:
					draw_line(at, at + Vector2(side * (6.0 + i * 2.0), -6.0 + i * 3.0), Color(1.8, 1.9, 2.2), 1.0)
