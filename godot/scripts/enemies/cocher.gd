class_name Cocher
extends FlyingBoss
## Boss — le Cocher, who drove the hearse the night Aubin drowned and came too late; he still comes,
## every night, too late. He hovers over the black water of the pontoon. Phase I: swings his
## chained lanterns and throws their ghost-fire at Ysolde; breathes a cold wind ahead of him (his
## head flares first); rises, then swoops down at the place she stood. Phase II: lanterns rain from
## the dark, and every swoop comes twice. Phase III, burning cold: the hearse itself — he drops to
## her height and drives straight across the pontoon, ghost-fire rising in his wake.

const LANTERN_SPEED := 170.0
const LANTERN_SPREAD := 0.3
const LANTERN_DAMAGE := 12
const BREATH_DANGER_FRAME := 7
const BREATH_REACH := Vector2(110.0, 56.0)
const BREATH_DAMAGE := 14
const RAIN_LANTERNS := 6
const RAIN_HEIGHT := 160.0
const RAIN_SPEED := 150.0
const GHOST_FIRE := Color(0.5, 1.6, 2.6)
const HEARSE_WINDUP := 0.7
const HEARSE_SPEED := 300.0
const HEARSE_TIME := 1.3
const HEARSE_TRAIL_GAP := 40.0
const DIR := "res://assets/gothicvania/cocher/"
## The strips face left; `body_x` puts the hooded body over the anchor in each.
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true, body_x = 5},
	{name = &"swing", texture = load(DIR + "swing.png"), count = 8, take = 6, fps = 8.0, loop = false, body_x = 13},
	{name = &"breath", texture = load(DIR + "breath.png"), count = 11, fps = 12.0, loop = false, body_x = 37},
]
const BODY_HEIGHT := 60.0
const TITLE := "Le Cocher"

var _hearse_floor := 0.0
var _hearse_driving := false
var _last_trail_x := 0.0


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.scale = Vector2.ONE * phase_looks()[0].scale
	base_tint = phase_looks()[0].tint
	_sprite.play(&"idle")


func title() -> String:
	return TITLE


func epithet() -> String:
	return "Qui mène le corbillard"


func intro_lines() -> Array:
	return [
		[TITLE, "Qui va là ? Le corbillard est plein. Il est toujours plein."],
		[BossIntro.YSOLDE, "Tu es le Cocher. Ce soir-là, tu es arrivé trop tard."],
		[TITLE, "Trop tard. Chaque nuit, trop tard. Et toi, sonneuse… tu étais où ?"],
		[BossIntro.YSOLDE, "À la corde."],
	]


func phase_looks() -> Array:
	return [
		# Lifted: his black robe would vanish into the night of the marsh.
		{tint = Color(1.5, 1.45, 1.7), scale = 0.7, aura = null},
		{tint = Color(1.3, 1.6, 2.0), scale = 0.8, aura = GHOST_FIRE},
		{tint = Color(1.5, 1.3, 2.4), scale = 0.9, aura = GHOST_FIRE * 1.3},
	]


func attacks() -> Array:
	return [
		[&"swing", &"breath", &"swoop"],
		[&"rain", &"swoop", &"breath", &"swing", &"swoop"],
		[&"hearse", &"rain", &"swoop", &"breath", &"hearse", &"swing", &"swoop"],
	]


func _begin_attack(attack: StringName, _player: Player) -> void:
	match attack:
		&"swing", &"rain":
			_state_left = 0.75
			_sprite.play(&"swing")
		&"breath":
			_state_left = 11.0 / 12.0
			_sprite.play(&"breath")
			Sound.play(&"fire", 0.1, -6.0)
		&"hearse":
			_state_left = HEARSE_WINDUP
			_hearse_driving = false
			_hearse_floor = _player_feet(_player)
			_flash_left = HEARSE_WINDUP * 0.5
			Sound.play(&"roar", 0.0, -2.0)


func _attack_step(player: Player) -> void:
	match state:
		&"swing", &"rain":
			if _state_left <= 0.0:
				if state == &"rain":
					_rain(player)
				else:
					_throw_lanterns(player)
				rest()
		&"breath":
			if _sprite.frame >= BREATH_DANGER_FRAME:
				_blow()
			if _state_left <= 0.0:
				rest()
		&"hearse":
			_drive(player)


## The hearse: down to her height, then straight across, ghost-fire rising behind him.
func _drive(player: Player) -> void:
	if not _hearse_driving:
		velocity.y = (player.global_position.y - 8.0 - global_position.y) * 4.0
		if _state_left <= 0.0:
			_hearse_driving = true
			_state_left = HEARSE_TIME
			_last_trail_x = global_position.x
			GameFeel.shake(4.0, 0.3)
		return
	if absf(global_position.x - _last_trail_x) >= HEARSE_TRAIL_GAP:
		_last_trail_x = global_position.x
		FirePillar.raise(get_parent(), Vector2(global_position.x, _hearse_floor), 0.45, GHOST_FIRE)
	if _state_left <= 0.0:
		rest()


func _fight_velocity() -> float:
	if state == &"hearse":
		return _facing * HEARSE_SPEED if _hearse_driving else 0.0
	return super()


func _player_feet(player: Player) -> float:
	return player.global_position.y + Player.BODY_SIZE.y / 2.0


## Ghost-fire from his lanterns, a fan aimed at Ysolde.
func _throw_lanterns(player: Player) -> void:
	var hand := global_position + Vector2(_facing * 24.0, -10.0)
	var aim := (player.global_position - hand).normalized()
	var count := 3 if phase == 1 else 5
	Sound.play(&"fire")
	for i in count:
		Projectile.shoot(get_parent(), hand, aim.rotated((i - (count - 1) / 2.0) * LANTERN_SPREAD) * LANTERN_SPEED, LANTERN_DAMAGE, Combat.PLAYER, GHOST_FIRE, Projectile.Look.FIREBALL)


## Lanterns drop out of the dark around Ysolde, one roughly above her.
func _rain(player: Player) -> void:
	Sound.play(&"fire")
	for i in RAIN_LANTERNS:
		var x := player.global_position.x + (i - (RAIN_LANTERNS - 1) / 2.0) * 38.0 + randf_range(-8.0, 8.0)
		Projectile.shoot(get_parent(), Vector2(x, player.global_position.y - RAIN_HEIGHT - i * 12.0), Vector2(0, RAIN_SPEED), LANTERN_DAMAGE, Combat.PLAYER, GHOST_FIRE, Projectile.Look.FIREBALL)


## The cold wind ahead of him, while the breath is out of his mouth.
func _blow() -> void:
	var reach := Rect2(global_position + Vector2(_facing * BREATH_REACH.x / 2.0, 6.0) - BREATH_REACH / 2.0, BREATH_REACH)
	for body in Combat.overlapping(self, reach, Combat.PLAYER):
		if body is Player:
			body.hurt(BREATH_DAMAGE, global_position.x, self)
