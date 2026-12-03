class_name Boss
extends Enemy
## A boss fights in `phases` phases. At each share of its life it falls to its knees, deaf to blows,
## then rises changed — bigger, another colour, an aura — with a ring that throws Ysolde back,
## and fights on with more attacks. Subclasses write `_fight` and `_fight_velocity` and read
## `phase`; `PHASE_LOOKS` holds their colour and aura per phase.
## Pressed too hard (a few blows in a row), or now and then from the second phase on, a boss raises
## its guard: a ring of light, and blows glance off it, throwing Ysolde back. A guard-breaking blow
## (the axe's chop, the sword's leaping finisher, a slam) shatters it and leaves the boss dazed,
## stars over its head, open to harder blows.

signal defeated
signal evolved(phase: int)
## At one of its shares of life, it falls to its knees.
signal knelt

const KNEEL_TIME := 1.5
const RISE_RING := 70.0
const RISE_DAMAGE := 10
## Blows landed within PRESSURE_WINDOW of each other that make it raise its guard.
const PRESSURE_HITS := 3
const PRESSURE_WINDOW := 1.2
## Per phase: how long the guard holds, and the chance a blow is parried out of nowhere.
const GUARD_TIME := [1.2, 1.6, 2.0]
const PARRY_CHANCE := [0.0, 0.1, 0.2]
const GUARD_COOLDOWN := 2.0
const GUARD_SHATTER_STUN := 2.5
const DAZED_DAMAGE := 1.3
const PARRY_PUSH := Vector2(180.0, -80.0)
const GUARD_COLOR := Color(1.6, 1.4, 0.9)

## Every boss of the night fights in three phases.
@export_range(1, 3) var phases := 3
## Past the first two bosses of the night, a boss keeps to no cycle: it draws its next attack at
## random, never the same twice running.
@export var random_patterns := false
## 1..phases.
var phase := 1
var _attacks_played := 0
var _last_attack := &""
var _kneel_left := 0.0
var _aura: CPUParticles2D
var _guard_left := 0.0
var _guard_cooldown := 0.0
var _dazed_left := 0.0
var _pressure := 0
var _pressure_left := 0.0
var _guard_fx: Node2D
var _time := 0.0


## The house look: every boss is painted from soot to candle wax, through the one colour its
## story gives it. Keyed by bestiary id; the cards that meet and strike it take the same colour.
const SOOT := Color("#2e1f2a")
const WAX := Color("#f3e2b8")
const SIGNATURES := {
	&"cocher": Color("#c8862a"),  # the lantern that came too late
	&"hell_beast": Color("#b8452a"),  # the chapel candles burning
	&"nightmare": Color("#3a5aa0"),  # midnight, the bolted stable
	&"bailli": Color("#9a2230"),  # the seal on the order
	&"angel": Color("#2f9a96"),  # the stained glass
	&"prieur": Color("#7a4a9e"),  # the vestment, and the stolen Nail
	&"clown": Color("#b0365e"),  # the greasepaint
}


func _ready() -> void:
	super()
	add_to_group(&"boss")
	_sprite.material.set_shader_parameter(&"paint", 1.0)
	_sprite.material.set_shader_parameter(&"shadow", SOOT)
	_sprite.material.set_shader_parameter(&"mid", signature())
	_sprite.material.set_shader_parameter(&"light", WAX)
	_aura = CPUParticles2D.new()
	_aura.emitting = false
	_aura.amount = 14
	_aura.lifetime = 0.9
	_aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_aura.emission_rect_extents = Vector2(18, 20)
	_aura.direction = Vector2.UP
	_aura.spread = 25.0
	_aura.gravity = Vector2(0, -40)
	_aura.initial_velocity_min = 8.0
	_aura.initial_velocity_max = 24.0
	_aura.scale_amount_min = 1.0
	_aura.scale_amount_max = 1.5
	_aura.color_ramp = Gradient.new()
	_aura.color_ramp.set_color(1, Color(1, 1, 1, 0))
	_aura.material = Combat.additive()
	add_child(_aura)
	_guard_fx = Node2D.new()
	_guard_fx.z_index = 3
	_guard_fx.draw.connect(_draw_guard)
	add_child(_guard_fx)


func signature() -> Color:
	return SIGNATURES.get(bestiary_id(), Color("#c9934a"))


func title() -> String:
	return ""


func epithet() -> String:
	return ""


