class_name Boss
extends Enemy
## A boss fights in three phases. At each third of its life it falls to its knees, deaf to blows,
## then rises changed — bigger, another colour, an aura — with a ring that throws Ysolde back,
## and fights on with more attacks. Subclasses write `_fight` and `_fight_velocity` and read
## `phase`; `PHASE_LOOKS` holds their colour and aura per phase.

signal defeated
signal evolved(phase: int)

const PHASES := 3
const KNEEL_TIME := 1.5
const RISE_RING := 70.0
const RISE_DAMAGE := 10

## 1..3.
var phase := 1
var _kneel_left := 0.0
var _aura: CPUParticles2D


func _ready() -> void:
	super()
	add_to_group(&"boss")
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


func title() -> String:
	return ""


func epithet() -> String:
	return ""


## [speaker, text] lines said the first time Ysolde meets it (see BossIntro).
func intro_lines() -> Array:
	return []


## Per phase (index 0..2): {tint, scale, aura (Color or null)}.
func phase_looks() -> Array:
	return [{tint = Color.WHITE, scale = 1.0, aura = null}, {tint = Color.WHITE, scale = 1.0, aura = null}, {tint = Color.WHITE, scale = 1.0, aura = null}]


func kneeling() -> bool:
	return _kneel_left > 0.0


## Blows stop at the next third of its life: it kneels there instead.
func take_hit(damage: int, from_x: float) -> void:
	if kneeling() or _dead:
		return
	var floor_hp := max_hp * (PHASES - phase) / PHASES
	if phase == PHASES or health.hp - damage > floor_hp:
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


## Rises in its next form: a ring throws Ysolde back while the new look takes hold.
func _evolve() -> void:
	phase += 1
	var look: Dictionary = phase_looks()[phase - 1]
	_sprite.rotation = 0.0
	_sprite.scale = Vector2.ONE * look.scale
	_sprite.play()
	base_tint = look.tint
	_aura.emitting = look.aura != null
	if look.aura != null:
		_aura.color = Color(look.aura * 0.6, 0.6)  # a halo of embers, not a curtain over the boss
	var glow := get_node_or_null(^"Glow") as PointLight2D
	if glow != null and look.aura != null:
		glow.color = Color(look.aura).clamp()
		glow.energy *= 1.4
	Shockwave.spawn(get_parent(), global_position, look.aura if look.aura != null else look.tint, RISE_RING, RISE_DAMAGE, Combat.PLAYER)
	ImpactFx.spawn(get_parent(), global_position, look.tint, 48.0)
	GameFeel.shake(8.0, 0.5)
	GameFeel.hit_stop(0.15)
	Sound.play(&"roar", 0.0)
	_flash_left = 0.3
	evolved.emit(phase)


func _think(delta: float) -> void:
	if not kneeling():
		_fight(delta)
		return
	_kneel_left -= delta
	if _kneel_left <= 0.0:
		_evolve()


func _walk_velocity() -> float:
	return 0.0 if kneeling() else _fight_velocity()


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
