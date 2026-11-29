class_name BossRemains
extends Node2D
## What is left of a boss once it falls. Freshly killed, it drops to the floor below (or the
## platform under it) and stays there stunned for good, a little darkened, swaying: the Ange's
## wings droop against her back. On the body is the part Ysolde takes for her own (PARTS). Up
## beside it, she kneels and tears it off — blood spurts and pools — the body bursts apart and is
## gone, and the part flies to her and settles where she wears it; its power is hers, told by her
## words and a card. Left untaken, the body waits there, after a rest or a death too (see Room). While one of these bosses still stands,
## the Beffroi stays sealed (see RoomExit).

const FINAL_ROOM := "res://scenes/rooms/beffroi_01.tscn"
## Per boss: `scale`, its size in its last form; `strip_pale`,
## its pale pixels (the Ange's wings) are left off the carcass, drawn folded by the part instead;
## `anchor`, where the part sits on the upright body (fractions of its drawn pixels, the strips
## facing left); `wear`, where it settles on Ysolde (from her feet, facing right); `where`, where it
## waits. In the order the way up meets them.
const PARTS := {
	&"cocher": {where = "au fond du Marais d'Aubin, sous la trappe des Douves", ability = Arsenal.ABILITY_LIGHT, boss = "le Cocher", look = &"lantern", verb = "prendre sa lanterne",
		scale = 0.9, strip_pale = false, anchor = Vector2(0.2, 0.55), wear = Vector2(5, -12),
		title = "Lumière", origin = "La lanterne du Cocher",
		help = "Les anneaux de lumière répondent à la lanterne : le harpon s'y accroche.",
		line = "Il menait les noyés jusqu'à la barque avec ça. Sa flamme brûle encore. Elle me montrera le chemin."},
	&"hell_beast": {where = "au bout des Cryptes, dans la chapelle", ability = Arsenal.ABILITY_ELAN, boss = "la Bête de Cierge", look = &"horn", verb = "arracher sa corne",
		scale = 1.2, strip_pale = false, anchor = Vector2(0.15, 0.2), wear = Vector2(7, -20),
		title = "Élan", origin = "La corne de la Bête",
		help = "En l'air, Roulade : Ysolde fonce droit devant et brise les murs fêlés.",
		line = "Elle a enfoncé trois portes de l'église avec ça. À moi d'enfoncer les siennes."},
	&"nightmare": {where = "au bout de la Ville basse", ability = Arsenal.ABILITY_CLAWS, boss = "la Jument de Minuit", look = &"claws", verb = "arracher ses fers",
		scale = 1.2, strip_pale = false, anchor = Vector2(0.2, 0.95), wear = Vector2(0, -2),
		title = "Griffes", origin = "Les fers à crampons de la Jument",
		help = "Saute contre un mur : Ysolde s'y agrippe, puis bondit de l'un à l'autre.",
		line = "Des fers à crampons. C'est comme ça qu'elle courait sur les toits, cette nuit-là."},
	&"bailli": {where = "au Tribunal du Château", ability = Arsenal.ABILITY_HEAVY_FALL, boss = "le Bailli", look = &"ball", verb = "prendre son boulet",
		scale = 1.25, strip_pale = false, anchor = Vector2(0.85, 0.85), wear = Vector2(-6, -4),
		title = "Chute lourde", origin = "Le boulet du Bailli",
		help = "En l'air, Bas + Roulade : Ysolde tombe comme une pierre et brise les dalles fêlées.",
		line = "Le boulet des condamnés. Il le traînait pour peser plus lourd que la ville. Il pèsera pour moi."},
	&"angel": {where = "dans la rosace de la Nef", ability = Arsenal.ABILITY_WINGS, boss = "l'Ange du Vitrail", look = &"wings", verb = "arracher ses ailes",
		scale = 1.05, strip_pale = true, anchor = Vector2(0.5, 0.3), wear = Vector2(-4, -22),
		title = "Double saut", origin = "Les ailes de l'Ange",
		help = "Saute une seconde fois en plein air.",
		line = "Du verre et des plumes. Ça déchire en entrant… mais ça porte."},
}
const REACH := 30.0
const DROP := 0.35
## Stunned for good, like a boss on its knees (Boss._kneel): leaning, sagging, swaying.
const STUN_TILT := 0.2
const STUN_SAG := 0.85
const SWAY := 0.03
const SAG_TIME := 0.25
const BURST := 0.25
const WALK := 0.35
const KNEEL := 0.5
const PULL := 0.35
const FLIGHT := 0.45
const WORN := 1.2
const FADE := 1.5
const GLOW := Color(2.2, 1.8, 1.0)
const DEAD := Color(0.68, 0.62, 0.68)
const BLOOD := Color(0.55, 0.02, 0.05)
const POOL := Vector2(18, 3)

