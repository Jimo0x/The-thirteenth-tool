class_name Nightmare
extends Boss
## Boss — la Jument de Minuit, the hearse mare of the lower town. She rears (the telegraph), then
## gallops straight across the street until she hits a wall and staggers, open to blows. She is
## the night wind: before the wind she rears up on her hind legs, front hooves high, and screams;
## then she beats the air into a gust that throws Ysolde back and sends razors of black wind at
## her. Phase II, spectral: her crash against a wall looses a tornado of night back across the
## street, she calls up another, and stamps the cobbles into a ring. Phase III, ghostly blue: she
## gallops back at once after a crash, her breath is a gale of blades, and her scream puts out
## the light round Ysolde.

const REST := 1.0
const REAR := 0.7
const GALLOP := 250.0
const CRASH := 0.9
const TORNADO_SPEED := 110.0
const TORNADO_LIFE := 4.5
const GUST_PUSH := Vector2(280, -90)
const GUST_REACH := 220.0
const STAMP_RING := 100.0
const STAMP_DAMAGE := 16
const BLADES := 5
const BLADE_SPEED := 210.0
const BLADE_SPREAD := 0.2
const BLADE_DAMAGE := 13
const WIND := Color(0.95, 0.6, 1.9)  # wind and night: a dark violet glow
const REAR_ANGLE := 0.55
## Her hind hooves, from her middle: she rears up on them.
const HIND := 20.0
const SCREAM_ECLIPSE := 3.0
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
const LAST_WORDS := "Ils ont tiré le verrou sur moi. Moi, je l'aurais rattrapé."
const WIND_ATTACKS := [&"gust", &"gale", &"tornado"]
## What follows each rear, per phase.
const ATTACKS := [[&"gallop", &"gust"], [&"gallop", &"tornado", &"gallop", &"stamp"], [&"gallop", &"gale", &"tornado", &"gallop", &"gust"]]

var state := &"rest"
var direction := -1.0
var _state_left := REST
var _next := &"gallop"
var _return_gallop := false
var _rear := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	Sound.play(&"roar", 0.0)


func title() -> String:
	return TITLE


func last_words() -> String:
	return LAST_WORDS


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
				_next = next_attack(ATTACKS[phase - 1])
				_enter(&"rear", REAR)
				if _next in WIND_ATTACKS:
					_scream()
		&"rear":
			if _state_left <= 0.0:
				_strike(_next)
		&"gallop":
			if is_on_wall():
				_enter(&"crash", CRASH)
				GameFeel.shake(5.0, 0.3)
				Sound.play(&"slam", 0.0)
				if phase > 1:  # the wind she carried runs on without her
					_loose_tornado(-direction)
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
		&"stamp", &"gale", &"gust", &"tornado":
			if _state_left <= 0.0:
				_enter(&"rest", REST * (1.0 - 0.2 * (phase - 1)))
	# The strips face left.
	_sprite.flip_h = direction > 0.0
	_pose(delta)
	var animation: StringName = {&"rest": &"idle", &"rear": &"rear", &"gallop": &"gallop", &"crash": &"idle", &"stamp": &"idle", &"gale": &"rear", &"gust": &"rear", &"tornado": &"rear"}[state]
	if _sprite.animation != animation:
		_sprite.play(animation)


func _strike(attack: StringName) -> void:
	match attack:
		&"gallop":
			_enter(&"gallop", 0.0)
		&"stamp":
			_enter(&"stamp", 0.5)
			Shockwave.spawn(get_parent(), global_position + Vector2(0, BODY_HEIGHT / 2.0), SPECTRE, STAMP_RING, STAMP_DAMAGE, Combat.PLAYER)
			Sound.play(&"slam", 0.0)
			GameFeel.shake(6.0, 0.3)
		&"gale":
			_enter(&"gale", 0.6)
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return
			var mouth := global_position + Vector2(direction * 26.0, -16.0)
			var aim := (player.global_position - mouth).normalized()
			Sound.play(&"wings")
			for i in BLADES:
				_razor(mouth, aim.rotated((i - (BLADES - 1) / 2.0) * BLADE_SPREAD))
		&"gust":
			_enter(&"gust", 0.7)
			_gust()
		&"tornado":
			_enter(&"tornado", 0.6)
			_loose_tornado(direction)


## Up on her hind legs before the wind, front hooves high; down again as it goes.
func _pose(delta: float) -> void:
	var up := (state == &"rear" and _next in WIND_ATTACKS) or (state in WIND_ATTACKS and _state_left > 0.3)
	_rear = move_toward(_rear, REAR_ANGLE if up else 0.0, delta * (3.0 if up else 4.0))
	# The strips face left: facing left, her front is on the left and rises as she turns clockwise.
	var angle := -direction * _rear
	var hooves := Vector2(-direction * HIND * _sprite.scale.x, 0.0)
	_sprite.rotation = angle
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0) + hooves - hooves.rotated(angle)


## Her scream: a ring from her head and the street shakes; in her last form the light goes out.
func _scream() -> void:
	Sound.play(&"roar", 0.05, 3.0)
	GameFeel.shake(3.0, 0.5)
	Shockwave.spawn(get_parent(), global_position + Vector2(direction * 22.0, -30.0), WIND, 46.0, 0, 0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if phase == 3 and player != null:
		Eclipse.cast(get_parent(), player, SCREAM_ECLIPSE)


## A crescent of wind that cuts.
func _razor(from: Vector2, aim: Vector2) -> void:
	Projectile.shoot(get_parent(), from, aim * BLADE_SPEED, BLADE_DAMAGE, Combat.PLAYER, WIND, Projectile.Look.BLADE)


func _loose_tornado(toward: float) -> void:
	Tornado.spawn(get_parent(), global_position + Vector2(toward * 30.0, BODY_HEIGHT / 2.0), toward, TORNADO_SPEED * (1.0 + 0.2 * (phase - 2)), TORNADO_LIFE)


## She beats the air: Ysolde, if near, is thrown back, and razor wind flies low, mid and high.
func _gust() -> void:
	Sound.play(&"wings", 0.0, 2.0)
	GameFeel.shake(4.0, 0.3)
	Shockwave.spawn(get_parent(), global_position, WIND, 70.0, 0, 0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and absf(player.global_position.x - global_position.x) < GUST_REACH:
		var away := signf(player.global_position.x - global_position.x)
		player.launch(Vector2(away * GUST_PUSH.x, GUST_PUSH.y))
		Dust.spawn(get_parent(), player.global_position + Vector2(0, 14), &"dash")
	for height in [-28.0, -6.0, 16.0]:
		_razor(global_position + Vector2(direction * 26.0, height), Vector2(direction, 0))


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
