class_name Nightmare
extends Boss
## Boss — la Jument de Minuit, the hearse mare of the lower town. She rears (the telegraph), then
## gallops straight across the street until she hits a wall and staggers, open to blows. Phase II,
## spectral: fire rises in her wake and she stamps the cobbles into a ring. Phase III (with three phases), ghostly
## blue: she gallops back at once after a crash, and spits a fan of blue fire.

const REST := 1.0
const REAR := 0.7
const GALLOP := 250.0
const CRASH := 0.9
const TRAIL_GAP := 48.0
const TRAIL_WARNING := 0.45
const STAMP_RING := 100.0
const STAMP_DAMAGE := 16
const EMBERS := 5
const EMBER_SPEED := 170.0
const EMBER_SPREAD := 0.22
const EMBER_DAMAGE := 14
const SPECTRE := Color(1.0, 0.6, 2.2)
const GHOST_FIRE := Color(0.5, 1.4, 2.6)
const DIR := "res://assets/gothicvania/nightmare/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 4, fps = 6.0, loop = true},
	{name = &"rear", texture = load(DIR + "idle.png"), count = 4, fps = 10.0, loop = true},
	{name = &"gallop", texture = load(DIR + "gallop.png"), count = 4, fps = 12.0, loop = true},
]
const BODY_HEIGHT := 56.0
const TITLE := "La Jument de Minuit"
## What follows each rear, per phase.
const ATTACKS := [[&"gallop"], [&"gallop", &"stamp"], [&"gallop", &"embers", &"gallop", &"stamp"]]

var state := &"rest"
var direction := -1.0
var _state_left := REST
var _last_trail_x := INF
var _attack := 0
var _next := &"gallop"
var _return_gallop := false


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	Sound.play(&"roar", 0.0)


func title() -> String:
	return TITLE


func epithet() -> String:
	return "Jument du corbillard"


func intro_lines() -> Array:
	return [
		[BossIntro.YSOLDE, "La jument du corbillard… C'est toi qui as tiré Aubin hors du marais."],
		[TITLE, "Cent fois je l'ai ramené. Cent fois tu as pleuré sur la paille."],
		[TITLE, "Laisse-moi courir, sonneuse. La nuit est à moi."],
		[BossIntro.YSOLDE, "Pas celle-ci."],
	]


func phase_looks() -> Array:
	return [
		{tint = Color.WHITE, scale = 1.0, aura = null},
		{tint = Color(1.2, 0.9, 1.35), scale = 1.1, aura = SPECTRE},
		{tint = Color(0.65, 0.8, 1.6), scale = 1.2, aura = GHOST_FIRE},
	]


func _fight(delta: float) -> void:
	_state_left -= delta
	match state:
		&"rest":
			_face_player()
			if _state_left <= 0.0:
				var attacks: Array = ATTACKS[phase - 1]
				_next = attacks[_attack % attacks.size()]
				_attack += 1
				_enter(&"rear", REAR)
		&"rear":
			if _state_left <= 0.0:
				_strike(_next)
		&"gallop":
			if phase > 1 and absf(global_position.x - _last_trail_x) >= TRAIL_GAP:
				_last_trail_x = global_position.x
				FirePillar.raise(get_parent(), global_position + Vector2(0, BODY_HEIGHT / 2.0), TRAIL_WARNING)
			if is_on_wall():
				_enter(&"crash", CRASH)
				GameFeel.shake(5.0, 0.3)
				Sound.play(&"slam", 0.0)
		&"crash":
			if _state_left <= 0.0:
				# The third form turns round at once and gallops back, once.
				if phase == 3 and not _return_gallop:
					_return_gallop = true
					direction = -direction
					_next = &"gallop"
					_enter(&"rear", REAR * 0.5)
				else:
					_return_gallop = false
					_enter(&"rest", REST * (1.0 - 0.2 * (phase - 1)))
		&"stamp", &"embers":
			if _state_left <= 0.0:
				_enter(&"rest", REST * (1.0 - 0.2 * (phase - 1)))
	# The strips face left.
	_sprite.flip_h = direction > 0.0
	var animation: StringName = {&"rest": &"idle", &"rear": &"rear", &"gallop": &"gallop", &"crash": &"idle", &"stamp": &"idle", &"embers": &"rear"}[state]
	if _sprite.animation != animation:
		_sprite.play(animation)


func _strike(attack: StringName) -> void:
	match attack:
		&"gallop":
			_enter(&"gallop", 0.0)
			_last_trail_x = global_position.x
		&"stamp":
			_enter(&"stamp", 0.5)
			Shockwave.spawn(get_parent(), global_position + Vector2(0, BODY_HEIGHT / 2.0), SPECTRE, STAMP_RING, STAMP_DAMAGE, Combat.PLAYER)
			Sound.play(&"slam", 0.0)
			GameFeel.shake(6.0, 0.3)
		&"embers":
			_enter(&"embers", 0.6)
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return
			var mouth := global_position + Vector2(direction * 26.0, -16.0)
			var aim := (player.global_position - mouth).normalized()
			Sound.play(&"fire")
			for i in EMBERS:
				Projectile.shoot(get_parent(), mouth, aim.rotated((i - (EMBERS - 1) / 2.0) * EMBER_SPREAD) * EMBER_SPEED, EMBER_DAMAGE, Combat.PLAYER, GHOST_FIRE, Projectile.Look.FIREBALL)


func _fight_velocity() -> float:
	if state != &"gallop":
		return 0.0
	return direction * GALLOP * (1.0 + 0.15 * (phase - 1))


## A parry or a stunning blow stops the gallop where she stands.
func _on_stagger() -> void:
	_enter(&"crash", CRASH)


func _enter(next: StringName, seconds: float) -> void:
	state = next
	_state_left = seconds


func _face_player() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.x != global_position.x:
		direction = signf(player.global_position.x - global_position.x)
