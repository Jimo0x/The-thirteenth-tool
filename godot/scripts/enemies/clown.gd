class_name Clown
extends Boss
## Boss — le Clown, ringmaster of the Chapiteau on the far shore. Phase I he plays his own act:
## he juggles knives that fall in arcs on Ysolde, and cartwheels across the ring until a wall
## stops him. From phase II he wears the faces of the bosses she has already beaten, one at a
## time and chosen at random: the mask fights as that boss would, with all it can do, on the
## Clown's own life. Every MASK_TIME, or when the mask falls to its knees, he takes it off.

const DIR := "res://assets/gothicvania/wizard/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 5, fps = 9.0, loop = true},
	{name = &"cast", texture = load(DIR + "cast.png"), count = 10, fps = 14.0, loop = false},
]
const BODY_HEIGHT := 48.0
const TITLE := "Le Clown"
const LAST_WORDS := "Rideau. Enfin, rideau."
## The faces he can wear: bestiary id -> scene. Only those Ysolde has beaten ("boss:<id>").
const MASKS := {
	&"cocher": "res://scenes/enemies/cocher.tscn",
	&"hell_beast": "res://scenes/enemies/hell_beast.tscn",
	&"nightmare": "res://scenes/enemies/nightmare.tscn",
	&"angel": "res://scenes/enemies/angel.tscn",
	&"prieur": "res://scenes/enemies/prieur.tscn",
}
const MASK_TIME := [0.0, 9.0, 6.5]
const BARE_TIME := 2.2
const FLYING_LIFT := 72.0
const MOTLEY := Color(1.25, 0.85, 1.25)
const REST := 1.1
const KNIVES := 3
const KNIFE_DAMAGE := 12
const KNIFE_GRAVITY := 420.0
const KNIFE_FLIGHT := 0.9
const CARTWHEEL := 230.0
const ATTACKS := [[&"knives", &"cartwheel"], [&"knives", &"cartwheel"], [&"knives", &"cartwheel", &"knives"]]

var state := &"rest"
var direction := -1.0
var mask: Boss
var _state_left := REST
var _bare_left := 0.0


## The faces Ysolde has given him to wear: those of the bosses she has beaten (all of them if
## nobody is keeping count, as in a test).
static func faces(tree: SceneTree) -> Array:
	var player := tree.get_first_node_in_group(&"player") as Player
	var beaten := MASKS.keys().filter(func(id: StringName) -> bool: return player != null and "boss:%s" % id in player.arsenal.found)
	return beaten if not beaten.is_empty() else MASKS.keys()


func _ready() -> void:
	super()
	random_patterns = true
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	base_tint = MOTLEY
	evolved.connect(func(_phase: int) -> void: _bare_left = BARE_TIME)


func title() -> String:
	return TITLE


func last_words() -> String:
	return LAST_WORDS


func epithet() -> String:
	return "Maître du Chapiteau"


func intro_lines() -> Array:
	return [
		[TITLE, "Approchez, approchez ! La sonneuse est venue voir le spectacle."],
		[BossIntro.YSOLDE, "Tu étais là, toutes ces nuits. Dans chacune d'elles."],
		[TITLE, "Le Cocher, la Jument, l'Ange, le Prieur… J'ai tenu tous les rôles, ma belle. C'est mon métier."],
		[TITLE, "Et ce soir, je les joue tous pour toi."],
	]


func phase_looks() -> Array:
	return [
		{tint = MOTLEY, scale = 1.0, aura = null},
		{tint = Color(1.4, 0.8, 0.9), scale = 1.1, aura = Color(2.0, 0.6, 1.4)},
		{tint = Color(0.9, 1.3, 1.4), scale = 1.2, aura = Color(0.6, 2.0, 1.6)},
	]


func music_track() -> StringName:
	return [&"town", &"nightmare_2", &"hell_beast_3"][phase - 1]


func _fight(delta: float) -> void:
	_state_left -= delta
	if phase > 1:
		_bare_left -= delta
		if _bare_left <= 0.0 and state == &"rest":
			put_on(faces(get_tree()).pick_random())
			return
	match state:
		&"rest":
			_face_player()
			if _state_left <= 0.0:
				_strike(next_attack(ATTACKS[phase - 1]))
		&"knives":
			if _state_left <= 0.0:
				_enter(&"rest", REST)
		&"cartwheel":
			_sprite.rotation += direction * delta * 14.0
			if is_on_wall():
				_sprite.rotation = 0.0
				GameFeel.shake(4.0, 0.25)
				Sound.play(&"slam", 0.1, -4.0)
				_enter(&"rest", REST)
	_sprite.flip_h = direction < 0.0
	var animation: StringName = &"cast" if state == &"knives" else &"idle"
	if _sprite.animation != animation:
		_sprite.play(animation)


