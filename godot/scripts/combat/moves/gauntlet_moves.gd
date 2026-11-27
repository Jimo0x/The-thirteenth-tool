class_name GauntletMoves
extends Moveset
## Four quick jabs, the last a heavy blow that knocks the Redite out (and, from the Poings de fonte,
## opens a gravity well that drags the others in). Down on the floor: uppercut (launches). Down
## in the air: slam into the floor.

const PUNCH_TIME := 0.16
const FAST_PUNCH_TIME := 0.12
const GRACE := 0.25
const BOX := [Vector2(24, 22), Vector2(16, -4)]
const UPPERCUT_BOX := [Vector2(26, 40), Vector2(14, -14)]
const UPPERCUT_TIME := 0.32
const UPPERCUT_LAUNCH := -280.0
const SLAM_SPEED := 560.0
const SLAM_RADIUS := 60.0
const CHAIN_REACH := 72.0
const PUNCHES := [&"fist_1", &"fist_2", &"fist_1", &"fist_2"]
const KNOCKOUT_BOX := [Vector2(30, 26), Vector2(18, -4)]
const KNOCKOUT_TIME := 0.26
const KNOCKOUT_STUN := 1.4
const WELL_RADIUS := 64.0
## Share of a punch spent pulling the fist back before it snaps out.
const WINDUP := 0.22
const HEAVY_WINDUP := 0.4
## Ysolde steps into each blow.
const LUNGE := 70.0
const HEAVY_LUNGE := 150.0

var _length := 0.0
var _hits: Array[Node] = []
var _combo := 0
var _grace := 0.0
var _queued := false
var _slamming := false
var _knockout := false


func rooted() -> bool:
	return busy() and player.is_on_floor() and _animation != &"fist_uppercut"


func busy() -> bool:
	return _slamming or _busy_left > 0.0


func start(input: MotorInput) -> void:
	_hits.clear()
	_queued = false
	if not player.is_on_floor() and input.down and has(&"slam"):
		_slamming = true
		_animation = &"fist_slam"
		player.launch(Vector2(0, SLAM_SPEED))
		return
	if player.is_on_floor() and input.down and has(&"uppercut"):
		_animation = &"fist_uppercut"
		_length = UPPERCUT_TIME
		_busy_left = _length
		player.launch(Vector2(player.motor.facing * 40.0, -200.0))
		SlashFx.spawn(player.get_parent(), player.global_position + Vector2(player.motor.facing * 10.0, -10.0), player.motor.facing, 18.0 * data().scale, 1.2, -1.4, color(), 3.0)
		return
	if _grace <= 0.0:
		_combo = 0
	_knockout = _combo == PUNCHES.size() - 1 and has(&"knockout")
	_animation = PUNCHES[_combo]
	_combo = (_combo + 1) % PUNCHES.size()
	_grace = GRACE
	_length = FAST_PUNCH_TIME if has(&"fast") else PUNCH_TIME
	var fist := player.global_position + Vector2(player.motor.facing * 16.0, -4.0 + (_combo % 2) * 4.0)
	if player.is_on_floor():
		player.launch(Vector2(player.motor.facing * (HEAVY_LUNGE if _knockout else LUNGE), 0.0))
		player.squash(Vector2(1.12, 0.9) if _knockout else Vector2(1.06, 0.95))
	if _knockout:
		_length = KNOCKOUT_TIME
		Afterimage.spawn(player.get_parent(), player.sprite())
		Sound.play(&"slam", 0.1, -6.0)
		SlashFx.spawn(player.get_parent(), fist, player.motor.facing, 18.0 * data().scale, -0.7, 0.7, color(), 4.0)
		if has(&"gravity"):
			GravityWell.spawn(player.get_parent(), fist + Vector2(player.motor.facing * 16.0, 0.0), WELL_RADIUS * data().scale, damage(0.8), color(), 0.45)
	else:
		Sound.play(&"punch", 0.15, -4.0)
		SlashFx.spawn(player.get_parent(), fist, player.motor.facing, 10.0 * data().scale, -0.5, 0.5, color(), 3.0)
	_busy_left = _length


func cancel() -> void:
	super()
	_slamming = false


func tick(delta: float, input: MotorInput, pressed: bool, _held: bool, _released: bool) -> void:
	if _slamming:
		if player.is_on_floor():
			_slamming = false
			_animation = &""
			Sound.play(&"slam")
			Shockwave.spawn(player.get_parent(), player.global_position + Vector2(0, 14), color(), SLAM_RADIUS * data().scale, damage(2.0), Combat.ENEMY, effects())
		return
	if not busy():
		_grace = maxf(0.0, _grace - delta)
		return
	_busy_left -= delta
	if pressed and _animation != &"fist_uppercut":
		_queued = true
	var progress := 1.0 - _busy_left / _length
	if punch_extent() >= 0.5 or (_animation == &"fist_uppercut" and progress >= 0.2 and progress <= 0.7):
		var uppercut := _animation == &"fist_uppercut"
		var box: Array = UPPERCUT_BOX if uppercut else KNOCKOUT_BOX if _knockout else BOX
		var extra := effects()
		if uppercut:
			extra.launch = UPPERCUT_LAUNCH
		if _knockout:
			extra.stun = KNOCKOUT_STUN
		var before := _hits.size()
		if player.hit_box(box[0], box[1], damage(1.6 if uppercut or _knockout else 1.0), extra, _hits, color()) and _knockout:
			GameFeel.shake(4.0, 0.15)
		if has(&"chain"):
			for target in _hits.slice(before):
				_chain_from(target)
	if busy():
		return
	var queued := _queued
	_animation = &""
	_knockout = false
	if queued:
		start(input)


## 0 at rest, 1 at full stretch, below 0 while the fist is pulled back to wind up: how far the
## punching fist is thrown (GauntletFx draws it). It snaps out fast and comes back slower.
func punch_extent() -> float:
	if _slamming or not busy() or _length <= 0.0:
		return 0.0
	var progress := clampf(1.0 - _busy_left / _length, 0.0, 1.0)
	if _animation == &"fist_uppercut":
		return sin(progress * PI)
	var windup := HEAVY_WINDUP if _knockout else WINDUP
	if progress < windup:
		return -0.45 * sin(progress / windup * PI)
	var peak := windup + 0.2
	if progress < peak:
		return ease((progress - windup) / 0.2, 0.4)
	return 1.0 - ease((progress - peak) / (1.0 - peak), 2.2)


## The fourth blow, the one that knocks out.
func heavy() -> bool:
	return _knockout


## The storm level: a spark leaps from the struck Redite to the nearest other one.
func _chain_from(struck: Node) -> void:
	if not struck is Node2D:
		return
	var nearest: Node2D
	for other in player.get_tree().get_nodes_in_group(&"enemy"):
		if other == struck or other in _hits or not other is Node2D:
			continue
		var distance: float = other.global_position.distance_to(struck.global_position)
		if distance <= CHAIN_REACH and (nearest == null or distance < nearest.global_position.distance_to(struck.global_position)):
			nearest = other
	if nearest == null:
		return
	_hits.append(nearest)
	Combat.strike(nearest, damage(0.6), struck.global_position.x, effects())
	ArcFx.spawn(player.get_parent(), struck.global_position, nearest.global_position, color())
