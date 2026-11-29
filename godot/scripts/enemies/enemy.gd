class_name Enemy
extends CharacterBody2D
## A Redite: takes hits with a white flash and a shove, hurts the player on contact, burns, can be
## stunned, pulled and launched by the weapons, and bursts into sparks and Bronze at zero hp.

## `mercy`: delivered by Ysolde's hand rather than cut down.
signal died(mercy: bool)

const FLASH_TIME := 0.1
const HIT_SHOVE := 90.0
const SHOVE_DECAY := 600.0
const BURN_TICK := 0.5
const BURN_TIME := 3.0
const BURN_DAMAGE := 3
## A guard-breaking blow (axe chop, sword finisher) leaves a Redite reeling this long.
const GUARD_BREAK_STUN := 1.2
## The same blow throws the Redite back; thrown into a wall it takes WALL_DAMAGE and reels.
const KNOCK_SHOVE := 320.0
const WALL_DAMAGE := 12
const WALL_STUN := 0.8
## `paint` > 0 repaints the sprite along a three-colour ramp by brightness (a boss's palette).
const FLASH_SHADER := "shader_type canvas_item;\nuniform float flash = 0.0;\nuniform vec4 tint : source_color = vec4(1.0);\nuniform float paint = 0.0;\nuniform vec4 shadow : source_color;\nuniform vec4 mid : source_color;\nuniform vec4 light : source_color;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tvec3 lit = c.rgb * tint.rgb;\n\tfloat l = pow(clamp(dot(lit, vec3(0.3, 0.55, 0.15)) * 1.25, 0.0, 1.0), 0.6);\n\tvec3 ramp = l < 0.5 ? mix(shadow.rgb, mid.rgb, l * 2.0) : mix(mid.rgb, light.rgb, l * 2.0 - 1.0);\n\tCOLOR = vec4(mix(mix(lit, ramp * max(1.0, length(tint.rgb) / 1.732), paint), vec3(1.6), flash), c.a);\n}\n"
const DEATH_SPARK := preload("res://assets/gothicvania/fx/spark.png")
const BURN_TINT := Color(1.6, 0.8, 0.5)
const STUN_TINT := Color(0.8, 0.9, 1.5)
## A grab (the harpoon, a gravity well) hauls a Redite this fast and holds it stunned this long.
const YANK_SPEED := 380.0
## A stunned Redite within MERCY_REACH of Ysolde can be delivered: for a breath it remembers who
## it was (one of its ECHOES), then lies down for good.
const MERCY_REACH := 34.0
## Struck down, a small Redite does not fall at once: it holds still, darkened, for AT_BAY seconds
## while Ysolde chooses (Up delivers it, a blow finishes it); left alone, it falls. Blows landing in
## the first AT_BAY_GRACE seconds are the rest of the killing combo, not a choice.
const AT_BAY := 6.0
const AT_BAY_GRACE := 0.3
const AT_BAY_TINT := Color(0.62, 0.58, 0.72)
const MERCY_COLOR := Color(1.4, 1.5, 2.0)
const ECHOES := {
	&"hound": ["Le guet passe à minuit… je dois être à la porte.", "Il m'a appelé par mon nom. Il y a si longtemps."],
	&"ghost": ["Il a dit qu'il rentrerait avant les vêpres.", "Je peux descendre du rempart, maintenant ?"],
	&"fire_skull": ["J'ai tiré la corde, moi aussi. Avant toi.", "Ça ne brûle plus."],
	&"wolf": ["La montagne sentait la neige, cette nuit-là.", "Je me souviens du froid. C'était doux."],
	&"skeleton": ["Corentin m'avait promis une croix. Il n'a jamais eu le temps.", "On m'a enterré un mardi. Il pleuvait. C'était bien."],
	&"burning_ghoul": ["J'étais à la messe de neuf heures. Le Père chantait faux.", "J'ai voulu sauver la nappe de l'autel. Bête que j'étais."],
	&"chantre": ["Kyrie… je ne me rappelle plus la suite.", "Le Père chantait faux. Moi, juste. Ça n'a rien changé."],
	&"spider": ["…", "Le saule. Aubin y grimpait. Je le regardais."],
}
const GRAB_HOLD := 0.9
## Bronze is earned, not showered: a Redite drops this share of its `bronze`.
const BRONZE_SHARE := 0.5
const CANTICLE := 1.5
## A walker turns to face Ysolde only once she is this far to one side: right under or over it,
## it holds its heading instead of flipping every frame.
const TURN_DEADBAND := 12.0
## A walker hops a one-tile step in its way at this speed.
const STEP_HOP := 250.0

