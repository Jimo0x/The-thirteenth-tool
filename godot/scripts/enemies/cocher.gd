class_name Cocher
extends Boss
## Boss — le Cocher, who drove the hearse the night Aubin drowned and came too late; he still comes,
## every night, too late. He hovers over the black water of the pontoon. Phase I: swings his
## chained lanterns and throws their ghost-fire at Ysolde; breathes a cold wind ahead of him (his
## head flares first); rises, then swoops down at the place she stood. Phase II: lanterns rain from
## the dark, and every swoop comes twice.

const DRIFT_SPEED := 60.0
const KEEP_AWAY := 90.0
const BOB := 6.0
const REST := 1.2
const LANTERN_SPEED := 170.0
const LANTERN_SPREAD := 0.3
const LANTERN_DAMAGE := 12
const BREATH_DANGER_FRAME := 7
const BREATH_REACH := Vector2(110.0, 56.0)
const BREATH_DAMAGE := 14
const SWOOP_WINDUP := 0.6
const SWOOP_RISE := 50.0
const SWOOP_SPEED := 280.0
const SWOOP_TIME := 0.9
const RAIN_LANTERNS := 6
const RAIN_HEIGHT := 160.0
const RAIN_SPEED := 150.0
const GHOST_FIRE := Color(0.5, 1.6, 2.6)
const DIR := "res://assets/gothicvania/cocher/"
## The strips face left; `body_x` puts the hooded body over the anchor in each.
static var ANIMS := [
	{name = &"idle", texture = load(DIR + "idle.png"), count = 6, fps = 8.0, loop = true, body_x = 5},
	{name = &"swing", texture = load(DIR + "swing.png"), count = 8, take = 6, fps = 8.0, loop = false, body_x = 13},
	{name = &"breath", texture = load(DIR + "breath.png"), count = 11, fps = 12.0, loop = false, body_x = 37},
]
const BODY_HEIGHT := 60.0
const TITLE := "Le Cocher"
## The attacks he cycles through, per phase.
const ATTACKS := [[&"swing", &"breath", &"swoop"], [&"rain", &"swoop", &"breath", &"swing", &"swoop"]]

var state := &"rest"
var _state_left := REST
var _attack := 0
var _hover_y := 0.0
var _facing := -1.0
var _swoop := Vector2.ZERO
var _swoop_floor := 0.0
var _swoops_left := 0


func _init() -> void:
	super()
	collision_mask = 0  # he flies over the water and through the pontoon


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.scale = Vector2.ONE * phase_looks()[0].scale
	base_tint = phase_looks()[0].tint
	_sprite.play(&"idle")
	_hover_y = global_position.y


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
	]


func _uses_gravity() -> bool:
	return false


## He cannot collide with stone, so he is held inside the room by hand; and when he is not
## thinking (dazed, guarding, kneeling) he simply hangs in the air.
func _physics_process(delta: float) -> void:
	if is_stunned() or guarding() or kneeling():
		velocity.y = 0.0
	super(delta)
	var room := get_parent() as Room
	if room != null:
		var inside := Rect2(room.bounds).grow(-Room.TILE * 2.0)
		position = position.clamp(inside.position, inside.end)


func _fight(delta: float) -> void:
	_state_left -= delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		velocity.y = 0.0
		return
	match state:
		&"rest":
			_face(player)
			velocity.y = (_hover_y + sin(_time * 2.0) * BOB - global_position.y) * 3.0
			if _state_left <= 0.0:
				var attacks: Array = ATTACKS[phase - 1]
				_begin(attacks[_attack % attacks.size()], player)
				_attack += 1
		&"swing", &"rain":
			velocity.y = 0.0
			if _state_left <= 0.0:
				if state == &"rain":
					_rain(player)
				else:
					_throw_lanterns(player)
				_rest()
		&"breath":
			velocity.y = 0.0
			if _sprite.frame >= BREATH_DANGER_FRAME:
				_blow()
			if _state_left <= 0.0:
				_rest()
		&"swoop_windup":
			velocity.y = -SWOOP_RISE
			if _state_left <= 0.0:
				state = &"swoop"
				_state_left = SWOOP_TIME
				_swoop = (player.global_position - global_position).normalized() * SWOOP_SPEED
				_swoop_floor = player.global_position.y
				Sound.play(&"roar", 0.1, -4.0)
		&"swoop":
			# He skims along where she stood rather than diving into the water.
			velocity.y = _swoop.y if global_position.y < _swoop_floor else 0.0
			if _state_left <= 0.0:
				_swoops_left -= 1
				if _swoops_left > 0:
					_begin_swoop(player)
				else:
					_rest()


func _fight_velocity() -> float:
	match state:
		&"swoop":
			return _swoop.x
		&"rest":
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return 0.0
			# He keeps his distance, on whichever side of her he already is.
			var side := signf(global_position.x - player.global_position.x)
			var want := player.global_position.x + (side if side != 0.0 else 1.0) * KEEP_AWAY
			return clampf(want - global_position.x, -DRIFT_SPEED, DRIFT_SPEED)
	return 0.0


func _begin(attack: StringName, player: Player) -> void:
	state = attack
	_face(player)
	match attack:
		&"swing", &"rain":
			_state_left = 0.75
			_sprite.play(&"swing")
		&"breath":
			_state_left = 11.0 / 12.0
			_sprite.play(&"breath")
			Sound.play(&"fire", 0.1, -6.0)
		&"swoop":
			_swoops_left = phase
			_begin_swoop(player)


func _begin_swoop(player: Player) -> void:
	_face(player)
	state = &"swoop_windup"
	_state_left = SWOOP_WINDUP
	_flash_left = SWOOP_WINDUP * 0.5
	_sprite.play(&"idle")


func _face(player: Player) -> void:
	var toward := signf(player.global_position.x - global_position.x)
	if toward != 0.0:
		_facing = toward
	_sprite.flip_h = _facing > 0.0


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


func _rest() -> void:
	state = &"rest"
	_state_left = REST * (1.0 - 0.2 * (phase - 1))
	_sprite.play(&"idle")


func _on_stagger() -> void:
	_rest()
