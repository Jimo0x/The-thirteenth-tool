class_name Prieur
extends FlyingBoss
## Boss — le Prieur Ailé: Bertrand Fondeur, Ysolde's father, who cast the Veuve with the stolen
## Clou de Vesprée in her bronze. He keeps the bell from his daughter, because he knows what it
## cost. Phase I: molten bronze rains over Ysolde; the bell tolls a ring all round him; a swoop.
## Phase II: moulds of bronze open under her and on either side, and he swoops twice. Phase III,
## glowing like the furnace: the Twelve Strokes — twelve tolls, each raising bronze a step
## further across the chamber, the twelfth a ring that fills it.

const BRONZE := Color(2.4, 1.5, 0.6)
const DROP_SPEED := 170.0
const DROP_DAMAGE := 12
const DROP_HEIGHT := 170.0
const DROP_GAP := 34.0
const TOLL_RADIUS := [96.0, 120.0, 140.0]
const TOLL_DAMAGE := 12
const MOULD_WINDUP := 0.8
const MOULD_GAP := 48.0
const STROKES := 12
const STROKE_TIME := 0.32
const DIR := "res://assets/gothicvania/cocher/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true, body_x = 5},
	{name = &"swing", texture = load(DIR + "swing.png"), count = 8, take = 6, fps = 8.0, loop = false, body_x = 13},
]
const BODY_HEIGHT := 60.0
const TITLE := "Le Prieur Ailé"
## His music: the belfry's own clock, then the fight hardens.
const TRACKS: Array[StringName] = [&"belfry", &"hell_beast_3", &"nightmare"]

var _strokes_left := 0
var _stroke_at := 0.0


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
	return "Qui fondit la Veuve"


func intro_lines() -> Array:
	return [
		[TITLE, "Redescends, Ysolde. Il n'y a rien pour toi en haut."],
		[BossIntro.YSOLDE, "Père ?"],
		[TITLE, "J'ai volé le Clou pour que la cloche chante juste. Elle a chanté ce que tu lui as demandé."],
		[TITLE, "Trois cents nuits que je la garde de toi. Je la garderai encore."],
		[BossIntro.YSOLDE, "Alors garde-la bien. Je la sonnerai quand même."],
	]


func phase_looks() -> Array:
	return [
		{tint = Color(1.6, 1.25, 0.8), scale = 0.85, aura = null},
		{tint = Color(1.9, 1.35, 0.7), scale = 0.95, aura = BRONZE},
		{tint = Color(2.3, 1.4, 0.6), scale = 1.05, aura = BRONZE * 1.3},
	]


func music_track() -> StringName:
	return TRACKS[phase - 1]


func attacks() -> Array:
	return [
		[&"bronze", &"toll", &"swoop"],
		[&"mould", &"swoop", &"bronze", &"toll", &"swoop"],
		[&"strokes", &"bronze", &"swoop", &"mould", &"toll", &"strokes", &"swoop"],
	]


func _begin_attack(attack: StringName, player: Player) -> void:
	match attack:
		&"bronze", &"toll":
			_state_left = 0.75
			_sprite.play(&"swing")
		&"mould":
			_state_left = MOULD_WINDUP + 0.4
			_flash_left = 0.2
			_open_moulds(player)
		&"strokes":
			_strokes_left = STROKES
			_stroke_at = player.global_position.x
			_state_left = STROKE_TIME
			_flash_left = 0.4
			Sound.play(&"roar", 0.0, -2.0)


func _attack_step(player: Player) -> void:
	if state == &"strokes":
		velocity.y = -12.0
		if _state_left <= 0.0:
			_strike_stroke(player)
		return
	if _state_left > 0.0:
		return
	if state == &"bronze":
		_pour(player)
	elif state == &"toll":
		_toll(TOLL_RADIUS[phase - 1])
	rest()


## Molten bronze drips out of the dark in a line over Ysolde, one drop right above her.
func _pour(player: Player) -> void:
	var count := 5 + 2 * phase
	Sound.play(&"fire")
	for i in count:
		var x := player.global_position.x + (i - (count - 1) / 2.0) * DROP_GAP + randf_range(-6.0, 6.0)
		var at := Vector2(x, player.global_position.y - DROP_HEIGHT - absf(i - (count - 1) / 2.0) * 14.0)
		Projectile.shoot(get_parent(), at, Vector2(0, DROP_SPEED), DROP_DAMAGE, Combat.PLAYER, BRONZE, Projectile.Look.FIREBALL)


func _toll(radius: float) -> void:
	Sound.play(&"bell", 0.0, -2.0)
	GameFeel.shake(3.0, 0.25)
	Shockwave.spawn(get_parent(), global_position, BRONZE, radius, TOLL_DAMAGE, Combat.PLAYER)


## Bronze wells up where she stands and, from the second phase, a mould's width either side.
func _open_moulds(player: Player) -> void:
	var feet := Vector2(player.global_position.x, player.global_position.y + Player.BODY_SIZE.y / 2.0)
	FirePillar.raise(get_parent(), feet, MOULD_WINDUP, BRONZE)
	if phase == 1:
		return
	for i in range(1, 3):
		for side in [-1.0, 1.0]:
			FirePillar.raise(get_parent(), feet + Vector2(side * i * MOULD_GAP, 0), MOULD_WINDUP + i * 0.15, BRONZE)


## One of the Twelve Strokes: a toll, and bronze rising a step further from where she stood,
## back and forth across the chamber. The twelfth fills the chamber with its ring.
func _strike_stroke(player: Player) -> void:
	_strokes_left -= 1
	_state_left = STROKE_TIME
	var feet := player.global_position.y + Player.BODY_SIZE.y / 2.0
	var step := STROKES - _strokes_left
	var side := 1.0 if step % 2 == 0 else -1.0
	FirePillar.raise(get_parent(), Vector2(_stroke_at + side * ceili(step / 2.0) * MOULD_GAP, feet), 0.5, BRONZE)
	Sound.play(&"bell", 0.05, -10.0 + step * 0.6)
	if _strokes_left > 0:
		return
	_toll(TOLL_RADIUS[-1] * 1.5)
	rest()
