class_name BladeMoves
extends Moveset
## The blades: the longsword, the short sword and the spear. Each has its three-hit ground combo,
## an air blow, a down-strike that bounces off what it hits and a crouching blow (STYLES).

## Per swing: the animation, its length (s), damage (in units of the level's damage), hitbox
## (size, centre for a hero facing right), the blade's sweep (angles, 0 straight ahead, PI/2
## straight down; BladeFx draws it, SlashFx smears it) and how far it thrusts out at its peak.
## Optional: `hop` (a launch, facing right), `guard_break`, `finisher` (the third hit, see
## _finish), `path`: the blade's own dance over the whole swing, [share of the swing, angle,
## thrust] keys eased into each other, in place of the straight sweep (a wind-up behind her, the
## cut through the live window, the follow-through after).
const STYLES := {
	&"sword": {
		combo = [
			# Raised high behind her, then a long diagonal down-cut.
			{anim = &"sword_1", time = 0.30, damage = 1.0, box = [Vector2(36, 30), Vector2(22, -4)], sweep = [-1.4, 0.9], thrust = 0.0,
				path = [[0.0, -0.6, 0.0], [0.22, -2.0, -2.0], [0.45, 0.9, 3.0], [0.65, 1.3, 0.0], [1.0, 0.8, 0.0]]},
			# Turned under, then a rising back-cut.
			{anim = &"sword_2", time = 0.30, damage = 1.0, box = [Vector2(36, 30), Vector2(22, -4)], sweep = [1.1, -1.2], thrust = 0.0,
				path = [[0.0, 1.2, 0.0], [0.22, 1.7, -2.0], [0.45, -1.3, 3.0], [0.65, -1.7, 0.0], [1.0, -1.0, 0.0]]},
			# Leaps and draws a full crescent over her head down into the ground: breaks guards.
			{anim = &"sword_3", time = 0.42, damage = 1.8, box = [Vector2(48, 40), Vector2(24, -6)], sweep = [-2.2, 1.4], thrust = 0.0, hop = Vector2(90, -150), guard_break = true, finisher = true,
				path = [[0.0, -0.4, 0.0], [0.2, -3.2, -3.0], [0.55, 1.5, 5.0], [0.68, 1.75, 2.0], [1.0, 1.4, 0.0]]},
		],
		# A whole wheel of the blade round her in the air.
		air = {anim = &"sword_air", time = 0.34, damage = 1.2, box = [Vector2(44, 40), Vector2(18, -4)], sweep = [-2.6, 1.8], thrust = 0.0,
			path = [[0.0, -1.2, 0.0], [0.2, -1.6, 0.0], [0.65, -1.6 + TAU, 3.0], [1.0, -1.6 + TAU, 0.0]]},
		pogo = {anim = &"sword_pogo", time = 0.34, damage = 1.2, box = [Vector2(26, 28), Vector2(0, 24)], sweep = [0.4, 2.7], thrust = 0.0},
		crouch = {anim = &"sword_crouch", time = 0.24, damage = 0.9, box = [Vector2(40, 14), Vector2(24, 8)], sweep = [-0.2, 0.6], thrust = 0.0},
	},
	&"short_sword": {
		combo = [
			{anim = &"stab", time = 0.2, damage = 1.0, box = [Vector2(30, 16), Vector2(20, -4)], sweep = [0.0, 0.0], thrust = 7.0},
			{anim = &"sword_2", time = 0.22, damage = 1.0, box = [Vector2(32, 28), Vector2(18, -4)], sweep = [1.0, -1.3], thrust = 0.0},
			# Darts through the foe, blade first.
			{anim = &"stab", time = 0.32, damage = 1.7, box = [Vector2(44, 20), Vector2(22, -4)], sweep = [0.0, 0.0], thrust = 10.0, hop = Vector2(260, 0), finisher = true},
		],
		air = {anim = &"sword_air", time = 0.26, damage = 1.1, box = [Vector2(34, 32), Vector2(16, -4)], sweep = [-2.4, 1.6], thrust = 0.0},
		pogo = {anim = &"sword_pogo", time = 0.28, damage = 1.1, box = [Vector2(22, 26), Vector2(0, 22)], sweep = [PI / 2.0, PI / 2.0], thrust = 6.0},
		crouch = {anim = &"sword_crouch", time = 0.18, damage = 0.9, box = [Vector2(30, 14), Vector2(20, 8)], sweep = [0.3, 0.3], thrust = 6.0},
	},
	&"spear": {
		combo = [
			# Drawn back, then two jabs in one breath.
			{anim = &"stab", time = 0.32, damage = 1.0, box = [Vector2(58, 12), Vector2(38, -4)], sweep = [0.0, 0.0], thrust = 14.0,
				path = [[0.0, 0.0, -8.0], [0.28, 0.0, 16.0], [0.4, 0.05, 0.0], [0.55, -0.05, 16.0], [0.7, 0.0, 4.0], [1.0, 0.0, 0.0]]},
			# The head dropped low, then swept up through the foe.
			{anim = &"stab", time = 0.32, damage = 1.1, box = [Vector2(58, 12), Vector2(38, -4)], sweep = [0.9, -0.9], thrust = 14.0,
				path = [[0.0, 0.8, -4.0], [0.25, 1.0, -6.0], [0.55, -0.9, 12.0], [0.7, -1.1, 8.0], [1.0, -0.6, 0.0]]},
			# A full turn of the shaft round her, then a lunge out of the turn: hits both sides,
			# breaks guards.
			{anim = &"spin", time = 0.5, damage = 1.6, box = [Vector2(100, 34), Vector2(0, -6)], sweep = [-PI, PI], thrust = 6.0, guard_break = true, finisher = true,
				path = [[0.0, 0.0, 0.0], [0.15, -0.3, -4.0], [0.55, TAU - 0.3, 4.0], [0.7, TAU, 20.0], [0.85, TAU, 18.0], [1.0, TAU, 0.0]]},
		],
		air = {anim = &"stab", time = 0.32, damage = 1.1, box = [Vector2(56, 14), Vector2(34, -2)], sweep = [0.35, 0.35], thrust = 12.0,
			path = [[0.0, 0.35, -6.0], [0.3, 0.35, 14.0], [0.45, 0.4, 2.0], [0.6, 0.3, 14.0], [1.0, 0.35, 0.0]]},
		pogo = {anim = &"sword_pogo", time = 0.36, damage = 1.3, box = [Vector2(18, 40), Vector2(0, 30)], sweep = [PI / 2.0, PI / 2.0], thrust = 12.0},
		crouch = {anim = &"sword_crouch", time = 0.3, damage = 1.0, box = [Vector2(58, 12), Vector2(36, 8)], sweep = [0.15, 0.15], thrust = 14.0},
	},
}
const AIR_BLADE_SPEED := 300.0
const TRAIL_EVERY := 0.035