## What it says as it falls, struck under its name by BossFall.
func last_words() -> String:
	return ""


## [speaker, text] lines said the first time Ysolde meets it (see BossIntro).
func intro_lines() -> Array:
	return []


## Per phase (index 0..2): {tint, scale, aura (Color or null)}.
func phase_looks() -> Array:
	return [{tint = Color.WHITE, scale = 1.0, aura = null}, {tint = Color.WHITE, scale = 1.0, aura = null}, {tint = Color.WHITE, scale = 1.0, aura = null}]


## Its theme for the current phase, named after it: hell_beast.ogg, then hell_beast_2, hell_beast_3.
func music_track() -> StringName:
	return bestiary_id() if phase == 1 else StringName("%s_%d" % [bestiary_id(), phase])


func kneeling() -> bool:
	return _kneel_left > 0.0


func guarding() -> bool:
	return _guard_left > 0.0


func dazed() -> bool:
	return _dazed_left > 0.0


## Called by Combat.strike before a blow lands: true when the guard turns it aside.
func blocks(effects: Dictionary, from_x: float) -> bool:
	if kneeling() or _dead or dazed():
		return false
	var breaks: bool = effects.get("guard_break", false)
	if guarding():
		if breaks:
			_break_guard()
			return false
		_parry(from_x)
		return true
	if not breaks and _guard_cooldown <= 0.0 and randf() < PARRY_CHANCE[phase - 1]:
		_raise_guard()
		_parry(from_x)
		return true
	return false


func _raise_guard() -> void:
	_guard_left = GUARD_TIME[phase - 1]
	_pressure = 0
	Sound.play(&"parry", 0.1, -6.0)


func _parry(from_x: float) -> void:
	var side := signf(from_x - global_position.x)
	ImpactFx.spawn(get_parent(), global_position + Vector2(side * 20.0, -8.0), GUARD_COLOR, 16.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -44), "Paré !", GUARD_COLOR, 11)
	Sound.play(&"parry", 0.1)
	GameFeel.hit_stop(0.06)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.launch(Vector2(signf(player.global_position.x - global_position.x) * PARRY_PUSH.x, PARRY_PUSH.y))


func _break_guard() -> void:
	_guard_left = 0.0
	_guard_cooldown = GUARD_COOLDOWN + GUARD_SHATTER_STUN
	_dazed_left = GUARD_SHATTER_STUN
	stagger(GUARD_SHATTER_STUN)
	ImpactFx.spawn(get_parent(), global_position, GUARD_COLOR, 40.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -44), "Garde brisée !", Color(2.0, 1.2, 0.6), 12)
	Sound.play(&"slam", 0.0)
	GameFeel.shake(6.0, 0.35)
	GameFeel.hit_stop(0.15)


## The boss decides on guard_break in blocks(); it does not reel from every heavy blow.
func apply_effects(effects: Dictionary) -> void:
	var rest := effects.duplicate()
	rest.erase("guard_break")
	super(rest)


## Blows stop at the next share of its life: it kneels there instead.
func take_hit(damage: int, from_x: float) -> void:
	if kneeling() or _dead:
		return
	if dazed():
		damage = roundi(damage * DAZED_DAMAGE)
	else:
		_press()
	var floor_hp := max_hp * (phases - phase) / phases
	if phase == phases or health.hp - damage > floor_hp:
		super(damage, from_x)
		return
	health.hp = floor_hp
	_flash_left = FLASH_TIME
	_kneel()


func stagger(seconds: float) -> void:
	if kneeling():
		return
	super(seconds)


func _kneel() -> void:
	_kneel_left = KNEEL_TIME
	_stun_left = 0.0
	_shove = 0.0
	_sprite.pause()
	_sprite.rotation = 0.2 * (-1.0 if _sprite.flip_h else 1.0)
	_sprite.scale.y = 0.85 * phase_looks()[phase - 1].scale
	base_tint = phase_looks()[phase - 1].tint.darkened(0.4)
	GameFeel.hit_stop(0.2)
	GameFeel.shake(5.0, 0.4)
	Sound.play(&"enemy_die", 0.0, -4.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -40), "%s chancelle…" % title(), Color(1.6, 1.4, 1.2), 11)
	knelt.emit()


