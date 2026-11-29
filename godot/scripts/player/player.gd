class_name Player
extends CharacterBody2D

signal died
## The death animation is over; Game respawns the player then.
signal death_finished
signal hit_enemy(enemy: Node)
signal parried

## Drinking from the gourd: she stands still this long, then a sip heals this share of her life.
const TIP_BONUS := 1.4
const TIP_GLOW := 1.8
const DRINK_TIME := 0.7
## Her breathing at rest: radians per second and how much taller she stands at the top of a breath.
const BREATH_SPEED := 2.4
const BREATH_DEPTH := 0.025
## What the Gigan de l'Épine sends back into whoever strikes her.
const THORN_DAMAGE := 12
const SIP_HEAL := 0.4
const DRINK_COLOR := Color(1.3, 1.6, 0.9)
const GENEROUS_SIP := 0.55
const SOURCE_SIP := 0.7
## Ferveur: each blow that lands adds FERVOUR_PER_HIT; a technique spends Techniques.COST.
const FERVOUR_PER_HIT := 4.0
const FERVOUR_DRIFT := 1.5
const TECHNIQUE_TIME := 0.35
const TECHNIQUE_DAMAGE := 22.0
## How long Ysolde stays down after the fall into the chasm.
const HARD_LANDING := 1.1
const KNOCKBACK_TIME := 0.16
const HURT_POP := -160.0
## Standing body; crouching uses LOW_SIZE, rolling ROLL_SIZE, with the feet kept in place.
const BODY_SIZE := Vector2(12, 32)
const LOW_SIZE := Vector2(12, 14)
## Rolling, the box widens to the tucked body, drawn smaller and spinning on the ground, so the
## ball never sinks into a wall or the floor.
const ROLL_SIZE := Vector2(22, 14)
const ROLL_SCALE := 0.6
const ROLL_RADIUS := 11.0
## Standing, the collider also covers her hair, 8 px above BODY_SIZE, so her head never enters a
## ceiling; the feet stay BODY_SIZE.y / 2 below the origin.
const STANDING_SIZE := Vector2(12, 40)
const HERO := "res://assets/gothicvania/hero/"
## One strip per animation; see assets/gothicvania/README.md. `body_x`: how far her head sits ahead
## of the strip's centre, so her body, not the cape, stands over the collision box.
static var ANIMS := [
	{name = &"idle", texture = load(HERO + "idle.png"), count = 4, fps = 6.0, loop = true, body_x = 6},
	{name = &"run", texture = load(HERO + "run.png"), count = 12, fps = 18.0, loop = true, body_x = 12},
	{name = &"jump", texture = load(HERO + "jump.png"), count = 5, take = 3, fps = 12.0, loop = false, align = &"center", body_x = 7},
	{name = &"fall", texture = load(HERO + "jump.png"), count = 5, first = 4, fps = 1.0, loop = true, align = &"center", body_x = 7},
	{name = &"roll", texture = load(HERO + "jump.png"), count = 5, first = 3, take = 1, fps = 1.0, loop = true, align = &"center", body_x = 7},
	{name = &"land", texture = load(HERO + "crouch.png"), count = 3, take = 2, fps = 18.0, loop = false, body_x = 12},
	{name = &"crouch", texture = load(HERO + "crouch.png"), count = 3, fps = 20.0, loop = false, body_x = 12},
	{name = &"hurt", texture = load(HERO + "hurt.png"), count = 3, fps = 14.0, loop = false, body_x = 12},
	{name = &"death", texture = load(HERO + "hurt.png"), count = 3, fps = 6.0, loop = false, body_x = 12},
	{name = &"parry", texture = load(HERO + "attack-bare.png"), count = 6, take = 2, fps = 14.0, loop = false, body_x = 4},
	{name = &"sword_1", texture = load(HERO + "attack-bare.png"), count = 6, fps = 20.0, loop = false, body_x = 4},
	{name = &"sword_2", texture = load(HERO + "attack-bare.png"), count = 6, first = 1, fps = 20.0, loop = false, body_x = 4},
	{name = &"sword_3", texture = load(HERO + "jump-attack-bare.png"), count = 6, fps = 15.0, loop = false, align = &"center", body_x = 9},
	{name = &"sword_air", texture = load(HERO + "jump-attack-bare.png"), count = 6, fps = 18.0, loop = false, align = &"center", body_x = 9},
	{name = &"sword_pogo", texture = load(HERO + "jump-attack-bare.png"), count = 6, first = 2, take = 3, fps = 14.0, loop = false, align = &"center", body_x = 9},
	{name = &"sword_crouch", texture = load(HERO + "crouch-slash-bare.png"), count = 4, fps = 18.0, loop = false, body_x = 1},
	{name = &"stab", texture = load(HERO + "attack-bare.png"), count = 6, first = 1, take = 3, fps = 16.0, loop = false, body_x = 4},
	{name = &"spin", texture = load(HERO + "jump-attack-bare.png"), count = 6, first = 2, take = 3, fps = 8.0, loop = false, align = &"center", body_x = 9},
	{name = &"harpoon", texture = load(HERO + "attack-bare.png"), count = 6, first = 1, take = 4, fps = 14.0, loop = false, body_x = 4},
	{name = &"bow_draw", texture = load(HERO + "attack-bare.png"), count = 6, take = 1, fps = 1.0, loop = false, body_x = 4},
	{name = &"bow_loose", texture = load(HERO + "attack-bare.png"), count = 6, first = 3, take = 2, fps = 12.0, loop = false, body_x = 4},
	{name = &"axe_1", texture = load(HERO + "attack-bare.png"), count = 6, fps = 15.0, loop = false, body_x = 4},
	{name = &"axe_2", texture = load(HERO + "jump-attack-bare.png"), count = 6, fps = 11.0, loop = false, align = &"center", body_x = 9},
	{name = &"axe_3", texture = load(HERO + "jump-attack-bare.png"), count = 6, first = 2, take = 3, fps = 6.0, loop = false, align = &"center", body_x = 9},
	{name = &"axe_air", texture = load(HERO + "jump-attack-bare.png"), count = 6, fps = 15.0, loop = false, align = &"center", body_x = 9},
	{name = &"axe_slam", texture = load(HERO + "jump-attack-bare.png"), count = 6, first = 3, take = 3, fps = 10.0, loop = true, align = &"center", body_x = 9},
]
## Played to their last frame once started, unless an overriding animation takes over.
const ONE_SHOTS: Array[StringName] = [&"land"]
## Always on her, on its own button, whatever weapon is out.
var harpoon: HarpoonMoves
static var MOVESETS := {&"sword": BladeMoves, &"short_sword": BladeMoves, &"spear": BladeMoves, &"bow": BowMoves, &"axe": AxeMoves}
const BASE_MAX_HP := 100
const PALE_DAWN_HP := 25
## A parry turns aside a foe's blow or a missile, nothing else (spikes, rings, fire, breath).
const PARRY_WINDOW := 0.14
const PARRY_RECOVERY := 0.5
const PARRY_STAGGER := 1.2
## A boss parried only loses its footing for this share of PARRY_STAGGER.
const BOSS_PARRY_SHARE := 0.4
const RIPOSTE := 2.0
const STRONG_RIPOSTE := 3.0
const PARRY_COLOR := Color(1.4, 2.0, 2.4)
const HEALTH_SAVED_COLOR := Color(2.2, 1.2, 1.0)
const ZIP_SPEED := 420.0
const ZIP_ARRIVAL := 12.0
const ZIP_RELEASE := Vector2(0.4, -230.0)
const KILL_HEAL := 4
## Skills (see Skills): what they change, read where they act.
const SHARP_TIP := 1.7
const RED_THREAD := 0.25
const HEAVY_HAND := 1.3
const GIANT_BANE := 1.2
const ECSTASY := 1.25
const BRONZE_SKIN := 0.85
const BLESSED_PARRY_HEAL := 8
const OPEN_HAND_HEAL := 6
const SHORT_BREATH := 0.75
## Danse des cloches: a blow dodged within a roll's invulnerability, at most once this often.
const DANCE_COOLDOWN := 0.6
## Hits with the other weapon within CHAIN_WINDOW of the last one build a chain; each link adds
## CHAIN_BONUS to the damage, up to CHAIN_MAX links.
const CHAIN_WINDOW := 1.2
const CHAIN_BONUS := 0.15
const CHAIN_MAX := 4
const CHAIN_COLOR := Color(2.2, 1.6, 0.7)
const LAND_SQUASH := Vector2(1.15, 0.85)
const JUMP_STRETCH := Vector2(0.86, 1.16)
const SKID_SQUASH := Vector2(1.1, 0.92)
## Forward lean at full run, in radians.
const RUN_LEAN := 0.07
const SQUASH_RECOVERY := 2.5
const RUN_DUST_INTERVAL := 0.2
const AFTERIMAGE_INTERVAL := 0.035
const PLUNGE_RING := 48.0
const PLUNGE_DAMAGE := 20
const PLUNGE_COLOR := Color(1.6, 1.4, 1.1)
const DEATH_BURN := 1.1
const LOOK_AHEAD := 28.0
const LOOK_AHEAD_SPEED := 3.0
## A 1 px dark outline round her sprite, so she stands out from the scenery, and a thin rim of
## candlelight along her top edges; her own colours untouched beneath.
const OUTLINE_SHADER := "shader_type canvas_item;\nuniform vec4 outline : source_color = vec4(0.03, 0.02, 0.04, 0.85);\nuniform vec4 rim : source_color = vec4(1.0, 0.86, 0.62, 0.2);\nvarying vec4 tint;\nvoid vertex() {\n\ttint = COLOR;\n}\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tvec2 px = TEXTURE_PIXEL_SIZE;\n\tfloat around = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));\n\tif (c.a < 0.1) {\n\t\tCOLOR = around > 0.1 ? vec4(outline.rgb, outline.a * tint.a) : vec4(0.0);\n\t} else {\n\t\tCOLOR = c * tint;\n\t\tif (texture(TEXTURE, UV - vec2(0.0, px.y)).a < 0.1) {\n\t\t\tCOLOR.rgb += rim.rgb * rim.a;\n\t\t}\n\t}\n}\n"
## Corner correction: bumping the head on a ledge's corner slides her past it, this far at most.
const CORNER_SLIDE := 6
## Ledge haul: how far above her a wall's top may be (chest height), the step she takes onto it,
## and the rising speed past which she is still jumping and does not grab.
const MANTLE_REACH := 24
const MANTLE_STEP := 4
const MANTLE_RISING := 60.0
const DISSOLVE_SHADER := "shader_type canvas_item;\nuniform float burn = 0.0;\nfloat hash(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat n = hash(UV / TEXTURE_PIXEL_SIZE * 0.5) * 0.7 + (1.0 - UV.y) * 0.3;\n\tif (n < burn) { discard; }\n\tfloat edge = smoothstep(burn + 0.12, burn, n);\n\tCOLOR = vec4(mix(c.rgb, vec3(2.4, 0.9, 0.3), edge), c.a);\n}\n"

