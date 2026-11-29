class_name HarpoonMoves
extends Moveset
## The harpoon Ysolde always carries, on its own button whatever weapon she holds: a barbed iron
## head on a chain, thrown straight ahead (up: aimed up and forward). The first Redite it strikes
## is caught and hauled in front of her; throw again while it hangs there to fling it over her
## shoulder (up: straight up, for a juggle). A heavy one hauls her to it instead. Once the
## Cocher's lantern is hers, the rings of light answer it: from the air, or aiming up, it catches
## the nearest one in reach and hauls her up to it.

## Not a weapon of the Arsenal: no levels, one look.
const LOOK := {damage = 6, color = Color(1.25, 1.35, 1.55), scale = 1.0, reach = 120.0}

const LASH_TIME := 0.36
const OUT_PHASE := 0.4
const HAND := Vector2(8, -6)
const CORD_HEIGHT := 12.0
const UP_ANGLE := -0.6
const PULL_STRENGTH := 220.0
## How long a caught Redite waits for the throw, and where it hangs.
const GRAB_WINDOW := 0.8
const HOLD_AT := Vector2(22, 0)
const THROW_TIME := 0.3
const THROW_LAUNCH := -300.0
const THROW_UP_LAUNCH := -430.0
const THROW_DISTANCE := 90.0
const THROW_STRENGTH := 320.0

var _cord: CordFx
var _hits: Array[Node] = []
var _ring: GrappleRing
var _angle := 0.0
var _grabbed: Enemy
var _grab_left := 0.0
var _throwing := false


func data() -> Dictionary:
	return LOOK


func has(tech: StringName) -> bool:
	return tech == &"grapple" and player.arsenal.has_light()


func rooted() -> bool:
	return busy() and player.is_on_floor()


func reach() -> float:
	return data().reach * (1.3 if player.arsenal.wears(&"corde_longue") else 1.0)


func start(input: MotorInput) -> void:
	_ensure_cord()
	if holding():
		_throw(input)
		return
	_hits.clear()
	_angle = UP_ANGLE if input.up else 0.0
	_ring = null
	if has(&"grapple") and (input.up or not player.is_on_floor()):
		var facing := int(input.right) - int(input.left)
		_ring = GrappleRing.pick(player, reach(), facing if facing != 0 else player.motor.facing)
	if Settings.aim_assist and _ring == null:
		_angle = _assisted_angle()
	_animation = &"harpoon"
	_busy_left = LASH_TIME
	Sound.play(&"lash")
	_cord.color = color()
	_cord.thickness = 1.5 * data().scale
	_cord.reach = reach()


func holding() -> bool:
	return _grab_left > 0.0 and is_instance_valid(_grabbed) and not _grabbed.is_dead()


func cancel() -> void:
	super()
	_grabbed = null
	_grab_left = 0.0
	_throwing = false
	if _cord != null:
		_cord.extent = 0.0


func tick(delta: float, _input: MotorInput, _pressed: bool, _held: bool, _released: bool) -> void:
	if _throwing:
		_busy_left -= delta
		if _busy_left <= 0.0:
			_throwing = false
			_animation = &""
		return
	if holding():
		_hold(delta)
	elif _grabbed != null:
		_grabbed = null
		_cord.extent = 0.0
	if not busy():
		return
	_busy_left -= delta
	var progress := 1.0 - _busy_left / LASH_TIME
	_cord.extent = minf(progress / OUT_PHASE, 1.0) if progress < OUT_PHASE else maxf(0.0, 1.0 - (progress - OUT_PHASE) / (1.0 - OUT_PHASE))
	_cord.position = Vector2(HAND.x * player.motor.facing, HAND.y)
	if _ring != null and is_instance_valid(_ring):
		_cord.target = _ring.global_position - player.global_position - _cord.position
		_cord.scale.x = 1.0
		if progress >= OUT_PHASE and not player.is_zipping():
			player.zip_to(_ring.global_position)
			_busy_left = 0.0
	else:
		_cord.target = Vector2.INF
		_cord.scale.x = player.motor.facing
		_cord.rotation = _angle * player.motor.facing
		if _cord.extent > 0.6:
			_lash_hits()
			if _grabbed != null:
				_busy_left = 0.0
				_animation = &""
				return
	if _busy_left > 0.0:
		return
	_cord.extent = 0.0
	_animation = &""


