class_name Angel
extends FlyingBoss
## Boss — l'Ange du Vitrail, who watched over the bell rope from the stained glass and struck the
## hours. When Ysolde rang against the hour she came down out of the glass to keep the night from
## ending. Phase I: a fan of feathers like blades thrown at Ysolde; columns of light rising where
## she stands (a gold mark warns first); a swoop. Phase II: a halo of feathers flung all round, a
## wave of light marching out across the nave, and swoops twice over.

const FEATHER_SPEED := 190.0
const FEATHER_SPREAD := 0.22
const FEATHER_DAMAGE := 11
const HALO_FEATHERS := 12
const LIGHT_WINDUP := 0.8
const LIGHT_GAP := 54.0
const WAVE_COLUMNS := 4
const THROW_FRAME := 1
const LIGHT := Color(2.4, 2.1, 1.3)
const DIR := "res://assets/gothicvania/angel/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 8, fps = 9.0, loop = true, align = &"center"},
	{name = &"throw", texture = load(DIR + "attack.png"), count = 3, fps = 6.0, loop = false, align = &"center"},
]
const BODY_HEIGHT := 56.0
const TITLE := "L'Ange du Vitrail"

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
	]


## The angel is drawn facing Ysolde's side of the screen; mirrored, she looks the other way.
func faces_left() -> bool:
	return false


func attacks() -> Array:
	return [[&"feathers", &"light", &"swoop"], [&"halo", &"swoop", &"light", &"feathers", &"swoop"]]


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


func _attack_step(player: Player) -> void:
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


## Columns of light: one under Ysolde, then three; in the second phase a wave from her side.
func _raise_light(player: Player) -> void:
	var feet := Vector2(player.global_position.x, player.global_position.y + Player.BODY_SIZE.y / 2.0)
	if phase == 1:
		FirePillar.raise(get_parent(), feet, LIGHT_WINDUP, LIGHT)
		return
	for i in WAVE_COLUMNS:
		for side in [-1.0, 1.0]:
			FirePillar.raise(get_parent(), feet + Vector2(side * i * LIGHT_GAP, 0), LIGHT_WINDUP + i * 0.2, LIGHT)
	_state_left += WAVE_COLUMNS * 0.2
