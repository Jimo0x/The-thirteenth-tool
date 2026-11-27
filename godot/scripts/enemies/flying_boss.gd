class_name FlyingBoss
extends Boss
## A boss on the wing: it hovers at the height it was placed, bobbing, keeping its distance from
## Ysolde on whichever side of her it already is, and now and then rises and swoops at the place
## she stood (once per phase in a row). It flies through stone, so it is held inside the room by
## hand. Subclasses list their `attacks()` per phase and play every attack but the swoop in
## `_begin_attack` and `_attack_step`.

const DRIFT_SPEED := 60.0
const KEEP_AWAY := 90.0
const BOB := 6.0
const SWOOP_WINDUP := 0.6
const SWOOP_RISE := 50.0
const SWOOP_SPEED := 280.0
const SWOOP_TIME := 0.9

var state := &"rest"
var _state_left := 1.2
var _attack := 0
var _hover_y := 0.0
var _facing := -1.0
var _swoop := Vector2.ZERO
var _swoop_floor := 0.0
var _swoops_left := 0


func _init() -> void:
	super()
	collision_mask = 0


func _ready() -> void:
	super()
	_hover_y = global_position.y


## Per phase (index 0..): the attacks it cycles through; &"swoop" is played here.
func attacks() -> Array:
	return [[&"swoop"]]


func rest_time() -> float:
	return 1.2 * (1.0 - 0.2 * (phase - 1))


## The strips this boss is drawn from face left.
func faces_left() -> bool:
	return true


func _uses_gravity() -> bool:
	return false


## When it is not thinking (dazed, guarding, kneeling) it simply hangs in the air.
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
				var list: Array = attacks()[phase - 1]
				begin(list[_attack % list.size()], player)
				_attack += 1
		&"swoop_windup":
			velocity.y = -SWOOP_RISE
			if _state_left <= 0.0:
				state = &"swoop"
				_state_left = SWOOP_TIME
				_swoop = (player.global_position - global_position).normalized() * SWOOP_SPEED
				_swoop_floor = player.global_position.y
				Sound.play(&"roar", 0.1, -4.0)
		&"swoop":
			# It skims along where she stood rather than diving into the floor.
			velocity.y = _swoop.y if global_position.y < _swoop_floor else 0.0
			if _state_left <= 0.0:
				_swoops_left -= 1
				if _swoops_left > 0:
					_begin_swoop(player)
				else:
					rest()
		_:
			velocity.y = 0.0
			_attack_step(player)


func _fight_velocity() -> float:
	match state:
		&"swoop":
			return _swoop.x
		&"rest":
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player == null:
				return 0.0
			var side := signf(global_position.x - player.global_position.x)
			var want := player.global_position.x + (side if side != 0.0 else 1.0) * KEEP_AWAY
			return clampf(want - global_position.x, -DRIFT_SPEED, DRIFT_SPEED)
	return 0.0


func begin(attack: StringName, player: Player) -> void:
	state = attack
	_face(player)
	if attack == &"swoop":
		_swoops_left = phase
		_begin_swoop(player)
		return
	_begin_attack(attack, player)


## Sets `_state_left` and the animation for one of its own attacks.
func _begin_attack(_attack_name: StringName, _player: Player) -> void:
	push_error("%s has no attack \"%s\": list only attacks it plays in attacks()." % [title(), state])
	rest()


## One frame of one of its own attacks; calls rest() when it is over.
func _attack_step(_player: Player) -> void:
	rest()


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
	_sprite.flip_h = (_facing > 0.0) == faces_left()


func rest() -> void:
	state = &"rest"
	_state_left = rest_time()
	_sprite.play(&"idle")


func _on_stagger() -> void:
	rest()