## Bends the throw toward the nearest living Redite ahead and in reach, within the up/down arc
## the harpoon can take; keeps the player's own aim when there is none.
func _assisted_angle() -> float:
	var facing := player.motor.facing
	var best := _angle
	var best_distance := reach()
	for enemy: Enemy in player.get_tree().get_nodes_in_group(&"enemy"):
		var offset := enemy.global_position - player.global_position
		if enemy.is_dead() or offset.x * facing <= 0.0 or offset.length() > best_distance:
			continue
		best_distance = offset.length()
		best = clampf(atan2(offset.y, absf(offset.x)), UP_ANGLE, -UP_ANGLE)
	return best


func _lash_hits() -> void:
	var tip := _cord.global_transform * _cord.tip()
	var hand := _cord.global_position
	var rect := Rect2(hand, Vector2.ZERO).expand(tip).grow_individual(0, CORD_HEIGHT / 2.0, 0, CORD_HEIGHT / 2.0)
	var extra := effects()
	extra.pull = player.global_position.x
	extra.pull_strength = PULL_STRENGTH
	var before := _hits.size()
	player.hit_rect(rect, damage(), extra, _hits, color())
	for target in _hits.slice(before):
		if target is Enemy and not target.is_dead():
			_catch(target)
			return


func _catch(enemy: Enemy) -> void:
	Sound.play(&"lash", 0.1, -2.0)
	if enemy.heavy:
		# Too heavy to haul: the harpoon hauls Ysolde to it instead.
		var side := signf(player.global_position.x - enemy.global_position.x)
		player.zip_to(enemy.global_position + Vector2((side if side != 0.0 else -1.0) * 24.0, 0.0))
		return
	_grabbed = enemy
	_grab_left = GRAB_WINDOW
	enemy.yank_to(player.global_position + Vector2(HOLD_AT.x * player.motor.facing, HOLD_AT.y))


## The cord stays taut on the caught Redite until the throw or the end of the window.
func _hold(delta: float) -> void:
	_grab_left -= delta
	_cord.extent = 1.0
	_cord.scale.x = 1.0
	_cord.rotation = 0.0
	_cord.position = Vector2(HAND.x * player.motor.facing, HAND.y)
	_cord.target = _grabbed.global_position - player.global_position - _cord.position
	if _grab_left <= 0.0:
		_cord.extent = 0.0


## Over the shoulder and down behind her; up throws it straight up for the next weapon to juggle.
func _throw(input: MotorInput) -> void:
	var enemy := _grabbed
	_grabbed = null
	_grab_left = 0.0
	_cord.extent = 0.0
	_throwing = true
	_animation = &"sword_3"
	_busy_left = THROW_TIME
	var facing := player.motor.facing
	var throw_effects := effects()
	if input.up:
		throw_effects.launch = THROW_UP_LAUNCH
	else:
		throw_effects.launch = THROW_LAUNCH
		throw_effects.pull = player.global_position.x - facing * THROW_DISTANCE
		throw_effects.pull_strength = THROW_STRENGTH
	Combat.strike(enemy, damage(1.8), player.global_position.x, throw_effects)
	player.landed_hit(enemy)
	ImpactFx.spawn(player.get_parent(), enemy.global_position, color(), 26.0)
	SlashFx.spawn(player.get_parent(), player.global_position + Vector2(0, -12), facing, 22.0 * data().scale, -2.4, 0.6, color(), 2.0)
	GameFeel.hit_stop(0.08)
	GameFeel.shake(4.0, 0.15)
	Sound.play(&"slam", 0.1, -3.0)


func _ensure_cord() -> void:
	if _cord != null and is_instance_valid(_cord):
		return
	_cord = CordFx.new()
	player.add_child(_cord)
