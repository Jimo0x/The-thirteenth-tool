class_name HellBeast
extends Enemy
## Mini-boss — la Bête de Cierge, the sacristan who let the chapel burn. It stalks Ysolde and
## alternates two telegraphed attacks: a breath of three fireballs, and columns of fire that rise
## where she stands (a glowing mark warns first). Below half health it is faster and raises three
## columns at once.

signal defeated

const WALK_SPEED := 38.0
const ENRAGED_SPEED := 62.0
const REST := 1.1
const BREATH_WINDUP := 0.7
const BREATH_SPREAD := 0.25
const FIREBALL_SPEED := 190.0
const FIREBALL_DAMAGE := 14
const PILLAR_WINDUP := 0.8
const PILLAR_GAP := 56.0
const FIRE_COLOR := Color(2.4, 1.0, 0.3)
const DIR := "res://assets/gothicvania/hell_beast/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true},
	{name = &"breath", texture = load(DIR + "breath.png"), count = 4, fps = 6.0, loop = false},
	{name = &"ignite", texture = load(DIR + "burn.png"), count = 6, take = 4, fps = 6.0, loop = false},
]
const BODY_HEIGHT := 48.0
const TITLE := "La Bête de Cierge"

var state := &"rest"
var _state_left := REST
var _next_attack := &"breath"


func _ready() -> void:
	super()
	add_to_group(&"boss")
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")
	Sound.play(&"roar", 0.0)


func title() -> String:
	return TITLE


func epithet() -> String:
	return "Sacristain de la chapelle brûlée"


func intro_lines() -> Array:
	return [
		[TITLE, "Ysolde… la petite sonneuse. Tu viens encore souffler mes cierges ?"],
		[BossIntro.YSOLDE, "Tu étais le sacristain. Tu as laissé brûler la chapelle."],
		[TITLE, "J'ai gardé la flamme. Trois cents nuits. Elle ne s'éteindra pas pour toi."],
	]


func enraged() -> bool:
	return health.hp * 2 < health.max_hp


func _think(delta: float) -> void:
	_state_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var toward := signf(player.global_position.x - global_position.x)
	match state:
		&"rest":
			_sprite.flip_h = toward < 0.0
			if _state_left <= 0.0:
				state = _next_attack
				_next_attack = &"pillars" if _next_attack == &"breath" else &"breath"
				if state == &"breath":
					_state_left = BREATH_WINDUP
					_sprite.play(&"breath")
				else:
					_state_left = PILLAR_WINDUP
					_sprite.play(&"ignite")
					var count := 3 if enraged() else 1
					for i in count:
						FirePillar.raise(get_parent(), Vector2(player.global_position.x + (i - (count - 1) / 2.0) * PILLAR_GAP, player.global_position.y + Player.BODY_SIZE.y / 2.0), PILLAR_WINDUP)
		&"breath":
			if _state_left <= 0.0:
				var mouth := global_position + Vector2(toward * 22.0, -14.0)
				var aim := (player.global_position - mouth).normalized()
				Sound.play(&"fire")
				for i in 3:
					Projectile.shoot(get_parent(), mouth, aim.rotated((i - 1) * BREATH_SPREAD) * FIREBALL_SPEED, FIREBALL_DAMAGE, Combat.PLAYER, FIRE_COLOR, Projectile.Look.FIREBALL)
				_rest()
		&"pillars":
			if _state_left <= 0.0:
				_rest()


func _rest() -> void:
	state = &"rest"
	_state_left = REST * (0.6 if enraged() else 1.0)
	_sprite.play(&"idle")


func _walk_velocity() -> float:
	if state != &"rest":
		return 0.0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return 0.0
	return signf(player.global_position.x - global_position.x) * (ENRAGED_SPEED if enraged() else WALK_SPEED)


func _on_stagger() -> void:
	_rest()


func _die() -> void:
	defeated.emit()
	GameFeel.hit_stop(0.25)
	GameFeel.shake(6.0, 0.5)
	super()