var _swing := {}
var _hits: Array[Node] = []
var _smeared := false
var _combo := 0
var _grace := 0.0
var _queued := false
var _struck := false
var _trail_left := 0.0


func rooted() -> bool:
	return busy() and not _swing.has("hop") and _swing.anim != &"sword_air" and player.is_on_floor()


func start(input: MotorInput) -> void:
	var style: Dictionary = STYLES[weapon_id]
	_hits.clear()
	_smeared = false
	_struck = false
	_queued = false
	if not player.is_on_floor():
		_swing = style.pogo if input.down else style.air
	elif player.motor.state == &"crouch":
		_swing = style.crouch
	else:
		if _grace <= 0.0:
			_combo = 0
		if from_slide:
			_combo = 2  # out of a slide, straight into the finisher
		_swing = style.combo[_combo]
		_combo = (_combo + 1) % 3
		_grace = Tuning.COMBAT.comboGrace
		if _swing.has("hop"):
			player.launch(Vector2(player.motor.facing * _swing.hop.x, _swing.hop.y))
	_animation = _swing.anim
	_busy_left = _swing.time


func tick(delta: float, input: MotorInput, pressed: bool, _held: bool, _released: bool) -> void:
	if not busy():
		_grace = maxf(0.0, _grace - delta)
		return
	_busy_left -= delta
	if pressed and _busy_left <= Tuning.COMBAT.comboBuffer:
		_queued = true
	var progress := _progress()
	var pogo: bool = _swing == STYLES[weapon_id].pogo
	# The down-strike cuts from the first frame: falling fast, a late blade lands her on the spikes.
	var active_from: float = 0.0 if pogo else Tuning.COMBAT.activeFrom
	if progress >= active_from and progress <= Tuning.COMBAT.activeTo:
		if not _smeared:
			_smear()
		var blow := effects()
		if _swing.get("guard_break", false):
			blow.guard_break = true
		var landed := player.hit_box(_swing.box[0], _swing.box[1], damage(_swing.damage), blow, _hits, color())
		if landed and pogo:
			player.bounce()
		if landed and not _struck and _swing.get("finisher", false):
			_struck = true
			_land_finisher()
	if _swing.get("finisher", false):
		_trail(delta)
	if busy():
		return
	var queued := _queued
	_animation = &""
	if queued:
		start(input)


## Where the blade points while it swings (see STYLES); BladeFx draws it there.
func blade_angle() -> float:
	if _swing.has("path"):
		return _along(_swing.path).x
	var sweep: Array = _swing.sweep
	return lerpf(sweep[0], sweep[1], ease(_active_share(), 0.6))


## How far the blade is thrust out of her grip, peaking mid-blow.
func blade_reach() -> float:
	if _swing.has("path"):
		return _along(_swing.path).y
	return _swing.thrust * sin(PI * _active_share())