static var _flash_shader: Shader

@export var max_hp := 30
@export var contact_damage := 12
@export var bronze := 6
## Heavy Redites (mini-bosses) shrug off pulls and launches.
@export var heavy := false

var health := Health.new()
var _shove := 0.0
## Thrown by a guard-breaking blow, until the throw dies down or meets a wall.
var _knocked := false
var _mercy_hint: Label
var _flash_left := 0.0
var _stun_left := 0.0
var _burn_left := 0.0
var _burn_tick := 0.0
var _dead := false
## The colour the sprite is drawn in when nothing (burn, stun) overrides it; bosses change it
## as they evolve.
var base_tint := Color.WHITE
var _yank := Vector2.INF
var _yank_speed := YANK_SPEED
## Set by Game when Ysolde walks in: for this long the Redite stands as if it had not seen her.
var _calm_left := 0.0
var _at_bay_left := 0.0

@onready var _contact: Area2D = $Contact
@onready var _sprite: AnimatedSprite2D = $Sprite


func _init() -> void:
	collision_layer = 8
	collision_mask = 1
	add_to_group(&"enemy")


func _ready() -> void:
	var glow := get_node_or_null(^"Glow") as PointLight2D
	if glow != null:
		glow.texture = Ambience.light_texture()
	health.max_hp = max_hp
	health.hp = max_hp
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	_sprite.material = ShaderMaterial.new()
	_sprite.material.shader = _flash_shader


func take_hit(damage: int, from_x: float) -> void:
	if _dead:
		return
	# Not Health.damage(): its invulnerability frames would swallow a combo.
	health.hp = maxi(0, health.hp - damage)
	_flash_left = FLASH_TIME
	if not heavy:
		_shove = signf(global_position.x - from_x) * HIT_SHOVE
	_on_hit()
	if not health.is_dead():
		return
	if at_bay():
		if _at_bay_left < AT_BAY - AT_BAY_GRACE:
			_die()
		return
	if can_be_delivered_kind():
		_at_bay_left = AT_BAY
		_shove = 0.0
		velocity = Vector2.ZERO
		return
	_die()


func apply_effects(effects: Dictionary) -> void:
	if _dead:
		return
	if effects.get("burn", false):
		_burn_left = BURN_TIME
	if effects.has("stun"):
		stagger(effects.stun)
	if effects.get("guard_break", false):
		stagger(GUARD_BREAK_STUN)
	if heavy:
		return
	if effects.get("guard_break", false):
		_shove = signf(_shove) * KNOCK_SHOVE
		_knocked = true
	if effects.has("pull"):
		_shove = signf(effects.pull - global_position.x) * effects.get("pull_strength", 200.0)
	if effects.has("launch"):
		velocity.y = effects.launch
		stagger(0.5)


## Hauled to a global point, stunned on arrival. Heavy Redites do not budge.
func yank_to(point: Vector2, speed := YANK_SPEED) -> void:
	if heavy or _dead:
		return
	_yank = point
	_yank_speed = speed
	stagger(GRAB_HOLD)


func is_yanked() -> bool:
	return _yank != Vector2.INF


## The Bestiary entry: the script's file name (hound.gd -> &"hound").
func bestiary_id() -> StringName:
	return StringName(get_script().resource_path.get_file().get_basename())


