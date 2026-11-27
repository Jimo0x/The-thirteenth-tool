class_name SwordMoves
extends Moveset
## Three-hit ground combo (the third leaps), air slash, pogo and crouching slash.

## Hitbox (size, centre for a hero facing right) and smear (radius, from, to) per swing.
const SWINGS := {
	&"sword_1": [Vector2(48, 32), Vector2(28, -4), [32.0, -1.4, 0.9]],
	&"sword_2": [Vector2(48, 32), Vector2(28, -4), [32.0, 1.1, -1.2]],
	&"sword_3": [Vector2(60, 46), Vector2(30, -6), [38.0, -2.2, 1.4]],
	&"sword_air": [Vector2(56, 46), Vector2(22, -4), [34.0, -2.6, 1.8]],
	&"sword_pogo": [Vector2(30, 34), Vector2(0, 26), [28.0, 0.4, 2.7]],
	&"sword_crouch": [Vector2(52, 14), Vector2(30, 8), [30.0, -0.2, 0.6]],
}
## The blade at rest: held low before her, point to the floor.
const REST := {at = Vector2(5, -2), angle = 1.15, length = 24.0}
const FINISHER_HOP := Vector2(90.0, -150.0)
const AIR_BLADE_SPEED := 300.0

var _length := 0.0
var _base := 1.0
var _hits: Array[Node] = []
var _smeared := false
var _combo := 0
var _grace := 0.0
var _queued := false


func rooted() -> bool:
	return busy() and _animation in [&"sword_1", &"sword_2", &"sword_crouch"]


func start(input: MotorInput) -> void:
	var combat := Tuning.COMBAT
	_hits.clear()
	_smeared = false
	_queued = false
	if not player.is_on_floor():
		_animation = &"sword_pogo" if input.down else &"sword_air"
		_length = combat.airTime
		_base = float(combat.airDamage) / combat.comboDamage[0]
	elif player.motor.state == &"crouch":
		_animation = &"sword_crouch"
		_length = combat.crouchTime
		_base = float(combat.crouchDamage) / combat.comboDamage[0]
	else:
		if _grace <= 0.0:
			_combo = 0
		_animation = [&"sword_1", &"sword_2", &"sword_3"][_combo]
		_length = combat.comboTime[_combo]
		_base = float(combat.comboDamage[_combo]) / combat.comboDamage[0]
		_combo = (_combo + 1) % 3
		_grace = combat.comboGrace
		if _animation == &"sword_3":
			player.launch(Vector2(player.motor.facing * FINISHER_HOP.x, FINISHER_HOP.y))
	_busy_left = _length


func tick(delta: float, input: MotorInput, pressed: bool, _held: bool, _released: bool) -> void:
	if not busy():
		_grace = maxf(0.0, _grace - delta)
		return
	_busy_left -= delta
	if pressed and _busy_left <= Tuning.COMBAT.comboBuffer:
		_queued = true
	var progress := 1.0 - _busy_left / _length
	if progress >= Tuning.COMBAT.activeFrom and progress <= Tuning.COMBAT.activeTo:
		if not _smeared:
			_smear()
		var swing: Array = SWINGS[_animation]
		var blow := effects()
		if _animation == &"sword_3":  # the leaping finisher breaks guards
			blow.guard_break = true
		var landed := player.hit_box(swing[0], swing[1], damage(_base), blow, _hits, color())
		if landed and _animation == &"sword_pogo":
			player.bounce()
	if busy():
		return
	var queued := _queued
	_animation = &""
	if queued:
		start(input)


## Where SwordFx draws the blade: hilt position (facing right), angle, length. During a swing it
## follows the smear's arc across the live part of the swing.
func blade() -> Dictionary:
	var scale: float = data().scale
	if not busy() or _length <= 0.0:
		return {at = REST.at, angle = REST.angle, length = REST.length * scale}
	var swing: Array = SWINGS[_animation]
	var arc: Array = swing[2]
	var progress := 1.0 - _busy_left / _length
	var combat := Tuning.COMBAT
	var along := clampf((progress - combat.activeFrom) / (combat.activeTo - combat.activeFrom), 0.0, 1.0)
	return {at = Vector2(swing[1].x * 0.3, swing[1].y), angle = lerpf(arc[1], arc[2], ease(along, 0.6)), length = (arc[0] - 6.0) * scale}


func _smear() -> void:
	_smeared = true
	Sound.play(&"swing_heavy" if _animation == &"sword_3" else &"swing")
	var swing: Array = SWINGS[_animation]
	var arc: Array = swing[2]
	var look := data()
	var centre := player.global_position + Vector2(player.motor.facing * swing[1].x * 0.3, swing[1].y)
	SlashFx.spawn(player.get_parent(), centre, player.motor.facing, arc[0] * look.scale, arc[1], arc[2], look.color, 9.0 * look.scale)
	if _animation != &"sword_3":
		return
	if has(&"air_blade"):
		var blade := Projectile.shoot(player.get_parent(), player.global_position + Vector2(player.motor.facing * 14, -4), Vector2(player.motor.facing * AIR_BLADE_SPEED, 0), damage(0.8), Combat.ENEMY, look.color, Projectile.Look.BLADE)
		blade.pierce = 2
		blade.effects = effects()
	if has(&"toll_wave"):
		Shockwave.spawn(player.get_parent(), player.global_position, look.color, 64.0, damage(0.7), Combat.ENEMY, effects())