## Rises in its next form: a ring throws Ysolde back while the new look takes hold.
func _evolve() -> void:
	phase += 1
	var look: Dictionary = phase_looks()[phase - 1]
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE * look.scale
	_sprite.play()
	# A new phase changes hue, never brightness: no channel brighter than the first form's.
	var first: Color = phase_looks()[0].tint
	var brightest := maxf(look.tint.r, maxf(look.tint.g, look.tint.b))
	var cap := maxf(first.r, maxf(first.g, first.b))
	base_tint = look.tint * minf(1.0, cap / brightest)
	base_tint.a = 1.0
	_aura.emitting = look.aura != null
	if look.aura != null:
		_aura.color = Color(look.aura * 0.6, 0.6)  # a halo of embers, not a curtain over the boss
	var glow := get_node_or_null(^"Glow") as PointLight2D
	if glow != null and look.aura != null:
		glow.color = Color(look.aura).clamp()
	Shockwave.spawn(get_parent(), global_position, look.aura if look.aura != null else look.tint, RISE_RING, RISE_DAMAGE, Combat.PLAYER)
	ImpactFx.spawn(get_parent(), global_position, look.tint, 48.0)
	GameFeel.shake(8.0, 0.5)
	GameFeel.hit_stop(0.15)
	Sound.play(&"roar", 0.0)
	_flash_left = 0.3
	evolved.emit(phase)


## The attack after this rest, out of this phase's `list`.
func next_attack(list: Array) -> StringName:
	_attacks_played += 1
	if not random_patterns or list.size() < 2:
		return list[(_attacks_played - 1) % list.size()]
	_last_attack = list.filter(func(attack: StringName) -> bool: return attack != _last_attack).pick_random()
	return _last_attack


## Blow after blow, it closes up.
func _press() -> void:
	_pressure = _pressure + 1 if _pressure_left > 0.0 else 1
	_pressure_left = PRESSURE_WINDOW
	if _pressure >= PRESSURE_HITS and _guard_cooldown <= 0.0 and not guarding():
		_raise_guard()


func _physics_process(delta: float) -> void:
	_time += delta
	_pressure_left = maxf(0.0, _pressure_left - delta)
	_dazed_left = maxf(0.0, _dazed_left - delta)
	if guarding():
		_guard_left = maxf(0.0, _guard_left - delta)
		if not guarding():
			_guard_cooldown = GUARD_COOLDOWN
	else:
		_guard_cooldown = maxf(0.0, _guard_cooldown - delta)
	_guard_fx.queue_redraw()
	super(delta)


func _think(delta: float) -> void:
	if guarding():
		return  # stands its ground behind the guard
	if not kneeling():
		_fight(delta)
		return
	_kneel_left -= delta
	if _kneel_left <= 0.0:
		_evolve()


func _walk_velocity() -> float:
	return 0.0 if kneeling() or guarding() else _fight_velocity()


## The guard: a pulsing ring of light round the boss. Dazed: stars wheeling over its head.
func _draw_guard() -> void:
	var size: Vector2 = (get_node(^"Shape") as CollisionShape2D).shape.size * _sprite.scale.abs()
	if guarding():
		var radius := maxf(size.x, size.y) * 0.65
		var pulse := 0.6 + 0.4 * sin(_time * 10.0)
		var fading := minf(1.0, _guard_left / 0.3)
		_guard_fx.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(GUARD_COLOR, 0.35 * fading), 5.0)
		_guard_fx.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(GUARD_COLOR * 1.3, pulse * fading), 1.5)
		for i in 6:  # runes turning round the ring
			var at := Vector2.from_angle(_time * 1.5 + i * TAU / 6.0) * radius
			_guard_fx.draw_colored_polygon(Hud.diamond(at, 2.5), Color(GUARD_COLOR * 1.5, fading))
	if dazed():
		var head := Vector2(0, -size.y / 2.0 - 8.0)
		for i in 3:
			var angle := _time * 5.0 + i * TAU / 3.0
			var star := head + Vector2(cos(angle) * 12.0, sin(angle) * 4.0)
			_guard_fx.draw_colored_polygon(Hud.diamond(star, 3.0), Color(2.0, 1.8, 0.8))
			_guard_fx.draw_colored_polygon(Hud.diamond(star, 1.2), Color.WHITE)


func _fight(_delta: float) -> void:
	pass


func _fight_velocity() -> float:
	return 0.0


func _hurt_overlapping_player() -> void:
	if not kneeling():
		super()


func _die() -> void:
	defeated.emit()
	GameFeel.hit_stop(0.25)
	GameFeel.shake(6.0, 0.5)
	super()
