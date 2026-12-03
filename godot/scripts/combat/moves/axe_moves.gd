class_name AxeMoves
extends Moveset
## Slow and heavy. A sideways cleave, an overhead chop that breaks guards, then a whirl: the axe
## goes all the way round her, striking both sides. Each is wound up behind the shoulder first. Down in the air (Hache d'armes on): the axe drags Ysolde
## into the floor, a shockwave that breaks guards too. Later the chop opens a gravity well,
## arcs lightning to a neighbour and splits the ground ahead.

## Hitbox (size, centre facing right), length, damage, and the blade's sweep (angles: rest is
## up behind the shoulder, 0 straight ahead, PI/2 straight down).
const SWINGS := {
	&"axe_1": {box = [Vector2(46, 32), Vector2(24, -4)], time = 0.36, damage = 1.0, sweep = [-2.4, 0.9]},
	&"axe_2": {box = [Vector2(42, 44), Vector2(22, -6)], time = 0.5, damage = 1.7, sweep = [-3.0, 1.45]},
	# Two whole turns round her, the second faster than the first.
	&"axe_3": {box = [Vector2(84, 40), Vector2(0, -6)], time = 0.6, damage = 2.0, sweep = [-3.0, -3.0 + 2.0 * TAU]},
	&"axe_air": {box = [Vector2(48, 42), Vector2(16, -4)], time = 0.38, damage = 1.1, sweep = [-2.6, 2.2]},
}
const COMBO := [&"axe_1", &"axe_2", &"axe_3"]
const REST_ANGLE := -2.1
## Share of a swing spent winding up, then falling.
const WINDUP := 0.35
const FALL := 0.25
const OVERSHOOT := 0.3
const GRACE := 0.3
const LUNGE := 60.0
const SLAM_SPEED := 560.0
const SLAM_RADIUS := 64.0
const SLAM_ANGLE := PI / 2.0
const CHAIN_REACH := 72.0
const WELL_RADIUS := 64.0
const QUAKE_REACH := 72.0

var _length := 0.0
var _hits: Array[Node] = []
var _combo := 0
var _grace := 0.0
var _queued := false
var _slamming := false
var _fell := false


func rooted() -> bool:
	return busy() and player.is_on_floor()


func busy() -> bool:
	return _slamming or _busy_left > 0.0


func start(input: MotorInput) -> void:
	_hits.clear()
	_queued = false
	_fell = false
	if not player.is_on_floor() and input.down and has(&"slam"):
		_slamming = true
		_animation = &"axe_slam"
		player.launch(Vector2(0, SLAM_SPEED))
		return
	if not player.is_on_floor():
		_animation = &"axe_air"
	else:
		if _grace <= 0.0:
			_combo = 0
		_animation = COMBO[_combo]
		_combo = (_combo + 1) % COMBO.size()
		_grace = GRACE
	_length = SWINGS[_animation].time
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
			GameFeel.shake(5.0, 0.25)
			var shock := effects()
			shock.guard_break = true
			Shockwave.spawn(player.get_parent(), player.global_position + Vector2(0, 14), color(), SLAM_RADIUS * data().scale, damage(2.0), Combat.ENEMY, shock)
		return
	if not busy():
		_grace = maxf(0.0, _grace - delta)
		return
	_busy_left -= delta
	if pressed:
		_queued = true
	var progress := 1.0 - _busy_left / _length
	if progress >= WINDUP and not _fell:
		_fall()
	if progress >= WINDUP and progress <= WINDUP + FALL:
		var swing: Dictionary = SWINGS[_animation]
		var before := _hits.size()
		player.hit_box(swing.box[0], swing.box[1], damage(swing.damage), _blow_effects(), _hits, color())
		if has(&"chain"):
			for target in _hits.slice(before):
				_chain_from(target)
	if busy():
		return
	var queued := _queued
	_animation = &""
	if queued:
		start(input)


