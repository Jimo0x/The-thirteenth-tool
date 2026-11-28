class_name BowMoves
extends Moveset
## Hold to draw, release to loose. A full draw shoots a faster arrow that pierces. Quick shots
## chain: the third in a row looses a fan of arrows. Up aims high.

const FULL_DRAW := 0.6
const RECOVERY := 0.2
const SPEED := 420.0
const CHARGED_SPEED := 640.0
const DROP := 90.0
const SPREAD := 0.12
const UP_ANGLE := -0.75
const BLAST_RADIUS := 44.0
## Between two quick shots, the chain holds this long.
const VOLLEY_GRACE := 0.45
const VOLLEY_ARROWS := 3

var _drawing := false
var _draw_time := 0.0
var _bow: BowFx
var _quick_shots := 0
var _volley_left := 0.0


func rooted() -> bool:
	return _drawing and player.is_on_floor()


func busy() -> bool:
	return _drawing or _busy_left > 0.0


func start(_input: MotorInput) -> void:
	_ensure_bow()
	_drawing = true
	_draw_time = 0.0
	_animation = &"bow_draw"


func cancel() -> void:
	super()
	_drawing = false
	if _bow != null:
		_bow.draw_amount = 0.0


func tick(delta: float, input: MotorInput, _pressed: bool, held: bool, _released: bool) -> void:
	if _drawing:
		_draw_time += delta
		_bow.draw_amount = minf(_draw_time / FULL_DRAW, 1.0)
		_bow.aim = UP_ANGLE if input.up else 0.0
		# In the air there is no time to draw: it looses at once.
		if not held or not player.is_on_floor():
			_loose(input)
		return
	if _busy_left > 0.0:
		_busy_left -= delta
		if _busy_left <= 0.0:
			_animation = &""
		return
	_volley_left = maxf(0.0, _volley_left - delta)
	if _volley_left <= 0.0:
		_quick_shots = 0


func _loose(input: MotorInput) -> void:
	_drawing = false
	_busy_left = RECOVERY
	_animation = &"bow_loose"
	var charged := _draw_time >= FULL_DRAW
	Sound.play(&"bow")
	var count := 3 if has(&"spread") else 1
	if player.arsenal.wears(&"empenne"):
		count += 1
	_quick_shots = 0 if charged else _quick_shots + 1
	_volley_left = VOLLEY_GRACE
	var volley := _quick_shots == 3
	if volley:
		_quick_shots = 0
		count += VOLLEY_ARROWS - 1
		_volley_flourish()
	var aim := UP_ANGLE if input.up else 0.0
	for i in count:
		var angle := aim + (i - (count - 1) / 2.0) * SPREAD
		var direction := Vector2.from_angle(angle) * Vector2(player.motor.facing, 1)
		var arrow := Projectile.shoot(player.get_parent(), player.global_position + Vector2(player.motor.facing * 10, -6), direction * (CHARGED_SPEED if charged else SPEED), damage(1.5 if charged else 1.0), Combat.ENEMY, color())
		arrow.gravity = 0.0 if charged else DROP
		arrow.pierce = 2 if charged else 0
		arrow.effects = effects()
		arrow.shooter = player
		if charged and has(&"blast"):
			arrow.blast_radius = BLAST_RADIUS
	_bow.draw_amount = 0.0


func _ensure_bow() -> void:
	if _bow == null:
		_bow = player.get_node(^"Bow")


## The volley kicks: the string cracks, light bursts off the bow and the recoil pushes her back.
func _volley_flourish() -> void:
	var facing := player.motor.facing
	var at := player.global_position + Vector2(facing * 12, -6)
	ImpactFx.spawn(player.get_parent(), at, color() * 1.6, 26.0)
	Shockwave.spawn(player.get_parent(), at, color(), 30.0, 0, 0)
	Sound.play(&"swing_heavy", 0.1)
	GameFeel.shake(3.0, 0.15)
	if player.is_on_floor():
		player.launch(Vector2(-facing * 120.0, 0.0))