var boss_id: StringName
## Freshly killed it falls and collapses; met again later it already lies there.
var collapsing := false
## The boss's facing when it died: its body falls the same way round.
var flipped := false
var _part: Dictionary
var _player: Player
## The body turns about its feet: the live frame, then the carcass it fades into.
var _pose := Node2D.new()
var _body := Sprite2D.new()
var _carcass := Sprite2D.new()
var _piece := Node2D.new()
var _prompt := Label.new()
## Physics frames left to find the floor: a room's tiles take a frame or two to be solid.
var _floor_tries := 10
var _lying := false
## How the body stands once stunned: its lean, and where the pose sits to rest it on the floor.
var _turn := 0.0
var _rest := Vector2.ZERO
var _taking := false
var _pool := 0.0
var _pool_x := 0.0
var _time := 0.0


## Lays `id`'s remains under `parent` at `at` (in its space); they settle on the floor below.
static func lay(parent: Node2D, id: StringName, at: Vector2, fresh := false, facing_flipped := false) -> BossRemains:
	var remains := BossRemains.new()
	remains.boss_id = id
	remains.collapsing = fresh
	remains.flipped = facing_flipped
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
	_build_body()
	_prompt.text = Lang.t("Haut : %s" % _part.verb)
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-40, -48)
	_prompt.modulate = Color(1.6, 1.3, 0.8)
	_prompt.visible = false
	add_child(_prompt)


## The live frame standing on the pose's origin (its feet), the carcass laid over it, the part at
## its anchor. The strips face left: a boss that died facing right is mirrored.
func _build_body() -> void:
	var script: GDScript = load("res://scripts/enemies/%s.gd" % boss_id)
	var frame := SpriteSheet.build(script.ANIMS, script.BODY_HEIGHT).get_frame_texture(script.ANIMS[0].name, 0) as AtlasTexture
	var region := frame.get_image()
	var carcass := _carcass_image(region)
	# The carcass is what lies on the floor: rest its own pixels there (the Ange's, wingless).
	var used := Rect2(carcass.get_used_rect())
	# The frame carries a wide transparent margin: stand the pixels actually drawn on the feet.
	var drawn := Rect2(used.position + frame.margin.position - frame.get_size() / 2.0, used.size)
	if flipped:
		drawn.position.x = -drawn.end.x
	_body.texture = frame
	_body.flip_h = flipped
	_body.position = Vector2(-drawn.get_center().x, -drawn.end.y)
	_carcass.texture = ImageTexture.create_from_image(carcass)
	_carcass.flip_h = flipped
	var region_middle := frame.margin.position + region.get_size() / 2.0 - frame.get_size() / 2.0
	_carcass.position = _body.position + Vector2(-region_middle.x if flipped else region_middle.x, region_middle.y)
	_carcass.modulate = DEAD
	var anchor: Vector2 = _part.anchor
	_piece.position = _body.position + drawn.position + drawn.size * Vector2(1.0 - anchor.x if flipped else anchor.x, anchor.y)
	_piece.draw.connect(_draw_piece)
	_pose.scale = Vector2.ONE * float(_part.scale)
	_pose.add_child(_body)
	_pose.add_child(_carcass)
	_pose.add_child(_piece)
	add_child(_pose)
	_turn = STUN_TILT * (-1.0 if flipped else 1.0)
	var stunned := Transform2D(_turn, _sagged(), 0.0, Vector2.ZERO)
	var standing := stunned * Rect2(_body.position + drawn.position, drawn.size)
	_rest = Vector2(0.0, 1.0 - standing.end.y)
	_pool_x = (_rest + stunned * _piece.position).x
	if collapsing:
		_carcass.modulate.a = 0.0
		return
	_body.visible = false
	_lie_down()