var health := Health.new()
var motor := PlayerMotor.new()
var arsenal := Arsenal.new()
var room: Room

var _dead := false
var _knockback_x := 0.0
var _knockback_time := 0.0
var _movesets := {}
## Set by a launch or a bounce so the variable-jump cut does not eat the upward speed.
var _launched := false
var _parry_left := 0.0
var _parry_cooldown := 0.0
var _riposte := 1.0
var _zip_target := Vector2.INF
## Set by Game on a new game: Ysolde is thrown into the chasm and lands hard.
var dropped_in := false
var _hard_landing_left := 0.0
var _drinking_left := 0.0
var fervour := 0.0
var _technique_left := 0.0
var _chain := 0
var _chain_weapon := &""
var _chain_left := 0.0
var _was_on_floor := true
var _facing_before := 1
var _run_dust_time := 0.0
var _afterimage_time := 0.0
var _outline_material: ShaderMaterial
## Dernier souffle is ready again after a Cierge or a death.
var second_wind := true
var _dance_cooldown := 0.0
## Where a cutscene points the camera, from her (BossIntro).
var camera_focus := Vector2.ZERO

@onready var _camera: Camera2D = $Camera2D
@onready var _shape: CollisionShape2D = $Shape
@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	$Glow.texture = Ambience.light_texture()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_SIZE.y)
	_place_sprite(false)
	_sprite.play(&"idle")
	_sprite.animation_finished.connect(func() -> void:
		if _dead and _sprite.animation == &"death":
			_burn_away())
	arsenal.changed.connect(_on_arsenal_changed)
	harpoon = HarpoonMoves.new(self, &"harpoon")
	AxeFx.attach(self)
	BladeFx.attach(self)
	BowFx.attach(self)
	_outline_material = ShaderMaterial.new()
	_outline_material.shader = Shader.new()
	_outline_material.shader.code = OUTLINE_SHADER
	_sprite.material = _outline_material


