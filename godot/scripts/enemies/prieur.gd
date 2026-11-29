class_name Prieur
extends FlyingBoss
## Boss — le Prieur Ailé: Bertrand Fondeur, Ysolde's father, who cast the Veuve with the stolen
## Clou de Vesprée in her bronze. He keeps the bell from his daughter, because he knows what it
## cost. He fights with the night itself. Phase I: shadows slip out of his robe and hunt Ysolde;
## the bell tolls a ring all round him; a swoop. Phase II: lances of shadow cross the chamber from
## its walls at her height; he puts out the light, and in the dark only a circle round her is left
## while his shadows come; he swoops twice. Phase III: Midnight — the light dies and twelve tolls
## ring, each driving a lance of shadow from one wall then the other, the twelfth a ring that
## fills the chamber.

const BRONZE := Color(2.4, 1.5, 0.6)
const SHADOW := Color(0.9, 0.35, 1.8)
const SHADOWS := 3
const SHADOW_SPEED := 80.0
const SHADOW_TURN := 2.2
const SHADOW_DAMAGE := 12
const LANCE_WARNING := 0.7
const LANCE_BURN := 0.3
const LANCE_GAP := 30.0
const ECLIPSE := 5.0
const TOLL_RADIUS := [96.0, 120.0, 140.0]
const TOLL_DAMAGE := 12
const STROKES := 12
const STROKE_TIME := 0.32
const DIR := "res://assets/gothicvania/cocher/"
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true, body_x = 5},
	{name = &"swing", texture = load(DIR + "swing.png"), count = 8, take = 6, fps = 8.0, loop = false, body_x = 13},
]
const BODY_HEIGHT := 60.0
const TITLE := "Le Prieur Ailé"
const LAST_WORDS := "J'ai mis le Clou dans le bronze pour qu'elle porte jusqu'aux morts. Ma fille… c'est toi qu'elle a entendue."
## His music: the belfry's own clock, then the fight hardens.
const TRACKS: Array[StringName] = [&"prieur", &"prieur_2", &"prieur_3"]

var _strokes_left := 0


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


func last_words() -> String:
	return LAST_WORDS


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
		[&"shadows", &"toll", &"swoop"],
		[&"lances", &"swoop", &"eclipse", &"toll", &"lances", &"swoop"],
		[&"strokes", &"shadows", &"swoop", &"lances", &"toll", &"eclipse", &"strokes", &"swoop"],
	]


func _begin_attack(attack: StringName, player: Player) -> void:
	match attack:
		&"shadows", &"toll":
			_state_left = 0.75
			_sprite.play(&"swing")
		&"lances":
			_state_left = LANCE_WARNING + LANCE_BURN + 0.4
			_flash_left = 0.2
			_cast_lances(player)
		&"eclipse":
			_state_left = 1.2
			_flash_left = 0.5
			Eclipse.cast(get_parent(), player, ECLIPSE)
			_loose_shadows(player)
		&"strokes":
			_strokes_left = STROKES
			_state_left = STROKE_TIME
			_flash_left = 0.4
			Sound.play(&"roar", 0.0, -2.0)
			Eclipse.cast(get_parent(), player, STROKES * STROKE_TIME + 1.0)


func _attack_step(player: Player) -> void:
	if state == &"strokes":
		velocity.y = -12.0
		if _state_left <= 0.0:
			_strike_stroke(player)
		return
	if _state_left > 0.0:
		return
	if state == &"shadows":
		_loose_shadows(player)
	elif state == &"toll":
		_toll(TOLL_RADIUS[phase - 1])
	rest()


## Shadows slip out of his robe, slow, and turn to follow her.
func _loose_shadows(player: Player) -> void:
	Sound.play(&"wings", 0.1, -4.0)
	for i in SHADOWS + phase - 1:
		var out := Vector2.from_angle(PI / 2.0 + (i - (SHADOWS + phase - 2) / 2.0) * 0.9)
		var shadow := Projectile.shoot(get_parent(), global_position + out * 14.0, out * SHADOW_SPEED, SHADOW_DAMAGE, Combat.PLAYER, SHADOW, Projectile.Look.FIREBALL)
		shadow.seek = player
		shadow.seek_turn = SHADOW_TURN


## The width of the chamber, wall to wall.
func _span() -> Rect2:
	var room := get_parent() as Room
	return Rect2(room.bounds) if room != null else Rect2(global_position.x - 240.0, 0, 480.0, 0)


## A lance of shadow driven across the chamber from one wall at `height`.
func _lance(height: float, from_left: bool, warn_for: float) -> void:
	var span := _span()
	var from := Vector2(span.position.x + Room.TILE if from_left else span.end.x - Room.TILE, height)
	LightBeam.fire(get_parent(), from, 0.0 if from_left else PI, 0.0 if from_left else PI, span.size.x - Room.TILE * 2.0, warn_for, LANCE_BURN, SHADOW, true)


## Lances of shadow at her height; from the second phase, one above and one below as well.
func _cast_lances(player: Player) -> void:
	var from_left := player.global_position.x > _span().get_center().x
	_lance(player.global_position.y, from_left, LANCE_WARNING)
	if phase == 1:
		return
	_lance(player.global_position.y - LANCE_GAP, not from_left, LANCE_WARNING + 0.25)
	_lance(player.global_position.y + LANCE_GAP * 0.6, not from_left, LANCE_WARNING + 0.25)


func _toll(radius: float) -> void:
	Sound.play(&"bell", 0.0, -2.0)
	GameFeel.shake(3.0, 0.25)
	Shockwave.spawn(get_parent(), global_position, BRONZE, radius, TOLL_DAMAGE, Combat.PLAYER)


## One of the Twelve Strokes: a toll, and a lance of shadow at her height, from one wall then the
## other. The twelfth fills the chamber with its ring.
func _strike_stroke(player: Player) -> void:
	_strokes_left -= 1
	_state_left = STROKE_TIME
	var step := STROKES - _strokes_left
	_lance(player.global_position.y, step % 2 == 0, 0.5)
	Sound.play(&"bell", 0.05, -10.0 + step * 0.6)
	if _strokes_left > 0:
		return
	_toll(TOLL_RADIUS[-1] * 1.5)
	rest()
