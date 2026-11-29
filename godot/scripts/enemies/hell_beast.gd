class_name HellBeast
extends Boss
## Boss — la Bête de Cierge, the sacristan who let the chapel burn. Phase I: a breath of fireballs
## and a column of fire where Ysolde stands (a glowing mark warns first). Phase II: a wider breath,
## three columns, and a charge across the chapel. Phase III (with three phases), burning blue: fire rains from the
## vault and the columns march out from it in a wave.

const WALK_SPEED := 38.0
const REST := 1.1
const BREATH_WINDUP := 0.7
const BREATH_SPREAD := 0.25
const FIREBALL_SPEED := 190.0
const FIREBALL_DAMAGE := 14
const PILLAR_WINDUP := 0.8
const PILLAR_GAP := 56.0
const CHARGE_WINDUP := 0.55
const CHARGE_SPEED := 230.0
const CHARGE_TIME := 0.9
const RAIN_WINDUP := 0.8
const RAIN_DROPS := 7
const RAIN_HEIGHT := 170.0
const RAIN_SPEED := 170.0
const WAVE_PILLARS := 5
const FIRE_COLOR := Color(2.4, 1.0, 0.3)
const BLUE_FIRE := Color(0.6, 1.3, 2.8)
const DIR := "res://assets/gothicvania/hell_beast/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true},
	{name = &"breath", texture = load(DIR + "breath.png"), count = 4, fps = 6.0, loop = false},
	{name = &"ignite", texture = load(DIR + "burn.png"), count = 6, take = 4, fps = 6.0, loop = false},
]
const BODY_HEIGHT := 48.0
const TITLE := "La Bête de Cierge"
const LAST_WORDS := "Je devais souffler les cierges. J'ai couru aux cris du marais, et la chapelle a brûlé derrière moi."
## The attacks it cycles through, per phase.
const ATTACKS := [[&"breath", &"pillars"], [&"breath", &"charge", &"pillars"], [&"rain", &"charge", &"breath", &"pillars"]]

var state := &"rest"
var _state_left := REST
var _charge_dir := 1.0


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
	return "Sacristain de la chapelle brûlée"


func intro_lines() -> Array:
	return [
		[TITLE, "Ysolde… la petite sonneuse. Tu viens encore souffler mes cierges ?"],
		[BossIntro.YSOLDE, "Tu étais le sacristain. Tu as laissé brûler la chapelle."],
		[TITLE, "J'ai gardé la flamme. Trois cents nuits. Elle ne s'éteindra pas pour toi."],
	]


func phase_looks() -> Array:
	return [
		{tint = Color.WHITE, scale = 1.0, aura = null},
		{tint = Color(1.35, 0.95, 0.8), scale = 1.12, aura = FIRE_COLOR},
		{tint = Color(0.75, 0.9, 1.5), scale = 1.25, aura = BLUE_FIRE},
	]


func fire_color() -> Color:
	return BLUE_FIRE if phase == 3 else FIRE_COLOR


func _fight(delta: float) -> void:
	_state_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var toward := signf(player.global_position.x - global_position.x)
	match state:
		&"rest":
			_sprite.flip_h = toward < 0.0
			if _state_left <= 0.0:
				_begin(next_attack(ATTACKS[phase - 1]), player, toward)
		&"breath":
			if _state_left <= 0.0:
				var mouth := global_position + Vector2(toward * 22.0, -14.0)
				var aim := (player.global_position - mouth).normalized()
				var count := 3 if phase == 1 else 5
				Sound.play(&"fire")
				for i in count:
					Projectile.shoot(get_parent(), mouth, aim.rotated((i - (count - 1) / 2.0) * BREATH_SPREAD) * FIREBALL_SPEED, FIREBALL_DAMAGE, Combat.PLAYER, fire_color(), Projectile.Look.FIREBALL)
				_rest()
		&"charge_windup":
			_sprite.flip_h = _charge_dir < 0.0
			if _state_left <= 0.0:
				state = &"charge"
				_state_left = CHARGE_TIME
				_sprite.speed_scale = 2.5
				Sound.play(&"roar", 0.1, -4.0)
		&"charge":
			if _state_left <= 0.0 or is_on_wall():
				if is_on_wall():
					GameFeel.shake(5.0, 0.3)
					Sound.play(&"slam", 0.0)
				_sprite.speed_scale = 1.0
				_rest()
		&"pillars", &"rain":
			if _state_left <= 0.0:
				if state == &"rain":
					_rain(player)
				_rest()


func _begin(attack: StringName, player: Player, toward: float) -> void:
	state = attack
	var feet_y := player.global_position.y + Player.BODY_SIZE.y / 2.0
	match attack:
		&"breath":
			_state_left = BREATH_WINDUP
			_sprite.play(&"breath")
		&"charge":
			state = &"charge_windup"
			_state_left = CHARGE_WINDUP
			_charge_dir = toward if toward != 0.0 else 1.0
			_flash_left = CHARGE_WINDUP * 0.5
		&"rain":
			_state_left = RAIN_WINDUP
			_sprite.play(&"ignite")
		&"pillars":
			_state_left = PILLAR_WINDUP
			_sprite.play(&"ignite")
			if phase == 3:
				# A wave: the columns march out from the Bête on both sides, one after the other.
				for i in WAVE_PILLARS:
					for side in [-1.0, 1.0]:
						FirePillar.raise(get_parent(), Vector2(global_position.x + side * (i + 1) * PILLAR_GAP * 0.8, feet_y), PILLAR_WINDUP * 0.6 + i * 0.18)
				_state_left += WAVE_PILLARS * 0.18
				return
			var count := 1 if phase == 1 else 3
			for i in count:
				FirePillar.raise(get_parent(), Vector2(player.global_position.x + (i - (count - 1) / 2.0) * PILLAR_GAP, feet_y), PILLAR_WINDUP)


## Fireballs drop from the vault around Ysolde, one roughly above her.
func _rain(player: Player) -> void:
	Sound.play(&"fire")
	for i in RAIN_DROPS:
		var x := player.global_position.x + (i - (RAIN_DROPS - 1) / 2.0) * 34.0 + randf_range(-8.0, 8.0)
		Projectile.shoot(get_parent(), Vector2(x, player.global_position.y - RAIN_HEIGHT - i * 10.0), Vector2(0, RAIN_SPEED), FIREBALL_DAMAGE, Combat.PLAYER, fire_color(), Projectile.Look.FIREBALL)


func _rest() -> void:
	state = &"rest"
	_state_left = REST * (1.0 - 0.2 * (phase - 1))
	_sprite.play(&"idle")


func _fight_velocity() -> float:
	match state:
		&"charge":
			return _charge_dir * CHARGE_SPEED
		&"rest":
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return 0.0
			return signf(player.global_position.x - global_position.x) * WALK_SPEED * (1.0 + 0.3 * (phase - 1))
	return 0.0


func _on_stagger() -> void:
	_sprite.speed_scale = 1.0
	_rest()