## Off balance: it stops thinking and attacking for a while (a parry, a stunning blow).
## With the Cantique, Ysolde's Redites reel half as long again: time enough to deliver them.
func stagger(seconds: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player != null and player.arsenal.has_skill(&"cantique") and can_be_delivered_kind():
		seconds *= CANTICLE
	_stun_left = maxf(_stun_left, seconds)
	_on_stagger()


func is_stunned() -> bool:
	return _stun_left > 0.0


func is_dead() -> bool:
	return _dead


func _physics_process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	_stun_left = maxf(0.0, _stun_left - delta)
	if _dead:
		return
	if at_bay():
		_wait_at_bay(delta)
		return
	_tick_burn(delta)
	var tint := base_tint
	if _burn_left > 0.0:
		tint = BURN_TINT
	elif is_stunned():
		tint = STUN_TINT
	_sprite.material.set_shader_parameter(&"tint", tint)
	_sprite.material.set_shader_parameter(&"flash", 1.0 if _flash_left > 0.0 else 0.0)
	if is_yanked():
		_step_yank(delta)
		return
	_shove = move_toward(_shove, 0.0, SHOVE_DECAY * delta)
	_calm_left = maxf(0.0, _calm_left - delta)
	var idle := is_stunned() or _calm_left > 0.0
	if not idle:
		_think(delta)
	velocity.x = (0.0 if idle else _walk_velocity()) + _shove
	if _uses_gravity():
		velocity.y += Tuning.PHYS.gravity * delta
	move_and_slide()
	if _knocked:
		_check_wall_splat()
	if not is_stunned():
		_hurt_overlapping_player()
	_show_mercy_hint()


func at_bay() -> bool:
	return _at_bay_left > 0.0


func _wait_at_bay(delta: float) -> void:
	_at_bay_left -= delta
	_sprite.material.set_shader_parameter(&"tint", AT_BAY_TINT)
	_sprite.material.set_shader_parameter(&"flash", 1.0 if _flash_left > 0.0 else 0.0)
	_sprite.speed_scale = 0.0
	_show_mercy_hint()
	if _at_bay_left <= 0.0:
		_die()


## Holds still for `seconds`, as if it had not noticed her yet (Ysolde just came in).
func calm(seconds: float) -> void:
	_calm_left = seconds


## Ysolde when she is within `box` (half extents) and nothing solid hides her from it.
func spot_player(box: Vector2) -> Player:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return null
	var to_player := player.global_position - global_position
	if absf(to_player.x) > box.x or absf(to_player.y) > box.y:
		return null
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, Combat.WORLD, [get_rid(), player.get_rid()])
	return player if get_world_2d().direct_space_state.intersect_ray(query).is_empty() else null


## `heading` turned toward global x `x`, unless that is within TURN_DEADBAND.
func heading_to(x: float, heading: float) -> float:
	var gap := x - global_position.x
	return signf(gap) if absf(gap) > TURN_DEADBAND else heading


## There is floor to walk on `probe` px ahead: not a drop deeper than `depth` below the middle of
## the body (half of it below the feet), and no spikes, under its feet or standing on the floor.
func safe_ground_ahead(heading: float, probe: float, depth: float) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(heading * probe, 0)
	var at_feet := PhysicsPointQueryParameters2D.new()
	at_feet.position = from + Vector2(0, depth / 2.0 - 2.0)
	at_feet.collision_mask = Combat.HAZARD
	if not space.intersect_point(at_feet, 1).is_empty():
		return false
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, depth), Combat.WORLD | Combat.HAZARD, [get_rid()])
	var hit := space.intersect_ray(query)
	return not hit.is_empty() and not Combat.is_hazard(hit.collider)


## Walking into a wall no higher than one tile, it hops onto it. Returns true when it hopped.
func hop_step(heading: float) -> bool:
	if not is_on_floor() or not is_on_wall() or signf(get_wall_normal().x) == signf(heading):
		return false
	var above := Vector2(0, -Room.TILE - 2)
	if test_move(global_transform.translated(above), Vector2(heading * 4.0, 0)) or test_move(global_transform, above):
		return false
	velocity.y = -STEP_HOP
	return true


func _show_mercy_hint() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and can_be_delivered() and (at_bay() or player.global_position.distance_to(global_position) <= MERCY_REACH * 2.0)
	if near and _mercy_hint == null:
		_mercy_hint = Label.new()
		_mercy_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mercy_hint.add_theme_font_size_override(&"font_size", 9)
		_mercy_hint.modulate = MERCY_COLOR
		_mercy_hint.position = Vector2(-80, -44)
		_mercy_hint.size = Vector2(160, 12)
		add_child(_mercy_hint)
	if _mercy_hint != null:
		_mercy_hint.visible = near
		_mercy_hint.text = Lang.t("Haut : délivrer  ·  Frappe : tuer" if at_bay() else "Haut : délivrer")