func _process(delta: float) -> void:
	_camera.offset = GameFeel.shake_offset + camera_focus
	_camera.position.x = move_toward(_camera.position.x, motor.facing * LOOK_AHEAD, LOOK_AHEAD * LOOK_AHEAD_SPEED * delta)
	var rest := Vector2.ONE * (ROLL_SCALE if motor.state == &"roll" else 1.0)
	if _sprite.animation == &"idle":  # she breathes, standing still: the chest rises, the feet stay
		var breath := sin(Time.get_ticks_msec() / 1000.0 * BREATH_SPEED) * BREATH_DEPTH
		rest = Vector2(1.0 - breath * 0.5, 1.0 + breath)
	_sprite.scale = _sprite.scale.move_toward(rest, SQUASH_RECOVERY * delta)


## Skips the camera glide after a teleport.
func snap_camera() -> void:
	_camera.position.x = motor.facing * LOOK_AHEAD
	_camera.reset_smoothing()


## Room bounds in world pixels.
func set_camera_limits(bounds: Rect2i) -> void:
	_camera.limit_left = bounds.position.x
	_camera.limit_top = bounds.position.y
	_camera.limit_right = bounds.end.x
	_camera.limit_bottom = bounds.end.y


func is_dead() -> bool:
	return _dead


func is_parrying() -> bool:
	return _parry_left > 0.0


## Squashes the sprite for a beat; it springs back on its own.
func squash(amount: Vector2) -> void:
	_sprite.scale = amount


func sprite() -> AnimatedSprite2D:
	return _sprite


func moveset() -> Moveset:
	var id := arsenal.weapon()
	if not _movesets.has(id):
		_movesets[id] = MOVESETS[id].new(self, id)
	return _movesets[id]


## `source` is what dealt the blow (an Enemy or a Projectile); a parry turns it back on it.
func hurt(amount: int, from_x: float, source: Node = null) -> void:
	if _dead:
		return
	if motor.roll_invulnerable:
		_dance()
		return
	if is_parrying() and (source is Enemy or source is Projectile):
		_parry(source)
		return
	if arsenal.has_skill(&"peau_bronze"):
		amount = ceili(amount * BRONZE_SKIN)
	if arsenal.has_skill(&"rempart"):
		amount = ceili(amount * BRONZE_SKIN)
	if amount >= health.hp and health.iframes <= 0.0 and second_wind and arsenal.has_skill(&"sursaut"):
		amount = health.hp - 1
		second_wind = false
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "Dernier souffle", HEALTH_SAVED_COLOR, 11)
	if not health.damage(amount):
		return
	if arsenal.wears(&"epine") and source is Enemy and not source.is_dead():
		source.take_hit(THORN_DAMAGE, global_position.x)
	if _drinking_left > 0.0:  # a blow spills the sip
		_drinking_left = 0.0
		_sprite.modulate = Color.WHITE
	var away := signf(global_position.x - from_x)
	_knockback_x = (away if away != 0.0 else -motor.facing) * Tuning.COMBAT.knockback
	_knockback_time = KNOCKBACK_TIME
	moveset().cancel()
	harpoon.cancel()
	_zip_target = Vector2.INF
	motor.velocity.y = HURT_POP
	velocity = motor.velocity + Vector2(_knockback_x, 0.0)
	GameFeel.shake(4.0, 0.2)
	GameFeel.hit_stop(0.05)
	Sound.play(&"hurt")
	if health.is_dead():
		_die()


func chain() -> int:
	return _chain


## A blow that passes through a roll: with the Danse des cloches, time catches its breath.
func _dance() -> void:
	if not arsenal.has_skill(&"danse") or _dance_cooldown > 0.0:
		return
	_dance_cooldown = DANCE_COOLDOWN
	fervour = minf(fervour + Techniques.COST, Techniques.FERVOUR_MAX)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -26), "Esquive parfaite", PARRY_COLOR, 11)
	Afterimage.spawn(get_parent(), _sprite)
	GameFeel.hit_stop(0.12)
	Sound.play(&"parry", 0.2, -6.0)


func _parry(source: Node) -> void:
	_parry_left = 0.0
	_parry_cooldown = 0.0
	_riposte = STRONG_RIPOSTE if arsenal.wears(&"riposte") else RIPOSTE
	if arsenal.has_skill(&"riposte_vive"):
		fervour = minf(fervour + Techniques.COST, Techniques.FERVOUR_MAX)
	if arsenal.has_skill(&"parade_benie"):
		health.heal(BLESSED_PARRY_HEAL)
	if source is Projectile:
		source.reflect()
	elif source != null and source.has_method(&"stagger"):
		source.stagger(PARRY_STAGGER * (2.0 if arsenal.has_skill(&"contre") else 1.0) * (BOSS_PARRY_SHARE if source is Boss else 1.0))
	if arsenal.wears(&"tocsin"):
		Shockwave.spawn(get_parent(), global_position, PARRY_COLOR, 80.0, 1, Combat.ENEMY, {stun = 1.5})
		Sound.play(&"bell", 0.0, -6.0)
	ImpactFx.spawn(get_parent(), global_position + Vector2(motor.facing * 10, -4), PARRY_COLOR, 22.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -22), "Parade !", PARRY_COLOR, 11)
	Sound.play(&"parry", 0.05)
	GameFeel.hit_stop(0.14)
	GameFeel.shake(3.0, 0.15)
	parried.emit()