## True while the blade falls (its live window), for AxeFx's trail and burning vein.
func falling() -> bool:
	var progress := 1.0 - _busy_left / _length if _length > 0.0 else 0.0
	return _slamming or (progress >= WINDUP and progress <= WINDUP + FALL + 0.1)


## Where the blade points (see SWINGS); AxeFx draws it there. It falls past its mark and the
## weight drags it back (OVERSHOOT), as an axe does.
func blade_angle() -> float:
	if _slamming:
		return SLAM_ANGLE
	if not busy() or _length <= 0.0:
		return REST_ANGLE
	var sweep: Array = SWINGS[_animation].sweep
	var progress := clampf(1.0 - _busy_left / _length, 0.0, 1.0)
	if progress < WINDUP:
		return lerpf(REST_ANGLE, sweep[0], ease(progress / WINDUP, 0.5))
	if progress < WINDUP + FALL:
		return lerpf(sweep[0], sweep[1] + OVERSHOOT, ease((progress - WINDUP) / FALL, 2.4))
	return lerpf(sweep[1] + OVERSHOOT, REST_ANGLE, ease((progress - WINDUP - FALL) / (1.0 - WINDUP - FALL), 3.0))


## The chop breaks guards; so does every blow of the axe in the air.
func _blow_effects() -> Dictionary:
	var out := effects()
	if _animation != &"axe_1" and has(&"guard_break"):
		out.guard_break = true
	return out


## The moment the blade falls: the step forward, the smear, the weight of it.
func _fall() -> void:
	_fell = true
	var swing: Dictionary = SWINGS[_animation]
	var facing := player.motor.facing
	if player.is_on_floor():
		player.launch(Vector2(facing * LUNGE, 0.0))
	var heavy := _animation in [&"axe_2", &"axe_3"]
	player.squash(Vector2(1.12, 0.88) if heavy else Vector2(1.06, 0.95))
	Sound.play(&"swing_heavy", 0.1)
	SlashFx.spawn(player.get_parent(), player.global_position + Vector2(facing * 4.0, -6.0), facing, 26.0 * data().scale, swing.sweep[0], swing.sweep[1], color(), 11.0 * data().scale)
	if not heavy:
		return
	GameFeel.shake(3.0, 0.15)
	if _animation == &"axe_3":
		_whirl(facing)
		return
	var ahead := player.global_position + Vector2(facing * 26.0, 0.0)
	if has(&"gravity"):
		GravityWell.spawn(player.get_parent(), ahead, WELL_RADIUS * data().scale, damage(0.8), color(), 0.45)
	if has(&"quake"):
		var quake := effects()
		quake.guard_break = true
		Shockwave.spawn(player.get_parent(), player.global_position + Vector2(facing * QUAKE_REACH * 0.5, 14.0), color(), QUAKE_REACH * data().scale * 0.6, damage(1.0), Combat.ENEMY, quake)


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


## The whirl's flourish: a ring of fire round her, the ground split under her feet, the room shakes.
func _whirl(facing: int) -> void:
	var parent := player.get_parent()
	var at := player.global_position
	var fire := color() * 1.5
	SlashFx.spawn(parent, at + Vector2(0, -6), facing, 44.0 * data().scale, -PI, PI, fire, 12.0 * data().scale)
	SlashFx.spawn(parent, at + Vector2(0, -6), facing, 30.0 * data().scale, PI, -PI, Color(2.4, 1.2, 0.4), 5.0)
	Shockwave.spawn(parent, at + Vector2(0, 12), fire, 72.0 * data().scale, 0, 0)
	ImpactFx.spawn(parent, at + Vector2(0, 10), Color(2.4, 1.4, 0.6), 34.0)
	Dust.spawn(parent, at + Vector2(-14, 14), &"land")
	Dust.spawn(parent, at + Vector2(14, 14), &"land")
	GameFeel.shake(6.0, 0.3)
	GameFeel.hit_stop(0.06)
	Sound.play(&"slam", 0.1)
	for i in 4:
		player.get_tree().create_timer(i * 0.05).timeout.connect(Afterimage.spawn.bind(parent, player.sprite()))
