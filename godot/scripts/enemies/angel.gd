class_name Angel
extends FlyingBoss
## Boss — l'Ange du Vitrail, who watched over the bell rope from the stained glass and struck the
## hours. When Ysolde rang against the hour she came down out of the glass to keep the night from
## ending. She is the light of the window and its stars. Phase I: a fan of feathers like blades
## thrown at Ysolde; a ray of light from her hands that sweeps across where Ysolde stands (a thin
## gold line warns first); a swoop. Phase II: a halo of feathers flung all round, two rays crossing
## like shears, and swoops twice over. Phase III, all gold: the Judgement — she rises over the
## nave, flings a halo of feathers, and draws a constellation round Ysolde: its stars kindle one by
## one, then the lines between them burn.

const FEATHER_SPEED := 190.0
const FEATHER_SPREAD := 0.22
const FEATHER_DAMAGE := 11
const HALO_FEATHERS := 12
const LIGHT_WINDUP := 0.8
const BEAM_LENGTH := 320.0
const BEAM_SWEEP := 0.7
const BEAM_BURN := 0.6
const STARS := 7
const STAR_REACH := 120.0
const STAR_STEP := 0.12
const STAR_BURN := 0.35
const THROW_FRAME := 1
const LIGHT := Color(2.4, 2.1, 1.3)
const DIR := "res://assets/gothicvania/angel/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 8, fps = 9.0, loop = true, align = &"center"},
	{name = &"throw", texture = load(DIR + "attack.png"), count = 3, fps = 6.0, loop = false, align = &"center"},
]
const BODY_HEIGHT := 56.0
const TITLE := "L'Ange du Vitrail"
const LAST_WORDS := "Douze, toujours douze. Le treizième, sonneuse, ce n'est pas à moi de le compter."

var _thrown := false


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.scale = Vector2.ONE * phase_looks()[0].scale
	_sprite.play(&"idle")


func title() -> String:
	return TITLE


func last_words() -> String:
	return LAST_WORDS


func epithet() -> String:
	return "Qui gardait les heures"


func intro_lines() -> Array:
	return [
		[TITLE, "Onze coups, sonneuse. Encore un, et la nuit recommence."],
		[BossIntro.YSOLDE, "Et un de plus, elle finit."],
		[TITLE, "Personne ne sonne le treizième. Je suis descendue du vitrail pour y veiller."],
	]


func phase_looks() -> Array:
	return [
		{tint = Color.WHITE, scale = 0.85, aura = null},
		{tint = Color(1.3, 1.2, 0.95), scale = 0.95, aura = LIGHT},
		{tint = Color(1.6, 1.4, 0.9), scale = 1.05, aura = LIGHT * 1.2},
	]


## The angel is drawn facing Ysolde's side of the screen; mirrored, she looks the other way.
func faces_left() -> bool:
	return false


func attacks() -> Array:
	return [
		[&"feathers", &"light", &"swoop"],
		[&"halo", &"swoop", &"light", &"feathers", &"swoop"],
		[&"judgement", &"halo", &"swoop", &"light", &"feathers", &"judgement", &"swoop"],
	]


func _begin_attack(attack: StringName, player: Player) -> void:
	match attack:
		&"feathers", &"halo":
			_state_left = 0.5
			_thrown = false
			_sprite.play(&"throw")
		&"light":
			_state_left = LIGHT_WINDUP + 0.3
			_flash_left = 0.2
			_raise_light(player)
			_state_left += BEAM_BURN
		&"judgement":
			_state_left = _judgement(player)
			_flash_left = 0.4
			_sprite.play(&"throw")


func _attack_step(player: Player) -> void:
	if state == &"judgement":
		velocity.y = -20.0  # she rises over the nave while the light marches
		if _state_left <= 0.0:
			rest()
		return
	if state != &"light" and not _thrown and _sprite.frame >= THROW_FRAME:
		_thrown = true
		if state == &"halo":
			_halo()
		else:
			_feathers(player)
	if _state_left <= 0.0:
		rest()


func _feathers(player: Player) -> void:
	var aim := (player.global_position - global_position).normalized()
	var count := 5 if phase == 1 else 7
	Sound.play(&"lash", 0.1, -4.0)
	for i in count:
		Projectile.shoot(get_parent(), global_position, aim.rotated((i - (count - 1) / 2.0) * FEATHER_SPREAD) * FEATHER_SPEED, FEATHER_DAMAGE, Combat.PLAYER, LIGHT, Projectile.Look.BLADE)


func _halo() -> void:
	Sound.play(&"bell", 0.0, -4.0)
	for i in HALO_FEATHERS:
		Projectile.shoot(get_parent(), global_position, Vector2.from_angle(i * TAU / HALO_FEATHERS + _time) * FEATHER_SPEED * 0.8, FEATHER_DAMAGE, Combat.PLAYER, LIGHT, Projectile.Look.BLADE)


## A halo of feathers, then a constellation round Ysolde: stars kindle one after another, each
## line to the next drawn faint first, then all of them burn; returns how long it lasts.
func _judgement(player: Player) -> float:
	_halo()
	var centre := player.global_position
	var stars: Array[Vector2] = []
	var turn := randf() * TAU
	for i in STARS:
		var angle := turn + i * TAU / STARS * 2.0  # a star polygon: each line crosses the middle
		stars.append(centre + Vector2.from_angle(angle) * STAR_REACH * randf_range(0.7, 1.0))
	for i in STARS:
		var from := stars[i]
		var to := stars[(i + 1) % STARS]
		var angle := (to - from).angle()
		LightBeam.fire(get_parent(), from, angle, angle, from.distance_to(to), LIGHT_WINDUP + i * STAR_STEP, STAR_BURN, LIGHT).width = 6.0
	return LIGHT_WINDUP + STARS * STAR_STEP + STAR_BURN + 0.3


## A ray from her hands sweeping through where Ysolde stands; in the second phase two rays cross.
func _raise_light(player: Player) -> void:
	var aim := (player.global_position - global_position).angle()
	Sound.play(&"bell", 0.1, -6.0)
	LightBeam.fire(get_parent(), global_position, aim - BEAM_SWEEP, aim + BEAM_SWEEP, BEAM_LENGTH, LIGHT_WINDUP, BEAM_BURN, LIGHT)
	if phase > 1:
		LightBeam.fire(get_parent(), global_position, aim + BEAM_SWEEP, aim - BEAM_SWEEP, BEAM_LENGTH, LIGHT_WINDUP, BEAM_BURN, LIGHT)