## Damage after Gigans, the chain and a pending riposte (the next blow that lands uses it up).
func final_damage(weapon_id: StringName, raw: float) -> int:
	var total := raw * arsenal.damage_multiplier(weapon_id, float(health.hp) / health.max_hp) * _riposte
	total *= 1.0 + (RED_THREAD if arsenal.has_skill(&"enchainement") else CHAIN_BONUS) * _chain
	if arsenal.has_skill(&"extase") and fervour >= Techniques.FERVOUR_MAX:
		total *= ECSTASY
	return maxi(1, roundi(total))


## Strikes everything in a box given for a hero facing right. Returns true if anything was hit.
## The far third of the box is the tip of the weapon: struck there first, a foe takes TIP_BONUS
## more, with a brighter spark and a longer freeze.
func hit_box(size: Vector2, centre: Vector2, damage: int, effects: Dictionary, already_hit: Array[Node], tint: Color) -> bool:
	var at := global_position + Vector2(centre.x * motor.facing, centre.y)
	var box := Rect2(at - size / 2.0, size)
	var tip := Rect2(box.position + Vector2(size.x * 2.0 / 3.0 if motor.facing > 0 else 0.0, 0.0), Vector2(size.x / 3.0, size.y))
	var on_tip := hit_rect(tip, roundi(damage * (SHARP_TIP if arsenal.has_skill(&"pointe") else TIP_BONUS)), effects, already_hit, tint * TIP_GLOW)
	if on_tip:
		GameFeel.hit_stop(0.08)
	return hit_rect(box, damage, effects, already_hit, tint) or on_tip


## Strikes everything in a global rectangle once per swing (`already_hit` remembers whom).
func hit_rect(rect: Rect2, damage: int, effects: Dictionary, already_hit: Array[Node], tint: Color) -> bool:
	var landed := false
	for target in Combat.overlapping(self, rect, Combat.ENEMY | Combat.HAZARD):
		if target in already_hit or not _in_sight(target, rect):
			continue
		already_hit.append(target)
		if Combat.strike(target, damage_against(target, damage), global_position.x, effects):
			landed = true
			landed_hit(target)
			ImpactFx.spawn(get_parent(), target.global_position if target is Node2D else rect.get_center(), tint)
			GameFeel.hit_stop(0.05)
			GameFeel.shake(2.0, 0.1)
		elif Combat.is_hazard(target):
			landed = true
	return landed


## A blow does not pass through stone, a plank or a gate: a foe is struck only if nothing solid
## stands between her body and the part of it inside the blow.
func _in_sight(target: Node, rect: Rect2) -> bool:
	if not target is Enemy:
		return true
	var aim: Vector2 = target.global_position.clamp(rect.position, rect.end)
	var query := PhysicsRayQueryParameters2D.create(global_position + _shape.position, aim, Combat.WORLD, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## A blow's damage on this target: Main lourde on the stunned, Fléau des géants on bosses.
func damage_against(target: Node, damage: int) -> int:
	var total := float(damage)
	if target is Enemy and target.is_stunned() and arsenal.has_skill(&"main_lourde"):
		total *= HEAVY_HAND
	if target is Boss and arsenal.has_skill(&"bourreau"):
		total *= GIANT_BANE
	if target is Enemy and arsenal.has_skill(&"coup_de_grace") and target.health.hp < target.health.max_hp * 0.25:
		total *= 1.3
	return roundi(total)


## Every blow of the drawn weapon that struck an enemy, melee or arrow: riposte, chain, Gigans.
func landed_hit(target: Node) -> void:
	hit_enemy.emit(target)
	Sound.play(&"hit")
	var sips := arsenal.flask_sips
	arsenal.fill_flask()
	if arsenal.flask_sips > sips:
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -38), "+1 gorgée", DRINK_COLOR, 10)
	if target is Enemy:
		arsenal.see(target.bestiary_id())
	fervour = minf(fervour + FERVOUR_PER_HIT * (1.5 if arsenal.has_skill(&"ferveur") else 1.0) * (1.5 if arsenal.wears(&"lune_creuse") else 1.0) * (1.3 if arsenal.has_skill(&"ardeur") else 1.0), Techniques.FERVOUR_MAX)
	if _riposte > 1.0:
		_riposte = 1.0
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -22), "Riposte !", PARRY_COLOR, 11)
	var weapon := arsenal.weapon()
	if _chain_left > 0.0 and weapon != _chain_weapon:
		_chain = mini(_chain + 1, CHAIN_MAX)
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "Enchaînement ×%d" % (_chain + 1), CHAIN_COLOR, 10 + _chain)
	_chain_weapon = weapon
	_chain_left = CHAIN_WINDOW
	if target.has_method(&"is_dead") and target.is_dead() and arsenal.wears(&"sang_bronze"):
		health.heal(KILL_HEAL)


## Sets the body's velocity outright (finisher hop, uppercut, slam, bounce).
func launch(new_velocity: Vector2) -> void:
	motor.velocity = new_velocity
	velocity = new_velocity
	_launched = true


## A down-strike that landed: spring back up.
func bounce() -> void:
	launch(Vector2(velocity.x, -Tuning.PHYS.jumpSpeed * 0.85))


func zip_to(point: Vector2) -> void:
	_zip_target = point


func is_zipping() -> bool:
	return _zip_target != Vector2.INF


## The body stays where it fell, deaf to input and damage, until death_finished.
func _die() -> void:
	_dead = true
	moveset().cancel()
	harpoon.cancel()
	_knockback_time = 0.0
	_zip_target = Vector2.INF
	motor.velocity = Vector2.ZERO
	velocity = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	_sprite.rotation = 0.0
	_sprite.visible = true
	_sprite.play(&"death")
	Sound.play(&"bell", 0.0)
	died.emit()