func _sagged() -> Vector2:
	return Vector2(1.0, STUN_SAG) * float(_part.scale)


## The Ange's wings are its pale pixels: left off the carcass, they lie folded on her back instead.
func _carcass_image(region: Image) -> Image:
	if not _part.strip_pale:
		return region
	var stripped := region.duplicate() as Image
	for y in stripped.get_height():
		for x in stripped.get_width():
			var pixel := stripped.get_pixel(x, y)
			if pixel.a > 0.0 and pixel.s < 0.35 and pixel.v > 0.5:
				stripped.set_pixel(x, y, Color(0, 0, 0, 0))
	return stripped


func _lie_down() -> void:
	_lying = true
	_pose.rotation = _turn
	_pose.scale = _sagged()
	_pose.position = _rest


func _physics_process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_piece):  # once worn, the part is hers and gone from here
		_piece.queue_redraw()
	queue_redraw()
	if _floor_tries > 0:
		_find_floor()
	if _lying and not _taking:
		_pose.rotation = _turn + SWAY * sin(_time * 3.0)
	if _taking or not _lying or _player == null:
		return
	var near := global_position.distance_to(_player.global_position) < REACH and not _player.is_dead()
	_prompt.visible = near
	if near and Input.is_action_just_pressed(&"move_up") and not get_tree().paused:
		take()


