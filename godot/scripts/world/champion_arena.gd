class_name ChampionArena
extends Node2D
## A champion's own room. Ysolde walks in and nothing stirs; as she nears the far way out, the
## gates at both openings fall like a dungeon's and the champion makes its entrance where it
## waits (its `entrance`: &"ground" — the earth shakes and cracks, it bursts out and smashes the
## floor coming down; &"above" — it drops from the dark of the vault and the floor cracks under
## it; &"flare" — a ring of its colour bursts where it stands and it is there). Ysolde turns to face it and the camera holds the two of them; then they
## speak (the first time only), breathing and stirring as they talk, its name is struck, and
## the fight begins. Felled, it is gone for good and so are the gates (see Room).

## Every champion fights to the same theme; the room's own comes back when it falls.
const TRACK := &"champion"
const TRIGGER_FROM_EXIT := 7.0 * 16.0
const LOOK := 0.6
const RUMBLE := 1.3
const BURST_HEIGHT := 64.0
const RISE := 0.35
const FALL := 0.22
const SMASH_RING := 90.0
const CRACKS := 7
const EARTH := Color("#6a4e38")
const EARTH_LIGHT := Color("#c09060")
const STONE := Color("#b8b0c4")
const GLOW := Color(2.2, 1.2, 0.5)
## While they speak: the champion's breath and sway, and the step each takes on its own lines.
const BREATH := 0.035
const SWAY := 0.04
const STEP := 7.0
const LEAN := 0.12
const DROP_HEIGHT := 180.0
const DROP := 0.45

signal started

## Champion glyph, set by Room.
var glyph := ""
var champion: Enemy
var _player: Player
var _arrival_x := INF
var _gates: Array[Gate] = []
var _started := false
var _cracks := 0.0
var _burst := false
var _time := 0.0
## Where the champion stands once out (its own _ready lifts a big body clear of the floor).
var _rest := Vector2.ZERO
var _speaking := false
## From the gates' fall to the fight: the camera holds both of them.
var _framing := false
var _sprite: AnimatedSprite2D


func _ready() -> void:
	z_index = Room.DECO_Z + 1
	champion = Champion.make(glyph)
	champion.position = position
	champion.visible = false
	champion.process_mode = Node.PROCESS_MODE_DISABLED
	# A child of the room, like any foe there: its gates look for it among the room's children.
	get_parent().add_child.call_deferred(champion)
	champion.ready.connect(func() -> void: _rest = champion.position, CONNECT_ONE_SHOT)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _framing:
		BossIntro.frame_both(_player, champion, delta)
	if _speaking:
		# It does not stand there like a post: it breathes and sways while they talk.
		_sprite.scale = Vector2(1.0 - BREATH * 0.5 * sin(_time * 3.0), 1.0 + BREATH * sin(_time * 3.0))
		_sprite.skew = SWAY * sin(_time * 1.7)
	if _started:
		return
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null or _player.is_dead():
		return
	if _arrival_x == INF:
		# On her first frame here: every gate of the room is laid by now.
		_arrival_x = _player.global_position.x
		_gates.assign(get_parent().find_children("*", "Gate", false, false))
	if _gates.is_empty():
		push_error("ChampionArena %s: the room has no gates (G) to shut." % glyph)
		set_physics_process(false)
		return
	var far_gate: Gate = _gates[0]
	for gate in _gates:
		if absf(gate.global_position.x - _arrival_x) > absf(far_gate.global_position.x - _arrival_x):
			far_gate = gate
	if absf(_player.global_position.x - far_gate.global_position.x) < TRIGGER_FROM_EXIT:
		begin()