## Ysolde crumbles into embers from the head down, then the room starts over.
func _burn_away() -> void:
	var dissolve := ShaderMaterial.new()
	dissolve.shader = Shader.new()
	dissolve.shader.code = DISSOLVE_SHADER
	_sprite.material = dissolve
	var embers := CPUParticles2D.new()
	embers.amount = 40
	embers.lifetime = 1.2
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = BODY_SIZE / 2.0
	embers.direction = Vector2.UP
	embers.spread = 30.0
	embers.gravity = Vector2(0, -50)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 30.0
	embers.color = Color(2.2, 0.8, 0.3)
	embers.color_ramp = Gradient.new()
	embers.color_ramp.set_color(0, Color.WHITE)
	embers.color_ramp.set_color(1, Color(1, 1, 1, 0))
	embers.material = Combat.additive()
	add_child(embers)
	var burn := create_tween()
	burn.tween_method(func(amount: float) -> void: dissolve.set_shader_parameter(&"burn", amount), 0.0, 1.0, DEATH_BURN)
	burn.tween_callback(embers.queue_free)
	burn.finished.connect(death_finished.emit)


func respawn_at(pos: Vector2) -> void:
	motor = PlayerMotor.new()
	health = Health.new()
	_apply_gigans()
	health.hp = health.max_hp
	velocity = Vector2.ZERO
	_knockback_time = 0.0
	_launched = false
	_parry_left = 0.0
	_riposte = 1.0
	_chain = 0
	_chain_left = 0.0
	_zip_target = Vector2.INF
	camera_focus = Vector2.ZERO
	fervour = 0.0
	second_wind = true
	_technique_left = 0.0
	_drinking_left = 0.0
	_sprite.modulate = Color.WHITE
	moveset().cancel()
	harpoon.cancel()
	_dead = false
	_sprite.material = _outline_material
	_sprite.modulate.a = 1.0
	_set_low(false)
	global_position = pos
	snap_camera()


## A weapon put away mid-swing must not keep swinging.
func _on_arsenal_changed() -> void:
	for id in _movesets:
		if id != arsenal.weapon():
			_movesets[id].cancel()
	_apply_gigans()


## Gigans and skills: what they change on the body.
func _apply_gigans() -> void:
	var wanted := BASE_MAX_HP + (PALE_DAWN_HP if arsenal.wears(&"aube_pale") else 0)
	wanted += (15 if arsenal.has_skill(&"vitalite") else 0) + (20 if arsenal.has_skill(&"vitalite_2") else 0) + (25 if arsenal.has_skill(&"coeur_cloche") else 0)
	wanted += arsenal.hearts() * Arsenal.HEART_HP
	motor.climbs = arsenal.has_claws()
	motor.plunges = arsenal.has_heavy_fall()
	if health.max_hp != wanted:
		health.hp = clampi(health.hp + wanted - health.max_hp, 1, wanted)
		health.max_hp = wanted
	motor.run_multiplier = (1.1 if arsenal.wears(&"pelerin") else 1.0) * (1.08 if arsenal.has_skill(&"pas_leger") else 1.0) * (1.08 if arsenal.has_skill(&"vent_arriere") else 1.0)
	motor.roll_cooldown_multiplier = (0.6 if arsenal.wears(&"roulade") else 1.0) * (0.7 if arsenal.has_skill(&"roulade_vive") else 1.0) * (0.7 if arsenal.has_skill(&"pied_sur") else 1.0)
	motor.max_air_jumps = 1 + int(arsenal.has_skill(&"envol")) + int(arsenal.wears(&"plume")) if arsenal.has_wings() else 0
	motor.air_dashes = 1 + int(arsenal.has_skill(&"elan")) + int(arsenal.wears(&"chaine")) if arsenal.has_elan() else 0
	motor.roll_iframes_multiplier = (1.5 if arsenal.has_skill(&"esquive") else 1.0) * (1.5 if arsenal.wears(&"ombre") else 1.0)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	health.tick(delta)
	_sprite.visible = health.iframes <= 0.0 or int(health.iframes * 20.0) % 2 == 0
	_parry_left = maxf(0.0, _parry_left - delta)
	_parry_cooldown = maxf(0.0, _parry_cooldown - delta)
	_dance_cooldown = maxf(0.0, _dance_cooldown - delta)

	_chain_left = maxf(0.0, _chain_left - delta)
	if arsenal.has_skill(&"recueillement"):
		fervour = minf(fervour + FERVOUR_DRIFT * delta, Techniques.FERVOUR_MAX)
	if _chain_left <= 0.0:
		_chain = 0
	# Swapping cuts the current move short: that is how weapons chain into each other.
	if Input.is_action_just_pressed(&"swap_weapon") and not is_zipping():
		arsenal.swap()
		Afterimage.spawn(get_parent(), _sprite)
	var wall_dir := -int(signf(get_wall_normal().x)) if is_on_wall() else 0
	var facing_before_hurt := motor.facing
	var state_before := motor.state
	var input := _read_input()
	if _hard_landing_left > 0.0:
		_hard_landing_left -= delta
		input = MotorInput.new()
	elif _drinking_left > 0.0:
		_drink(delta)
		input = MotorInput.new()
	elif _technique_left > 0.0:
		_technique_left -= delta
		input = MotorInput.new()
	elif Input.is_action_just_pressed(&"heal"):
		_start_drinking()
	elif Input.is_action_just_pressed(&"technique"):
		_use_technique()
	elif Input.is_action_just_pressed(&"move_up") and is_on_floor() and not moveset().busy():
		_deliver_nearest()
	elif Input.is_action_just_pressed(&"parry") and _parry_cooldown <= 0.0 and motor.state != &"roll" and not moveset().busy():
		_parry_left = PARRY_WINDOW * (1.6 if arsenal.wears(&"glas_juste") else 1.0) * (1.4 if arsenal.has_skill(&"garde") else 1.0)
		_parry_cooldown = PARRY_RECOVERY
		_sprite.play(&"parry")
		_sprite.frame = 0

	if is_zipping():
		_step_zip()
	else:
		motor.rooted = moveset().rooted() or harpoon.rooted() or (is_parrying() and is_on_floor())
		motor.step(input, is_on_floor(), wall_dir, delta)
	if motor.plunge_landed:
		motor.plunge_landed = false
		_land_heavy()
	if motor.air_jumped:
		motor.air_jumped = false
		_launched = false
		WingsFx.spawn(self)
		Sound.play(&"wings")
	if motor.state == &"roll":
		moveset().cancel()
		harpoon.cancel()
	_set_low(motor.is_low())
	# Knockback is added on top of the motor velocity, like the JS version.
	var knockback := 0.0
	if _knockback_time > 0.0:
		_knockback_time -= delta
		knockback = _knockback_x
		motor.facing = facing_before_hurt
	velocity = motor.velocity + Vector2(knockback, 0.0)
	_slide_past_corner(delta)
	move_and_slide()
	_mantle(input)
	if motor.state == &"dash" and is_on_wall():
		_charge_through_wall()
	motor.velocity = velocity
	if not is_on_wall():
		motor.velocity.x -= knockback
	# After the move so a bounce set here is not altered by this frame's gravity.
	var pressed := Input.is_action_just_pressed(&"attack")
	var moves := moveset()
	var started := false
	# Attacking out of a slide stops it and turns its speed into the blow.
	var from_slide := pressed and motor.is_sliding() and is_on_floor() and _has_headroom()
	if from_slide:
		motor.end_roll()
		_set_low(false)
	if pressed and not _locked() and not moves.busy() and motor.state != &"roll" and _knockback_time <= 0.0 and not is_zipping():
		moves.from_slide = from_slide
		moves.start(input)
		moves.from_slide = false
		started = true
		if moves.animation() != &"":
			_sprite.play(moves.animation())
			_sprite.frame = 0  # a repeated swing restarts its animation
	moves.tick(delta, input, pressed and not started, Input.is_action_pressed(&"attack"), Input.is_action_just_released(&"attack"))
	_throw_harpoon(input, delta)
	_tick_effects(state_before, delta)
	_was_on_floor = is_on_floor()
	_animate()