## Down to the floor or the platform under the body; a fresh kill then collapses there.
func _find_floor() -> void:
	_floor_tries -= 1
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -8), global_position + Vector2(0, 400), Combat.WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		if _floor_tries > 0:
			return
		push_error("BossRemains %s: no floor under %s; the body lies where the boss fell." % [boss_id, global_position])
		hit = {position = global_position}
	_floor_tries = 0
	var fall := create_tween()
	if hit.position.y - global_position.y > 2.0:
		fall.tween_property(self, "global_position:y", hit.position.y, DROP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if not collapsing:
		return
	fall.tween_callback(_hit_the_floor)
	fall.tween_property(_pose, "rotation", _turn, SAG_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(_pose, "scale", _sagged(), SAG_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(_pose, "position", _rest, SAG_TIME)
	fall.parallel().tween_property(_carcass, "modulate:a", 1.0, SAG_TIME)
	fall.parallel().tween_property(_body, "modulate:a", 0.0, SAG_TIME)
	fall.tween_callback(func() -> void:
		_lying = true
		_body.visible = false)


func _hit_the_floor() -> void:
	GameFeel.shake(5.0, 0.3)
	Sound.play(&"slam", 0.1, -4.0)
	for x in [-14.0, 0.0, 14.0]:
		Dust.spawn(get_parent(), global_position + Vector2(_pool_x + x, 0), &"land")


## She walks up, kneels, tears the part off — blood spurts — and it flies to her and settles
## where she wears it.
func take() -> void:
	_taking = true
	_prompt.visible = false
	_player.set_physics_process(false)
	var side := 1.0 if _player.global_position.x >= global_position.x + _pool_x else -1.0
	_player.stand_facing(global_position.x + _pool_x, &"run")
	var scene := create_tween()
	scene.tween_property(_player, "global_position:x", global_position.x + _pool_x + side * 16.0, WALK).set_trans(Tween.TRANS_SINE)
	scene.tween_callback(func() -> void: _player.stand_facing(global_position.x + _pool_x, &"crouch"))
	scene.tween_interval(KNEEL)
	# She pulls: the body is dragged a little after the part before it gives.
	scene.tween_property(_pose, "position:x", _pose.position.x + side * 3.0, PULL).set_trans(Tween.TRANS_SINE)
	scene.parallel().tween_property(_player, "global_position:x", global_position.x + _pool_x + side * 20.0, PULL).set_trans(Tween.TRANS_SINE)
	scene.tween_callback(_tear)
	scene.tween_interval(BURST)
	scene.tween_callback(_burst)
	scene.tween_interval(FLIGHT + 0.1 - BURST)
	scene.tween_callback(_put_on)
	scene.tween_interval(WORN)
	scene.tween_callback(_receive)
	scene.tween_property(self, "_pool", 0.0, FADE)
	scene.tween_callback(queue_free)


func _tear() -> void:
	GameFeel.shake(6.0, 0.35)
	GameFeel.hit_stop(0.12)
	Sound.play(&"enemy_die", 0.0, -2.0)
	Sound.play(&"slam", 0.1, -8.0)
	_player.stand_facing(global_position.x + _pool_x)
	var wound := _piece.global_position
	_spurt(wound, 48, 0.9, 150.0)
	_spurt(wound, 14, 1.6, 70.0)  # it keeps welling up a moment after
	create_tween().tween_property(self, "_pool", 1.0, 1.4).set_ease(Tween.EASE_OUT)
	# The part leaves the body for the world: it flies to her, upright, at its own size.
	var at := _piece.global_position
	_pose.remove_child(_piece)
	get_parent().add_child(_piece)
	_piece.global_position = at
	_piece.rotation = _pose.rotation
	_piece.scale = _pose.scale
	_piece.z_index = z_index + 2
	var flight := _piece.create_tween()
	flight.tween_method(_fly.bind(at), 0.0, 1.0, FLIGHT).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	flight.parallel().tween_property(_piece, "rotation", 0.0, FLIGHT)
	flight.parallel().tween_property(_piece, "scale", Vector2.ONE * 0.8, FLIGHT)


## Torn open, the body bursts apart and is gone.
func _burst() -> void:
	var middle := _pose.to_global(_body.position)
	ImpactFx.spawn(get_parent(), middle, Color(1.6, 0.4, 0.4), 44.0)
	Shockwave.spawn(get_parent(), middle, Color(1.4, 0.5, 0.5), 60.0, 0, 0)
	GameFeel.shake(8.0, 0.4)
	GameFeel.hit_stop(0.1)
	Sound.play(&"slam", 0.0)
	Sound.play(&"enemy_die", 0.1)
	_spurt(middle, 30, 0.8, 190.0)
	var shards := CPUParticles2D.new()
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.amount = 40
	shards.lifetime = 0.9
	shards.spread = 180.0
	shards.initial_velocity_min = 60.0
	shards.initial_velocity_max = 200.0
	shards.gravity = Vector2(0, 380)
	shards.scale_amount_min = 1.5
	shards.scale_amount_max = 3.5
	shards.color = DEAD.darkened(0.5)
	shards.z_index = z_index + 3
	get_parent().add_child(shards)
	shards.global_position = middle
	shards.emitting = true
	shards.finished.connect(shards.queue_free)
	_pose.visible = false


func _fly(progress: float, from: Vector2) -> void:
	var to := _worn_at()
	_piece.global_position = from.lerp(to, progress) + Vector2(0, -18.0 * sin(progress * PI))


func _worn_at() -> Vector2:
	var wear: Vector2 = _part.wear
	return _player.global_position + Vector2(wear.x * _player.motor.facing, wear.y)


func _spurt(at: Vector2, amount: int, lifetime: float, speed: float) -> void:
	var blood := CPUParticles2D.new()
	blood.one_shot = true
	blood.explosiveness = 0.85
	blood.amount = amount
	blood.lifetime = lifetime
	blood.direction = Vector2.UP
	blood.spread = 50.0
	blood.initial_velocity_min = speed * 0.4
	blood.initial_velocity_max = speed
	blood.gravity = Vector2(0, 420)
	blood.scale_amount_min = 1.0
	blood.scale_amount_max = 2.5
	blood.color = BLOOD
	blood.z_index = z_index + 3
	get_parent().add_child(blood)
	blood.global_position = at
	blood.emitting = true
	blood.finished.connect(blood.queue_free)


## On her: the part settles with a flash — the wings open behind her once.
func _put_on() -> void:
	_piece.reparent(_player)
	_piece.position = _player.to_local(_worn_at())
	ImpactFx.spawn(_player.get_parent(), _worn_at(), GLOW, 26.0)
	Sound.play(&"bell", 0.0, -6.0)
	GameFeel.shake(3.0, 0.2)
	if _part.look == &"wings":
		_piece.visible = false
		WingsFx.spawn(_player)
	var fade := _piece.create_tween()
	fade.tween_interval(WORN * 0.6)
	fade.tween_property(_piece, "modulate:a", 0.0, WORN * 0.4)
	fade.tween_callback(_piece.queue_free)


func _receive() -> void:
	_player.arsenal.collect(_part.ability)
	Shockwave.spawn(_player.get_parent(), _player.global_position + Vector2(0, -16), GLOW, 40.0, 0, 0)
	_player.set_physics_process(true)
	var host: Node = get_parent()
	while host != null and not host is Game:
		host = host.get_parent()
	ZoneCard.strike(host if host != null else get_tree().root, {hour = _part.title, name = _part.origin, line = _part.help})
	SpeechBox.say(get_tree(), BossIntro.YSOLDE, _part.line)


## The pool of blood under the wound.
func _draw() -> void:
	if _pool <= 0.0:
		return
	var points := PackedVector2Array()
	for i in 16:
		var angle := i * TAU / 16.0
		points.append(Vector2(_pool_x, 1.0) + Vector2(cos(angle) * POOL.x * _pool, sin(angle) * POOL.y * _pool))
	draw_colored_polygon(points, Color(BLOOD, 0.85 * minf(1.0, _pool * 2.0)))


## The part, drawn upright about its own origin; it glows while it waits to be taken.
func _draw_piece() -> void:
	var glow := 0.6 + 0.4 * sin(_time * 4.0) if not _taking else 0.4
	_piece.draw_circle(Vector2.ZERO, 8.0, Color(GLOW, 0.1 * glow))
	match _part.look:
		&"lantern":
			_piece.draw_line(Vector2(0, -8), Vector2(0, -5), Color("#2a2018"), 1.0)
			_piece.draw_rect(Rect2(-3, -5, 6, 8), Color("#2a2018"), false, 1.0)
			_piece.draw_circle(Vector2(0, -1), 2.0, Color(2.4, 1.8, 0.8))
		&"horn":
			_piece.draw_colored_polygon(PackedVector2Array([Vector2(-3, 3), Vector2(3, 3), Vector2(4, -2), Vector2(1, -7), Vector2(-1, -2)]), Color(1.4, 1.25, 1.0))
			_piece.draw_line(Vector2(-3, 3), Vector2(3, 3), BLOOD, 1.5)  # torn from the skull
		&"claws":
			_piece.draw_arc(Vector2(0, 0), 4.0, PI, TAU, 8, Color(0.75, 0.75, 0.85), 1.5)
			for x in [-4.0, 0.0, 4.0]:
				_piece.draw_line(Vector2(x, 0), Vector2(x, 3), Color(1.2, 1.2, 1.4), 1.0)
		&"ball":
			_piece.draw_line(Vector2(0, -8), Vector2(0, -3), Color(0.8, 0.82, 0.9), 1.0)
			_piece.draw_circle(Vector2(0, 1), 5.0, Color("#2c2c34"))
			_piece.draw_circle(Vector2(-1.5, -0.5), 1.5, Color("#6a6a78"))
		&"wings":
			# Folded against her back: two long bundles of pale feathers.
			for side in [-1.0, 1.0]:
				var root := Vector2(side * 2.0, 0)
				_piece.draw_colored_polygon(PackedVector2Array([root, root + Vector2(side * 6, 4), root + Vector2(side * 4, 22), root + Vector2(side * 1, 18)]), Color(1.25, 1.2, 1.4))
				for i in 4:
					_piece.draw_line(root + Vector2(side * 1.5, 3 + i * 4), root + Vector2(side * 5.0, 6 + i * 4), Color(0.85, 0.8, 1.0), 1.0)