func _check_wall_splat() -> void:
	if absf(_shove) < HIT_SHOVE:
		_knocked = false
		return
	if not is_on_wall():
		return
	_knocked = false
	_shove = 0.0
	ImpactFx.spawn(get_parent(), global_position + Vector2(-get_wall_normal().x * 10.0, 0.0), Color(1.8, 1.5, 1.2), 28.0)
	Sound.play(&"slam", 0.1, -4.0)
	GameFeel.shake(4.0, 0.2)
	GameFeel.hit_stop(0.06)
	take_hit(WALL_DAMAGE, global_position.x - get_wall_normal().x)
	stagger(WALL_STUN)


func _step_yank(delta: float) -> void:
	var to_point := _yank - global_position
	if to_point.length() <= _yank_speed * delta:
		_yank = Vector2.INF
		velocity = Vector2.ZERO
	else:
		velocity = to_point.normalized() * _yank_speed
	move_and_slide()
	if is_on_wall() or is_on_ceiling():
		_yank = Vector2.INF


func _tick_burn(delta: float) -> void:
	if _burn_left <= 0.0 or _dead:
		return
	_burn_left -= delta
	_burn_tick -= delta
	if _burn_tick > 0.0:
		return
	_burn_tick = BURN_TICK
	ImpactFx.spawn(get_parent(), global_position + Vector2(randf_range(-6, 6), randf_range(-8, 4)), Color(2.4, 0.9, 0.3), 4.0)
	take_hit(BURN_DAMAGE, global_position.x)


## Per-frame decisions of a subclass (skipped while stunned).
func _think(_delta: float) -> void:
	pass


## Horizontal velocity the subclass wants this frame.
func _walk_velocity() -> float:
	return 0.0


## Flyers override this to float.
func _uses_gravity() -> bool:
	return true


func _on_hit() -> void:
	pass


## A subclass drops whatever attack it was winding up.
func _on_stagger() -> void:
	pass


## The Redite can be delivered right now (stunned, small enough, still standing).
func can_be_delivered() -> bool:
	return (is_stunned() or at_bay()) and can_be_delivered_kind() and not _dead


## Small enough to be delivered at all (not heavy, not a boss).
func can_be_delivered_kind() -> bool:
	return not heavy and not is_in_group(&"boss")


## Laid to rest by Ysolde's hand: it says what it remembers, its soul climbs to a hole of white
## light (SoulAscent) and the body fades, without sparks or Bronze.
func deliver() -> void:
	_dead = true
	_at_bay_left = 0.0
	if _mercy_hint != null:
		_mercy_hint.queue_free()
	collision_layer = 0
	died.emit(true)
	var echoes: Array = ECHOES.get(bestiary_id(), ["Merci."])
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -34), echoes[randi() % echoes.size()], MERCY_COLOR, 10)
	Sound.play(&"gigan", 0.0, -2.0)
	SoulAscent.release(get_parent(), global_position)
	var fade := create_tween()
	fade.tween_property(self, "modulate", Color(2.0, 2.0, 2.4, 0.0), 1.2)
	fade.parallel().tween_property(self, "position:y", position.y - 14.0, 1.2)
	fade.tween_callback(queue_free)


func _die() -> void:
	_dead = true
	died.emit(false)
	var burst := Sprite2D.new()
	burst.texture = DEATH_SPARK
	burst.hframes = 7
	burst.scale = Vector2(2, 2)
	burst.modulate = Color(1.6, 1.3, 1.0)
	burst.material = Combat.additive()
	burst.global_position = global_position
	get_parent().add_child(burst)
	var tween := burst.create_tween()
	tween.tween_property(burst, "frame", 6, 0.3)
	tween.tween_callback(burst.queue_free)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var candle := player != null and player.arsenal.wears(&"aimant")
	BronzeCoin.scatter(get_parent(), global_position, ceili(bronze * BRONZE_SHARE * (1.5 if candle else 1.0)))
	Sound.play(&"enemy_die")
	queue_free()


func _hurt_overlapping_player() -> void:
	for body in _contact.get_overlapping_bodies():
		if body is Player:
			body.hurt(contact_damage, global_position.x, self)