## A jump that clips a ledge's corner with the head slides sideways past it instead of stopping.
func _slide_past_corner(delta: float) -> void:
	if velocity.y >= 0.0:
		return
	var rise := Vector2(0.0, velocity.y * delta)
	if not test_move(global_transform, rise):
		return
	for shift in range(1, CORNER_SLIDE + 1):
		for side in [-1, 1]:
			var aside := Vector2(side * shift, 0.0)
			if not test_move(global_transform, aside) and not test_move(global_transform.translated(aside), rise):
				global_position += aside
				return


## Pressing into a wall whose top is no higher than her chest, in the air and not rising fast,
## she hauls herself over it rather than sliding down.
func _mantle(input: MotorInput) -> void:
	var toward := int(input.right) - int(input.left)
	if is_on_floor() or not is_on_wall() or toward != -int(signf(get_wall_normal().x)) or velocity.y < -MANTLE_RISING:
		return
	var reach := Vector2(toward * MANTLE_STEP, 0.0)
	for lift in range(4, MANTLE_REACH + 1, 4):
		var up := Vector2(0.0, -lift)
		if test_move(global_transform, up):
			return  # a ceiling over her: no room to climb
		if not test_move(global_transform.translated(up), reach):
			global_position += up + reach
			velocity.y = 0.0
			Dust.spawn(get_parent(), global_position + Vector2(0, BODY_SIZE.y / 2.0), &"land")
			return


## Hauled along the harpoon's chain to a ring; let go with a little hop once there.
func _step_zip() -> void:
	var to_target := _zip_target - global_position
	if to_target.length() <= ZIP_ARRIVAL or is_on_ceiling():
		_zip_target = Vector2.INF
		motor.velocity = Vector2(motor.velocity.x * ZIP_RELEASE.x, ZIP_RELEASE.y)
		return
	motor.velocity = to_target.normalized() * ZIP_SPEED
	motor.state = &"jump"


func _read_input() -> MotorInput:
	var input := MotorInput.new()
	input.left = Input.is_action_pressed(&"move_left")
	input.right = Input.is_action_pressed(&"move_right")
	input.up = Input.is_action_pressed(&"move_up")
	input.down = Input.is_action_pressed(&"move_down")
	input.jump_pressed = Input.is_action_just_pressed(&"jump")
	_launched = _launched and motor.velocity.y < 0.0
	input.jump_held = Input.is_action_pressed(&"jump") or _launched
	input.roll_pressed = Input.is_action_just_pressed(&"dash")
	input.blocked_above = motor.is_low() and not _has_headroom()
	return input


func _has_headroom() -> bool:
	var probe := RectangleShape2D.new()
	probe.size = STANDING_SIZE - Vector2(2, 2)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = Transform2D(0.0, global_position + Vector2(0, (BODY_SIZE.y - STANDING_SIZE.y) / 2.0))
	query.collision_mask = Combat.WORLD
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _set_low(low: bool) -> void:
	var size := (ROLL_SIZE if motor.state == &"roll" else LOW_SIZE) if low else STANDING_SIZE
	if _shape.shape.size == size:
		return
	_shape.shape.size = size
	_shape.position.y = (BODY_SIZE.y - size.y) / 2.0
	_step_out_of_walls()


## The roll's box is wider than her standing one: started against a wall, it would sit inside the
## stone and be pushed out anywhere, through the floor at worst. She steps aside out of it instead.
func _step_out_of_walls() -> void:
	var half_growth := ceili((ROLL_SIZE.x - STANDING_SIZE.x) / 2.0)
	for shift in range(0, half_growth + 1):
		for side in ([1] if shift == 0 else [-1, 1]):
			var aside := Vector2(shift * side, 0.0)
			if _box_is_free(aside):
				global_position += aside
				return


