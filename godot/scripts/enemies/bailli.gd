class_name Bailli
extends Boss
## Boss — le Bailli, who signed the order to close the gates on the night Aubin drowned. His head
## burns in the hall above (la Tête du Bailli); his body still holds court in the tribunal, and
## weighs. He walks at Ysolde, dragging the iron ball of the condemned. Phase I: the ball swung
## round over his head and smashed down in front of him; a black star (BlackStar) opened where
## she stands, dragging her to its heart. Phase II, heavier: stones fall from the vault where she
## is and on either side of her; two stars; the ball's smash throws stones. Phase III, the
## Verdict: a star opens on himself and drags her in while the ball comes round.

const WALK_SPEED := 30.0
const REST := 1.2
const SWING_TIME := 8.0 / 12.0
## The swing frame where the ball comes down in front of him.
const SMASH_FRAME := 6
const SMASH_REACH := 44.0
const SMASH_RING := 64.0
const SMASH_DAMAGE := 18
const WELL_GROW := 0.7
const WELL_LIFE := 3.0
const WELL_GAP := 110.0
const CAST_TIME := 0.8
const STONES := 6
const STONE_GAP := 26.0
const STONE_WARNING := 0.6
const STONE_DAMAGE := 12
const STONE_FALL := 520.0
const VERDICT_PULL := 1.6
const GRAVITY_LIGHT := Color(1.3, 0.8, 2.4)
const DIR := "res://assets/bailli/"
## Strips drawn by tools/assets/draw_bailli.py; they face left.
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 4, fps = 5.0, loop = true},
	{name = &"walk", texture = load(DIR + "walk.png"), count = 6, fps = 7.0, loop = true},
	{name = &"swing", texture = load(DIR + "swing.png"), count = 8, fps = 12.0, loop = false},
	{name = &"cast", texture = load(DIR + "cast.png"), count = 6, fps = 8.0, loop = false},
]
const BODY_HEIGHT := 60.0
const TITLE := "Le Bailli"
const LAST_WORDS := "Portes closes à la nuit : c'était la loi. J'ai signé. Il était dehors."
## His themes are borrowed from the night's others, phase by phase (see music_track).
const TRACKS: Array[StringName] = [&"bailli", &"bailli_2", &"bailli_3"]
const ATTACKS := [[&"swing", &"well"], [&"swing", &"stones", &"well", &"swing"], [&"verdict", &"stones", &"swing", &"well"]]

var state := &"rest"
var _state_left := REST
var _smashed := false


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.play(&"idle")


func title() -> String:
	return TITLE


func last_words() -> String:
	return LAST_WORDS


func epithet() -> String:
	return "Qui pèse les âmes de la ville"


func intro_lines() -> Array:
	return [
		[TITLE, "… Silence. La cour est en séance."],
		[BossIntro.YSOLDE, "Tu n'as plus de tête, Bailli. Elle brûle là-haut, dans ta salle."],
		[TITLE, "Un juge n'a pas besoin de tête. Il a la loi. Et la loi pèse."],
		[BossIntro.YSOLDE, "Tu as fermé les portes sur mon frère."],
		[TITLE, "J'ai mis la ville dans un plateau et un enfant dans l'autre. Approche. Je vais te peser aussi."],
	]


func phase_looks() -> Array:
	return [
		{tint = Color(1.15, 1.1, 1.2), scale = 1.0, aura = null},
		{tint = Color(1.2, 1.0, 1.45), scale = 1.12, aura = GRAVITY_LIGHT},
		{tint = Color(1.0, 0.85, 1.7), scale = 1.25, aura = GRAVITY_LIGHT * 1.3},
	]


func music_track() -> StringName:
	return TRACKS[phase - 1]


func _fight(delta: float) -> void:
	_state_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	match state:
		&"rest":
			_face(player)
			_play(&"walk" if absf(player.global_position.x - global_position.x) > SMASH_REACH else &"idle")
			if _state_left <= 0.0:
				_begin(next_attack(ATTACKS[phase - 1]), player)
		&"swing":
			if not _smashed and _sprite.frame >= SMASH_FRAME:
				_smashed = true
				_smash()
			if _state_left <= 0.0:
				_rest()
		&"well", &"stones":
			if _state_left <= 0.0:
				_rest()
		&"verdict":
			if _state_left <= 0.0:
				_begin(&"swing", player)