## The (angle, thrust) the path is at now, eased from key to key.
func _along(path: Array) -> Vector2:
	var progress := _progress()
	var key := 1
	while key < path.size() - 1 and path[key][0] < progress:
		key += 1
	var a: Array = path[key - 1]
	var b: Array = path[key]
	var weight := smoothstep(a[0], b[0], progress)
	return Vector2(lerpf(a[1], b[1], weight), lerpf(a[2], b[2], weight))


func _progress() -> float:
	return clampf(1.0 - _busy_left / _swing.time, 0.0, 1.0)


## 0 before the blade is live, 1 once it has gone by.
func _active_share() -> float:
	var combat := Tuning.COMBAT
	return clampf((_progress() - combat.activeFrom) / (combat.activeTo - combat.activeFrom), 0.0, 1.0)


func _smear() -> void:
	_smeared = true
	var finisher: bool = _swing.get("finisher", false)
	Sound.play(&"swing_heavy" if finisher else &"swing")
	var look := data()
	var facing := player.motor.facing
	if _swing.sweep[0] != _swing.sweep[1]:
		var centre := player.global_position + Vector2(facing * _swing.box[1].x * 0.3, _swing.box[1].y)
		SlashFx.spawn(player.get_parent(), centre, facing, (_swing.box[0].x * 0.6 + 2.0) * look.scale, _swing.sweep[0], _swing.sweep[1], look.color, 9.0 * look.scale)
	if not finisher:
		return
	_finish()
	if weapon_id != &"sword":
		return
	if has(&"air_blade"):
		var blade := Projectile.shoot(player.get_parent(), player.global_position + Vector2(facing * 14, -4), Vector2(facing * AIR_BLADE_SPEED, 0), damage(0.8), Combat.ENEMY, look.color, Projectile.Look.BLADE)
		blade.pierce = 2
		blade.effects = effects()
	if has(&"toll_wave"):
		Shockwave.spawn(player.get_parent(), player.global_position, look.color, 64.0, damage(0.7), Combat.ENEMY, effects())


## The third hit's flourish, each blade its own: the longsword's cleave splits the air twice and
## a ring bursts from where it falls; the short sword crosses an X at the end of its dart; the
## spear's turn leaves two rings and a gust round her.
func _finish() -> void:
	var look := data()
	var facing := player.motor.facing
	var at := player.global_position
	var parent := player.get_parent()
	var bright: Color = look.color * 1.4
	match weapon_id:
		&"sword":
			SlashFx.spawn(parent, at + Vector2(facing * 10, -8), facing, 36.0 * look.scale, -2.6, 1.7, bright, 13.0 * look.scale)
			SlashFx.spawn(parent, at + Vector2(facing * 6, -6), facing, 24.0 * look.scale, -1.8, 1.2, Color.WHITE * 1.6, 4.0)
			Shockwave.spawn(parent, at + Vector2(facing * 26, 12), bright, 56.0 * look.scale, 0, 0)
			Dust.spawn(parent, at + Vector2(facing * 26, 14), &"land")
			GameFeel.shake(4.0, 0.2)
		&"short_sword":
			var ahead := at + Vector2(facing * 34, -4)
			SlashFx.spawn(parent, ahead, facing, 18.0 * look.scale, -2.3, -0.8, bright, 8.0)
			SlashFx.spawn(parent, ahead, facing, 18.0 * look.scale, 2.3, 0.8, bright, 8.0)
			ImpactFx.spawn(parent, ahead, bright, 22.0)
			Dust.spawn(parent, at + Vector2(0, 14), &"dash")
			GameFeel.shake(2.5, 0.15)
		&"spear":
			SlashFx.spawn(parent, at + Vector2(0, -6), facing, 50.0 * look.scale, -PI, PI, bright, 6.0)
			SlashFx.spawn(parent, at + Vector2(0, -6), facing, 34.0 * look.scale, PI, -PI, Color.WHITE * 1.5, 3.0)
			Shockwave.spawn(parent, at + Vector2(0, 10), bright, 60.0 * look.scale, 0, 0)
			Dust.spawn(parent, at + Vector2(-12, 14), &"land")
			Dust.spawn(parent, at + Vector2(12, 14), &"land")
			GameFeel.shake(3.5, 0.2)


## The third hit lands: time catches for a beat and the blow flares where it bit.
func _land_finisher() -> void:
	GameFeel.hit_stop(0.08)
	GameFeel.shake(5.0, 0.2)
	var at := player.global_position + Vector2(player.motor.facing * _swing.box[1].x, _swing.box[1].y)
	ImpactFx.spawn(player.get_parent(), at, data().color * 1.6, 30.0)


## While the third hit runs, she leaves ghosts of herself behind.
func _trail(delta: float) -> void:
	_trail_left -= delta
	if _trail_left > 0.0:
		return
	_trail_left = TRAIL_EVERY
	Afterimage.spawn(player.get_parent(), player.sprite())