## The doors fall and the champion comes.
func begin() -> void:
	if _started:
		return
	_started = true
	started.emit()
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_player.set_physics_process(false)
	_player.stand_facing(_where_it_stands().x)
	_framing = true
	for gate in _gates:
		gate.shut()
	Sound.play(&"slam", 0.0)
	GameFeel.shake(4.0, 0.3)
	Sound.music(&"")
	var scene := create_tween()
	scene.tween_interval(0.5)
	scene.tween_interval(LOOK)
	match _entrance():
		&"ground":
			scene.tween_callback(_rumble)
			scene.tween_property(self, "_cracks", 0.6, RUMBLE)
			scene.tween_callback(_burst_out)
			scene.tween_property(champion, "position", _rest + Vector2(0, -BURST_HEIGHT), RISE).from(_rest + Vector2(0, 24)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			scene.tween_property(champion, "position", _rest, FALL).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			scene.tween_callback(_smash)
		&"above":
			scene.tween_callback(_appear)
			scene.tween_property(champion, "position", _rest, DROP).from(_rest + Vector2(0, -DROP_HEIGHT)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			scene.tween_callback(_smash)
		&"flare":
			scene.tween_callback(_flare)
	scene.tween_interval(0.5)
	scene.tween_callback(_speak)


func _rumble() -> void:
	GameFeel.shake(3.0, RUMBLE)
	Sound.play(&"slam", 0.2, -12.0)
	for i in 5:
		get_tree().create_timer(i * RUMBLE / 5.0).timeout.connect(func() -> void:
			ImpactFx.spawn(get_parent(), global_position + Vector2(randf_range(-20, 20), 0), EARTH_LIGHT, 10.0)
			Sound.play(&"punch", 0.3, -14.0))


func _burst_out() -> void:
	_appear()
	ImpactFx.spawn(get_parent(), global_position, EARTH_LIGHT, 36.0)
	_throw_debris()
	GameFeel.shake(6.0, 0.3)


func _entrance() -> StringName:
	return Champion.ALL[glyph].entrance


func _appear() -> void:
	_burst = true
	champion.visible = true
	if champion.has_method(&"wake"):
		champion.wake()  # standing, not as a mound
	Sound.play(&"roar", 0.1)


## A ring of its colour bursts where it stands, and it is there.
func _flare() -> void:
	_appear()
	var color: Color = Champion.ALL[glyph].tint * 1.6
	Shockwave.spawn(get_parent(), global_position, color, SMASH_RING, 0, 0)
	ImpactFx.spawn(get_parent(), global_position + Vector2(0, -16), color, 56.0)
	GameFeel.shake(6.0, 0.35)
	GameFeel.hit_stop(0.1)
	Sound.play(&"bell", 0.0, -2.0)


func _smash() -> void:
	_cracks = 1.0
	Shockwave.spawn(get_parent(), global_position, GLOW, SMASH_RING, 0, 0)
	_throw_debris()
	ImpactFx.spawn(get_parent(), global_position, STONE, 48.0)
	GameFeel.shake(9.0, 0.45)
	GameFeel.hit_stop(0.12)
	Sound.play(&"slam", 0.0)


func _speak() -> void:
	var data: Dictionary = Champion.ALL[glyph]
	var met := "met:champion:%s" % glyph
	var words: Array = data.get("lines", []) if met not in _player.arsenal.found else []
	if met not in _player.arsenal.found:
		_player.arsenal.found.append(met)
	# Under the Game, like a boss's intro: at full resolution, not in the world's SubViewport.
	var host: Node = get_parent()
	while host != null and not host is Game:
		host = host.get_parent()
	var intro := BossIntro.present(host if host != null else get_tree().root, champion, data.name, data.epithet, words)
	intro.line_started.connect(_gesture)
	intro.finished.connect(_fight)
	_sprite = champion.get_node(^"Sprite") as AnimatedSprite2D
	# The strips of the Redites face left: turned to her.
	_sprite.flip_h = _player.global_position.x > champion.global_position.x
	_speaking = true
	_framing = false  # the intro holds the two of them now


## Where the champion stands once out, in the world.
func _where_it_stands() -> Vector2:
	return get_parent().to_global(_rest)


## On its own line, the speaker takes a step towards the other and back; the champion leans in.
func _gesture(speaker: String) -> void:
	var toward := signf(_player.global_position.x - champion.global_position.x)
	var step := create_tween()
	if speaker == BossIntro.YSOLDE:
		var from := _player.position
		step.tween_property(_player, "position:x", from.x - toward * STEP, 0.25).set_trans(Tween.TRANS_SINE)
		step.tween_property(_player, "position:x", from.x, 0.45).set_trans(Tween.TRANS_SINE)
		return
	step.tween_property(champion, "position:x", _rest.x + toward * STEP, 0.25).set_trans(Tween.TRANS_SINE)
	step.parallel().tween_property(_sprite, "rotation", -toward * LEAN, 0.25).set_trans(Tween.TRANS_SINE)
	step.tween_property(champion, "position:x", _rest.x, 0.45).set_trans(Tween.TRANS_SINE)
	step.parallel().tween_property(_sprite, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	Sound.play(&"punch", 0.3, -16.0)


func _fight() -> void:
	_speaking = false
	_framing = false
	if not is_instance_valid(champion):
		return
	_sprite.scale = Vector2.ONE
	_sprite.rotation = 0.0
	_sprite.skew = 0.0
	champion.process_mode = Node.PROCESS_MODE_INHERIT
	for child in champion.get_children():
		if child is Champion:
			child.engaged = true  # its walls of light are the gates here
			child.signature()
	_player.set_physics_process(true)
	Sound.music(TRACK)
	champion.died.connect(func(_mercy: bool) -> void: Sound.music((get_parent() as Room).music), CONNECT_ONE_SHOT)


## Clods and stones thrown up from where it breaks the ground.
func _throw_debris() -> void:
	var debris := CPUParticles2D.new()
	debris.one_shot = true
	debris.explosiveness = 0.9
	debris.amount = 26
	debris.lifetime = 1.1
	debris.direction = Vector2.UP
	debris.spread = 55.0
	debris.initial_velocity_min = 90.0
	debris.initial_velocity_max = 190.0
	debris.gravity = Vector2(0, 420)
	debris.scale_amount_min = 1.5
	debris.scale_amount_max = 3.5
	debris.color = EARTH_LIGHT
	debris.position = Vector2(0, 6)
	add_child(debris)
	debris.emitting = true
	debris.finished.connect(debris.queue_free)


## Before: the open grave it digs, a mound and the shovel stuck in it. Then the earth cracks.
func _draw() -> void:
	if not _burst and _entrance() == &"ground":
		draw_colored_polygon(PackedVector2Array([Vector2(-22, 8), Vector2(-14, 1), Vector2(14, 1), Vector2(22, 8)]), EARTH)
		draw_line(Vector2(-14, 1), Vector2(14, 1), EARTH_LIGHT, 1.0)
		draw_line(Vector2(16, 6), Vector2(20, -14), Color("#5a4630"), 1.5)  # the shovel
		draw_rect(Rect2(17.5, -18, 5, 5), STONE)
		var shiver := sin(_time * 40.0) * _cracks * 2.0
		draw_rect(Rect2(-30 + shiver, -20, 6, 28), STONE.darkened(0.3))  # the headstone
		draw_rect(Rect2(-33 + shiver, -12, 12, 3), STONE.darkened(0.3))
	for i in CRACKS:
		var angle := PI + (i + 0.5) * PI / CRACKS
		var reach := 46.0 * _cracks * (0.6 + 0.4 * sin(i * 2.3))
		var bend := Vector2.from_angle(angle + 0.3) * reach * 0.5
		var tip := Vector2(cos(angle) * reach, 8.0 - absf(sin(angle)) * 3.0)
		var crack := PackedVector2Array([Vector2(0, 8), Vector2(bend.x, 8), tip])
		draw_polyline(crack, Color(GLOW, 0.35), 3.0)  # embers glowing in the split earth
		draw_polyline(crack, Color(GLOW, 0.9), 1.0)