func _fight_velocity() -> float:
	if state != &"rest" or _sprite.animation != &"walk":
		return 0.0
	return _facing() * WALK_SPEED * (1.0 + 0.15 * (phase - 1))


func _begin(attack: StringName, player: Player) -> void:
	state = attack
	_face(player)
	match attack:
		&"swing":
			_state_left = SWING_TIME + 0.3
			_smashed = false
			_play(&"swing", true)
			Sound.play(&"swing_heavy", 0.1, -2.0)
		&"well":
			_state_left = CAST_TIME
			_play(&"cast", true)
			_flash_left = 0.3
			var count := 1 if phase == 1 else 2
			for i in count:
				var offset := 0.0 if count == 1 else (i - 0.5) * WELL_GAP
				BlackStar.open(get_parent(), player.global_position + Vector2(offset, -10.0), WELL_GROW, WELL_LIFE)
		&"stones":
			_state_left = CAST_TIME + STONE_WARNING
			_play(&"cast", true)
			_drop_stones(player)
		&"verdict":
			_state_left = VERDICT_PULL
			_play(&"cast", true)
			_flash_left = 0.5
			Sound.play(&"bell", 0.0, -2.0)
			BlackStar.open(get_parent(), global_position + Vector2(0, BODY_HEIGHT * 0.2), 0.3, VERDICT_PULL + SWING_TIME)


## The ball comes down in front of him: a ring along the floor, and from his second form stones
## thrown up out of it.
func _smash() -> void:
	var facing := _facing()
	var at := global_position + Vector2(facing * SMASH_REACH * _sprite.scale.x, BODY_HEIGHT / 2.0)
	Shockwave.spawn(get_parent(), at, GRAVITY_LIGHT, SMASH_RING, SMASH_DAMAGE, Combat.PLAYER)
	ImpactFx.spawn(get_parent(), at, Color(1.2, 1.1, 1.0), 26.0)
	Dust.spawn(get_parent(), at, &"land")
	GameFeel.shake(7.0, 0.35)
	Sound.play(&"slam", 0.0)
	if phase == 1:
		return
	for i in 4:
		var stone := Projectile.shoot(get_parent(), at + Vector2(0, -6), Vector2(facing * randf_range(40.0, 160.0), -randf_range(200.0, 300.0)), STONE_DAMAGE, Combat.PLAYER, Color.WHITE, Projectile.Look.STONE)
		stone.gravity = STONE_FALL


## The vault gives: dust falls first where each stone will, then the stones.
func _drop_stones(player: Player) -> void:
	var count := STONES + 2 * (phase - 2)
	for i in count:
		var x := player.global_position.x + (i - (count - 1) / 2.0) * STONE_GAP + randf_range(-4.0, 4.0)
		var from := Vector2(x, player.global_position.y)
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, -400), Combat.WORLD))
		var top: float = (hit.position.y if not hit.is_empty() else from.y - 400.0) + 6.0
		Dust.spawn(get_parent(), Vector2(x, top), &"land")
		get_tree().create_timer(STONE_WARNING + i * 0.05).timeout.connect(func() -> void:
			if not is_inside_tree():
				return
			var stone := Projectile.shoot(get_parent(), Vector2(x, top), Vector2(0, 60.0), STONE_DAMAGE, Combat.PLAYER, Color.WHITE, Projectile.Look.STONE)
			stone.gravity = STONE_FALL)
	Sound.play(&"slam", 0.2, -8.0)
	GameFeel.shake(3.0, STONE_WARNING)


func _rest() -> void:
	state = &"rest"
	_state_left = REST * (1.0 - 0.15 * (phase - 1))
	_play(&"idle")


func _face(player: Player) -> void:
	# The strips face left.
	_sprite.flip_h = player.global_position.x > global_position.x


func _facing() -> float:
	return 1.0 if _sprite.flip_h else -1.0


func _play(animation: StringName, again := false) -> void:
	if again or _sprite.animation != animation:
		_sprite.play(animation)