func _strike(attack: StringName) -> void:
	match attack:
		&"knives":
			_enter(&"knives", 0.8)
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return
			Sound.play(&"swing", 0.15)
			for i in KNIVES:
				# Thrown up so as to come down on her, spread either side of where she stands.
				var target := player.global_position + Vector2((i - (KNIVES - 1) / 2.0) * 40.0, 0)
				var from := global_position + Vector2(0, -BODY_HEIGHT / 2.0)
				var flight := KNIFE_FLIGHT + i * 0.12
				var throw := Vector2((target.x - from.x) / flight, (target.y - from.y) / flight - KNIFE_GRAVITY * flight / 2.0)
				var knife := Projectile.shoot(get_parent(), from, throw, KNIFE_DAMAGE, Combat.PLAYER, Color(1.8, 1.8, 2.0), Projectile.Look.BLADE)
				knife.gravity = KNIFE_GRAVITY
		&"cartwheel":
			_enter(&"cartwheel", 0.0)
			Sound.play(&"lash", 0.1)


func _fight_velocity() -> float:
	return direction * CARTWHEEL * (1.0 + 0.15 * (phase - 1)) if state == &"cartwheel" else 0.0


func _on_stagger() -> void:
	_sprite.rotation = 0.0
	_enter(&"rest", REST)


## He steps behind the face of boss `id`: it fights in his place, on his life, until it kneels
## or MASK_TIME runs out.
func put_on(id: StringName) -> void:
	var worn: Boss = load(MASKS[id]).instantiate()
	worn.bronze = 0
	worn.random_patterns = true
	worn.phases = phases
	worn.max_hp = max_hp
	worn.position = position
	if worn is FlyingBoss:
		worn.position.y -= FLYING_LIFT
	else:
		var height: float = (worn.get_node(^"Shape").shape as RectangleShape2D).size.y
		worn.position.y += (BODY_HEIGHT - height) / 2.0
	get_parent().add_child(worn)
	# One life for both: the mask's blows land on the Clown.
	worn.health = health
	while worn.phase < phase:
		worn._evolve()
	worn.base_tint *= MOTLEY
	worn.knelt.connect(take_off)
	worn.died.connect(func(_mercy: bool) -> void: _fall_behind(worn))
	mask = worn
	_hide(true)
	FloatingText.spawn(get_parent(), worn.global_position + Vector2(0, -56), "Le Clown prend le visage : %s" % worn.title(), Color(2.0, 1.2, 1.8), 11)
	ImpactFx.spawn(get_parent(), worn.global_position, Color(2.0, 0.8, 1.6), 40.0)
	Sound.play(&"roar", 0.15)
	Sound.music(worn.music_track())
	get_tree().create_timer(MASK_TIME[phase - 1], false).timeout.connect(func() -> void:
		if mask == worn:
			take_off())


## The face comes off where it stood; if it was kneeling, he kneels in its place and rises in
## his next form.
func take_off() -> void:
	if mask == null:
		return
	var worn := mask
	var was_kneeling := worn.kneeling()
	mask = null
	position = Vector2(worn.position.x, position.y)
	ImpactFx.spawn(get_parent(), worn.global_position, Color(2.0, 0.8, 1.6), 40.0)
	worn.queue_free()
	_hide(false)
	_bare_left = BARE_TIME
	_enter(&"rest", REST)
	Sound.music(music_track())
	if was_kneeling:
		_kneel()


## The mask's last blow was his.
func _fall_behind(worn: Boss) -> void:
	mask = null
	position = Vector2(worn.position.x, position.y)
	_hide(false)
	_die()


## Behind a mask he is nowhere: not seen, not struck, not moving.
func _hide(hidden: bool) -> void:
	visible = not hidden
	process_mode = Node.PROCESS_MODE_DISABLED if hidden else Node.PROCESS_MODE_INHERIT
	collision_layer = 0 if hidden else Combat.ENEMY


func _enter(next: StringName, seconds: float) -> void:
	state = next
	_state_left = seconds


func _face_player() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.x != global_position.x:
		direction = signf(player.global_position.x - global_position.x)