## Her box moved by `offset` overlaps no stone (shrunk a pixel so the floor she stands on and a
## wall she only touches do not count).
func _box_is_free(offset: Vector2) -> bool:
	var probe := RectangleShape2D.new()
	probe.size = _shape.shape.size - Vector2(2, 2)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = Transform2D(0.0, global_position + _shape.position + offset)
	query.collision_mask = Combat.WORLD
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## Rolling spins the sprite about the middle of the low body; otherwise it stands on the feet.
func _place_sprite(rolling: bool) -> void:
	if rolling:
		_sprite.position = Vector2(0, BODY_SIZE.y / 2.0 - ROLL_RADIUS)
		_sprite.offset = -Vector2(SpriteSheet.ANCHOR) + Vector2(0, BODY_SIZE.y / 2.0)
		return
	_sprite.position = Vector2(0, BODY_SIZE.y / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.rotation = 0.0


func _tick_effects(state_before: StringName, delta: float) -> void:
	var feet := global_position + Vector2(0.0, BODY_SIZE.y / 2.0)
	if is_on_floor() and not _was_on_floor and dropped_in:
		_land_hard(feet)
	elif is_on_floor() and not _was_on_floor:
		_sprite.scale = LAND_SQUASH
		Dust.spawn(get_parent(), feet, &"land")
		_play_once(&"land")
	elif _was_on_floor and not is_on_floor() and velocity.y < 0.0:
		Dust.spawn(get_parent(), feet, &"jump")
		_sprite.scale = JUMP_STRETCH
	# Turning on a run skids: a puff of dust and a squat.
	if is_on_floor() and motor.facing != _facing_before and absf(velocity.x) > 60.0:
		Dust.spawn(get_parent(), feet, &"dash")
		_sprite.scale = SKID_SQUASH
	_facing_before = motor.facing
	if motor.state in [&"roll", &"backhop", &"dash"] and motor.state != state_before:
		Dust.spawn(get_parent(), feet, &"dash")

	if is_on_floor() and motor.state == &"run":
		_run_dust_time -= delta
		if _run_dust_time <= 0.0:
			Dust.spawn(get_parent(), feet, &"run")
			_run_dust_time = RUN_DUST_INTERVAL
	else:
		_run_dust_time = 0.0

	if motor.state in [&"roll", &"backhop", &"dash", &"plunge"] or is_zipping():
		_afterimage_time -= delta
		if _afterimage_time <= 0.0:
			Afterimage.spawn(get_parent(), _sprite)
			_afterimage_time = AFTERIMAGE_INTERVAL
	else:
		_afterimage_time = 0.0


## A dash that meets a cracked wall goes through it: the Bête's horn.
func _charge_through_wall() -> void:
	var ahead := global_position + Vector2(motor.facing * (BODY_SIZE.x / 2.0 + 4.0), -BODY_SIZE.y / 2.0)
	for wall: BreakableWall in get_parent().find_children("*", "BreakableWall", true, false):
		if not wall.heavy and Rect2(wall.global_position, wall.size()).has_point(ahead):
			wall.shatter()


## The Bailli's iron ball: where she comes down the floor shakes, the Redites round her are
## struck, and a cracked slab under her feet gives way.
func _land_heavy() -> void:
	var feet := global_position + Vector2(0, BODY_SIZE.y / 2.0)
	Shockwave.spawn(get_parent(), feet, PLUNGE_COLOR, PLUNGE_RING, PLUNGE_DAMAGE, Combat.ENEMY)
	Dust.spawn(get_parent(), feet, &"land")
	GameFeel.shake(6.0, 0.3)
	GameFeel.hit_stop(0.06)
	Sound.play(&"slam")
	for slab: BreakableWall in get_parent().find_children("*", "BreakableWall", true, false):
		if slab.heavy and Rect2(slab.global_position, slab.size()).grow(2.0).has_point(feet + Vector2(0, 2)):
			slab.shatter()


## Still for a scene (physics off): turned towards global x `toward`, upright, in `pose`.
func stand_facing(toward: float, pose := &"idle") -> void:
	velocity = Vector2.ZERO
	if toward != global_position.x:
		motor.facing = signf(toward - global_position.x)
	_sprite.flip_h = motor.facing < 0
	_sprite.rotation = 0.0
	_place_sprite(false)
	_sprite.play(pose)


func _animate() -> void:
	_sprite.flip_h = motor.facing < 0
	var rolling := motor.state == &"roll"
	_place_sprite(rolling)
	if rolling:
		_sprite.rotation = motor.roll_progress() * TAU * motor.roll_dir
	elif is_on_floor() and motor.state == &"run":
		_sprite.rotation = RUN_LEAN * motor.facing * absf(velocity.x) / Tuning.PHYS.runSpeed
	var animation := _current_animation()
	if _sprite.animation != animation:
		_sprite.play(animation)


func _current_animation() -> StringName:
	var overriding := _overriding_animation()
	if overriding != &"":
		return overriding
	# Moving off cuts a landing short.
	if _sprite.is_playing() and _sprite.animation in ONE_SHOTS:
		if is_on_floor() and motor.state != &"run":
			return _sprite.animation
	if motor.state == &"wall":
		return &"fall"  # the hero strips have no wall slide
	if motor.state in [&"backhop", &"dash"]:
		return &"jump"
	if motor.state == &"plunge":
		return &"fall"
	return motor.state


## The harpoon flies on its own button; thrown again while a Redite hangs on it, it flings it.
func _throw_harpoon(input: MotorInput, delta: float) -> void:
	var pressed := Input.is_action_just_pressed(&"harpoon")
	var free_hands := not _locked() and not moveset().busy() and motor.state != &"roll" and _knockback_time <= 0.0 and not is_zipping()
	if pressed and free_hands and (not harpoon.busy() or harpoon.holding()):
		harpoon.start(input)
		_sprite.play(harpoon.animation())
		_sprite.frame = 0
	harpoon.tick(delta, input, false, false, false)


func _overriding_animation() -> StringName:
	if _hard_landing_left > 0.0:
		return &"crouch"
	if _technique_left > 0.0:
		return &"sword_crouch"
	if _knockback_time > 0.0:
		return &"hurt"
	if moveset().busy() and moveset().animation() != &"":
		return moveset().animation()
	if harpoon.busy() and harpoon.animation() != &"":
		return harpoon.animation()
	if is_parrying() or (_sprite.animation == &"parry" and _sprite.is_playing()):
		return &"parry"
	if motor.state == &"roll":
		return &"roll"
	return &""


## Lays a hand on the nearest stunned Redite within reach, if any.
func _deliver_nearest() -> void:
	var near := get_tree().get_nodes_in_group(&"enemy").filter(func(enemy: Node) -> bool:
		return enemy is Enemy and enemy.can_be_delivered() and enemy.global_position.distance_to(global_position) <= Enemy.MERCY_REACH)
	if near.is_empty():
		return
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
	var redite: Enemy = near[0]
	redite.deliver()
	ImpactFx.spawn(get_parent(), redite.global_position, Enemy.MERCY_COLOR, 24.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "+1 Cire", Color(2.0, 1.4, 0.9), 10)
	if arsenal.has_skill(&"main_tendue"):
		health.heal(OPEN_HAND_HEAL * (2 if arsenal.has_skill(&"grace") else 1))
	if arsenal.has_skill(&"offrande"):
		BronzeCoin.scatter(get_parent(), redite.global_position, redite.bronze)
	if arsenal.wears(&"echo") and arsenal.flask_sips < arsenal.flask_capacity():
		arsenal.flask_sips += 1
		arsenal.changed.emit()
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -40), "+1 gorgée", DRINK_COLOR, 10)
	if arsenal.has_skill(&"vepres"):
		Shockwave.spawn(get_parent(), redite.global_position, Enemy.MERCY_COLOR, 80.0, 1, Combat.ENEMY, {stun = 1.5})
		Sound.play(&"bell", 0.0, -6.0)


