class_name Moveset
extends RefCounted
## How one weapon fights. The player hands it the attack button each frame; while `busy()` the
## moveset owns the animation and may root the feet.

## Set by the player for a blow struck out of a slide; a moveset may answer with a special.
var from_slide := false
var player: Player
var weapon_id: StringName
var _busy_left := 0.0
var _animation := &""


func _init(wielder: Player, id: StringName) -> void:
	player = wielder
	weapon_id = id


func level() -> int:
	return player.arsenal.level(weapon_id)


func data() -> Dictionary:
	return Weapons.level_data(weapon_id, level())


func has(tech: StringName) -> bool:
	return Weapons.has_tech(weapon_id, level(), tech)


func color() -> Color:
	return data().color


## Damage of a hit worth `base` (in units of the level's damage) after Gigans and riposte.
func damage(base := 1.0) -> int:
	return player.final_damage(weapon_id, data().damage * base)


func effects() -> Dictionary:
	var out := {}
	if has(&"burn") or player.arsenal.wears(&"meche"):
		out.burn = true
	return out


func busy() -> bool:
	return _busy_left > 0.0


func animation() -> StringName:
	return _animation


## True while the feet stay planted on the floor.
func rooted() -> bool:
	return false


## Attack was pressed while not busy.
func start(_input: MotorInput) -> void:
	pass


## Every physics frame. `pressed`/`held`/`released` describe the attack button.
func tick(_delta: float, _input: MotorInput, _pressed: bool, _held: bool, _released: bool) -> void:
	pass


func cancel() -> void:
	_busy_left = 0.0
	_animation = &""
