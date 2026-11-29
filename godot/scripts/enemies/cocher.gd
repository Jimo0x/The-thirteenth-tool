class_name Cocher
extends FlyingBoss
## Boss — le Cocher, who drove the hearse the night Aubin drowned and came too late; he still comes,
## every night, too late. He hovers over the black water of the pontoon, and the drowned obey him.
## Phase I: throws his lanterns' ghost-fire at Ysolde; breathes a cold wind ahead of him; calls the
## dead, whose hands burst out of the earth in a line running at her. Phase II: the souls in his
## lanterns fly loose and hunt her; the drowned rise and walk (two at a time, never more than
## three); every swoop comes twice. Phase III, burning cold: the hearse itself — he drops to her
## height and drives straight across the pontoon, hands grasping up in his wake.

const LANTERN_SPEED := 170.0
const LANTERN_SPREAD := 0.3
const LANTERN_DAMAGE := 12
const BREATH_DANGER_FRAME := 7
const BREATH_REACH := Vector2(110.0, 56.0)
const BREATH_DAMAGE := 14
const SOULS := 4
const SOUL_SPEED := 95.0
const SOUL_TURN := 1.8
const SOUL_DAMAGE := 10
const HANDS := 6
const HAND_GAP := 30.0
const HAND_STEP := 0.12
const HAND_WARNING := 0.55
const RAISED := 2
const RAISED_AT_MOST := 3
const GROUND_REACH := 200.0
const SKELETON := preload("res://scenes/enemies/skeleton.tscn")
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
const LAST_WORDS := "J'ai fouetté jusqu'au sang. Le ponton était vide quand j'y suis arrivé. Dis-lui que j'ai couru."

var _hearse_floor := 0.0
var _hearse_driving := false
var _last_trail_x := 0.0
var _raised: Array[Enemy] = []


func _ready() -> void:
	super()
	_sprite.sprite_frames = SpriteSheet.build(ANIMS, BODY_HEIGHT)
	_sprite.position = Vector2(0, BODY_HEIGHT / 2.0)
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.scale = Vector2.ONE * phase_looks()[0].scale
	base_tint = phase_looks()[0].tint
	_sprite.play(&"idle")
	# His dead do not outlast him.
	died.connect(func(_mercy: bool) -> void:
		for dead in _raised:
			if is_instance_valid(dead):
				dead.queue_free())


func title() -> String:
	return TITLE


func last_words() -> String:
	return LAST_WORDS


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
		[&"swing", &"breath", &"hands", &"swoop"],
		[&"souls", &"swoop", &"hands", &"raise", &"breath", &"swoop"],
		[&"hearse", &"souls", &"hands", &"swoop", &"raise", &"hearse", &"breath"],
	]


func _begin_attack(attack: StringName, _player: Player) -> void:
	match attack:
		&"swing", &"souls", &"hands", &"raise":
			_state_left = 0.75
			_sprite.play(&"swing")
			if attack != &"swing":
				_flash_left = 0.4
				Sound.play(&"roar", 0.2, -8.0)
		&"breath":
			_state_left = 11.0 / 12.0
			_sprite.play(&"breath")
			Sound.play(&"fire", 0.1, -6.0)
		&"hearse":
			_state_left = HEARSE_WINDUP
			_hearse_driving = false
			var ground := _ground_under(_player.global_position)
			_hearse_floor = ground.y if ground != Vector2.INF else _player_feet(_player)
			_flash_left = HEARSE_WINDUP * 0.5
			Sound.play(&"roar", 0.0, -2.0)


func _attack_step(player: Player) -> void:
	match state:
		&"swing", &"souls", &"hands", &"raise":
			if _state_left <= 0.0:
				match state:
					&"swing":
						_throw_lanterns(player)
					&"souls":
						_free_souls(player)
					&"hands":
						_call_hands(player)
					&"raise":
						_raise_dead(player)
				rest()
		&"breath":
			if _sprite.frame < BREATH_DANGER_FRAME:  # down to her height first: from his perch it would pass over her
				velocity.y = (player.global_position.y - 6.0 - global_position.y) * 6.0
			if _sprite.frame >= BREATH_DANGER_FRAME:
				_blow()
			if _state_left <= 0.0:
				rest()
		&"hearse":
			_drive(player)


## The hearse: down to her height, then straight across, the dead grasping up behind him.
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
		GraveHand.rise(get_parent(), Vector2(global_position.x, _hearse_floor), 0.35, GHOST_FIRE)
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


## The souls in his lanterns fly loose, slow, and turn to follow her.
func _free_souls(player: Player) -> void:
	Sound.play(&"fire")
	for i in SOULS:
		var out := Vector2.from_angle(-PI / 2.0 + (i - (SOULS - 1) / 2.0) * 0.6)
		var soul := Projectile.shoot(get_parent(), global_position + out * 16.0, out * SOUL_SPEED, SOUL_DAMAGE, Combat.PLAYER, GHOST_FIRE, Projectile.Look.FIREBALL)
		soul.seek = player
		soul.seek_turn = SOUL_TURN


## The dead answer: hands burst out of the earth one after another, from under him to past her.
func _call_hands(player: Player) -> void:
	var toward := signf(player.global_position.x - global_position.x)
	var count := HANDS + (2 if phase == 3 else 0)
	for i in count:
		var at := _ground_under(Vector2(global_position.x + toward * (i + 1) * HAND_GAP, player.global_position.y))
		if at == Vector2.INF:
			continue
		GraveHand.rise(get_parent(), at, HAND_WARNING + i * HAND_STEP, GHOST_FIRE)


## The drowned rise on either side of her and walk.
func _raise_dead(player: Player) -> void:
	_raised = _raised.filter(func(dead: Enemy) -> bool: return is_instance_valid(dead) and not dead.is_dead())
	for side in [-1.0, 1.0]:
		if _raised.size() >= RAISED_AT_MOST:
			return
		var at := _ground_under(Vector2(player.global_position.x + side * 80.0, player.global_position.y))
		if at == Vector2.INF or _in_wall(at + Vector2(0, -24)):
			continue
		GraveHand.rise(get_parent(), at, 0.3, GHOST_FIRE)
		var dead: Enemy = SKELETON.instantiate()
		get_parent().add_child(dead)
		dead.global_position = at + Vector2(0, -16)
		if dead.has_method(&"wake"):
			dead.wake()
		_raised.append(dead)


## The floor below `from` (Ysolde may be in the air), or INF when there is none in reach or `from`
## is inside a wall.
func _ground_under(from: Vector2) -> Vector2:
	if _in_wall(from):
		return Vector2.INF
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, GROUND_REACH), Combat.WORLD))
	return hit.position if not hit.is_empty() else Vector2.INF


func _in_wall(point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = Combat.WORLD
	return not get_world_2d().direct_space_state.intersect_point(query).is_empty()


## The cold wind ahead of him, while the breath is out of his mouth.
func _blow() -> void:
	var reach := Rect2(global_position + Vector2(_facing * BREATH_REACH.x / 2.0, 6.0) - BREATH_REACH / 2.0, BREATH_REACH)
	for body in Combat.overlapping(self, reach, Combat.PLAYER):
		if body is Player:
			body.hurt(BREATH_DAMAGE, global_position.x, self)