## Busy with something else than fighting: landing hard, drinking, a technique.
func _locked() -> bool:
	return _hard_landing_left > 0.0 or _drinking_left > 0.0 or _technique_left > 0.0


## Spends a third of the Ferveur on the technique held ready (see Techniques).
func _use_technique() -> void:
	var id := arsenal.technique
	if id == &"" or moveset().busy() or motor.state == &"roll" or is_zipping():
		return
	var cost := technique_cost()
	if fervour < cost:
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -22), "Pas assez de Ferveur", Color(0.8, 0.7, 0.6), 11)
		return
	fervour -= cost
	var tint: Color = Techniques.ALL[id].color
	var power := final_damage(&"technique", TECHNIQUE_DAMAGE * (1.4 if arsenal.has_skill(&"maitrise") else 1.0) * (1.3 if arsenal.has_skill(&"illumination") else 1.0))
	_technique_left = TECHNIQUE_TIME
	match id:
		&"glas":
			Shockwave.spawn(get_parent(), global_position + Vector2(0, BODY_SIZE.y / 2.0), tint, 90.0, power, Combat.ENEMY, {stun = 1.5})
			Sound.play(&"bell")
			GameFeel.shake(6.0, 0.3)
		&"gravite":
			GravityWell.spawn(get_parent(), global_position + Vector2(motor.facing * 56.0, -6.0), 100.0, power, tint, 0.9)
		&"tourbillon":
			GravityWell.spawn(get_parent(), global_position, 110.0, power, tint, 0.45, false)
			Sound.play(&"lash")
	ImpactFx.spawn(get_parent(), global_position, tint, 30.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -26), Techniques.ALL[id].name, tint, 11)
	GameFeel.hit_stop(0.06)


func technique_cost() -> float:
	return Techniques.COST * (SHORT_BREATH if arsenal.has_skill(&"souffle_court") else 1.0)


func is_drinking() -> bool:
	return _drinking_left > 0.0


func _start_drinking() -> void:
	if not is_on_floor() or arsenal.flask_sips <= 0 or health.hp >= health.max_hp or moveset().busy() or motor.state == &"roll":
		return
	_drinking_left = DRINK_TIME * (0.5 if arsenal.wears(&"gorgee_vive") else 1.0)
	Sound.play(&"pickup", 0.0, -8.0)


func _drink(delta: float) -> void:
	_drinking_left -= delta
	_sprite.modulate = Color.WHITE.lerp(DRINK_COLOR, 0.5 + 0.5 * sin(_drinking_left * 30.0))
	if _drinking_left > 0.0:
		return
	_sprite.modulate = Color.WHITE
	var amount := ceili(health.max_hp * (SOURCE_SIP if arsenal.has_skill(&"source_vive") else GENEROUS_SIP if arsenal.has_skill(&"gorgee") else SIP_HEAL) * (1.0 - arsenal.felure_ratio() * Arsenal.FELURE_POWER))
	health.heal(amount)
	arsenal.flask_sips -= 1
	arsenal.changed.emit()
	ImpactFx.spawn(get_parent(), global_position, DRINK_COLOR, 22.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -22), "+%d" % amount, DRINK_COLOR)
	Sound.play(&"gigan", 0.0, -6.0)


## The end of the fall into the chasm: a crater of dust, the ground shakes, and Ysolde stays down
## on one knee for a moment before the player gets her back.
func _land_hard(feet: Vector2) -> void:
	dropped_in = false
	_hard_landing_left = HARD_LANDING
	_sprite.scale = LAND_SQUASH * Vector2(1.2, 0.8)
	for i in 3:
		Dust.spawn(get_parent(), feet + Vector2((i - 1) * 10.0, 0.0), &"land")
	ImpactFx.spawn(get_parent(), feet, Color(1.4, 1.3, 1.2), 36.0)
	GameFeel.shake(7.0, 0.45)
	GameFeel.hit_stop(0.12)
	Sound.play(&"slam", 0.0)


func _play_once(animation: StringName) -> void:
	if _overriding_animation() != &"":
		return
	_sprite.play(animation)
	_sprite.frame = 0
