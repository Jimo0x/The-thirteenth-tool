extends RefCounted
## Plays each sandbox room through input actions only, the way the owner will, and
## checks that the naive route fails wherever the room's mechanic is needed.
## The wall jump stays locked throughout (PlayerMotor.wall_jump_unlocked is false).

var t
var game: Game
var deaths := 0

const ACTIONS := [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"steal", &"shadow_power"]
const FULL_JUMP := 20


## False when the room is missing; the caller stops there.
func _enter(room_name: String) -> bool:
	var path := "res://scenes/rooms/%s.tscn" % room_name
	if not ResourceLoader.exists(path):
		t.ok(false, "%s.tscn exists" % room_name)
		return false
	game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room(path, &"start")
	deaths = 0
	game.player.died.connect(func() -> void: deaths += 1)
	t.ok(not game.player.motor.wall_jump_unlocked, "%s is played without the wall jump" % room_name)
	await t.physics_frames(10)
	return true


func _leave() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	game.queue_free()
	await t.physics_frames(1)


func _x() -> float:
	return game.player.global_position.x


func _y() -> float:
	return game.player.global_position.y


func hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await t.physics_frames(frames)
	Input.action_release(action)


func tap(action: StringName) -> void:
	await hold(action, 2)
	await t.physics_frames(2)


## Walks to `x` and stops there.
func run_to(x: float, max_frames := 900) -> void:
	var direction := signf(x - _x())
	var action := &"move_right" if direction > 0.0 else &"move_left"
	Input.action_press(action)
	for i in max_frames:
		if (x - _x()) * direction <= 0.0:
			break
		await t.physics_frames(1)
	Input.action_release(action)
	await t.physics_frames(8)


## Runs right, jumping as soon as the player is past `jump_x`, and keeps running.
func run_and_jump_at(jump_x: float, max_frames := 600) -> void:
	Input.action_press(&"move_right")
	for i in max_frames:
		if _x() >= jump_x:
			break
		await t.physics_frames(1)
	await hold(&"jump", FULL_JUMP)


## Runs toward `move`, hopping whenever grounded, until `done` is true. Releases everything.
func hop_until(done: Callable, max_frames := 1200, move := &"move_right") -> void:
	Input.action_press(move)
	var jump_left := 0
	for i in max_frames:
		if done.call():
			break
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				Input.action_release(&"jump")
		elif game.player.is_on_floor():
			Input.action_press(&"jump")
			jump_left = FULL_JUMP
		await t.physics_frames(1)
	Input.action_release(&"jump")
	Input.action_release(move)
	await t.physics_frames(2)


func _in_room(room_id: StringName) -> Callable:
	return func() -> bool: return game.room.room_id == room_id


func _wait_until(done: Callable, max_frames: int) -> void:
	for i in max_frames:
		if done.call():
			return
		await t.physics_frames(1)


func _shadow_count() -> int:
	return game.room.get_node("ShadowWorld").shadow_polygons().size()


# --- sandbox_01: a rail lamp slides a grate's shadow over the pit -------------

func test_sandbox_01_lever_slides_the_bridge_over_the_pit() -> void:
	if not await _enter("sandbox_01"):
		return
	await hop_until(func() -> bool: return _x() >= 200.0)
	await run_to(280.0)
	await tap(&"move_up")
	await t.physics_frames(300)  # the lamp travels the whole rail
	await hop_until(_in_room(&"sandbox_02"))
	t.eq(game.room.room_id, &"sandbox_02", "crossed on the shadow to the next room")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_01_far_lever_bridges_the_way_back() -> void:
	if not await _enter("sandbox_01"):
		return
	game.load_room("res://scenes/rooms/sandbox_01.tscn", &"from_sandbox_02")
	await t.physics_frames(10)
	await run_to(560.0)
	await tap(&"move_up")
	await t.physics_frames(300)
	await hop_until(_in_room(&"sandbox_05"), 1200, &"move_left")
	t.eq(game.room.room_id, &"sandbox_05", "crossed back and left for the last room")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_01_pit_is_too_wide_to_jump() -> void:
	if not await _enter("sandbox_01"):
		return
	await hop_until(func() -> bool: return _x() >= 200.0)
	await run_and_jump_at(318.0)
	await hold(&"dash", 4)
	await t.physics_frames(90)
	Input.action_release(&"move_right")
	t.ok(_y() > 200.0, "a running jump and dash still fall into the pit (y %s)" % _y())
	t.eq(game.room.room_id, &"sandbox_01", "still in the first room")
	await _leave()


# --- sandbox_02: a depth rail grows a pillar's shadow into a step -------------

func test_sandbox_02_bringing_the_lamp_closer_grows_a_step() -> void:
	if not await _enter("sandbox_02"):
		return
	await hop_until(func() -> bool: return _x() >= 290.0 and game.player.is_on_floor())
	await run_to(328.0)
	await tap(&"move_up")  # the lamp first backs away and the shadow shrinks
	await t.physics_frames(40)
	await tap(&"move_up")  # then comes closer and the shadow grows to the ledge
	await t.physics_frames(180)
	await hop_until(_in_room(&"sandbox_03"))
	t.eq(game.room.room_id, &"sandbox_03", "climbed the shadow to the next room")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_02_ledge_is_out_of_reach_without_the_lever() -> void:
	if not await _enter("sandbox_02"):
		return
	await hop_until(func() -> bool: return _x() >= 290.0 and game.player.is_on_floor())
	await run_to(328.0)
	var on_ledge := func() -> bool: return _x() > 400.0 and _y() < 144.0
	await hop_until(on_ledge, 300)
	t.ok(not on_ledge.call(), "never got onto the high ledge (at %s)" % game.player.global_position)
	t.eq(game.room.room_id, &"sandbox_02", "still in the room")
	await _leave()


# --- sandbox_03: light burns, darkness heals, a set-down lantern bridges ------

func test_sandbox_03_rest_in_the_dark_and_bridge_with_the_lantern() -> void:
	if not await _enter("sandbox_03"):
		return
	await run_to(480.0)
	t.ok(game.player.health.hp < 5, "the first pool of light burned (hp %d)" % game.player.health.hp)
	var burned: int = game.player.health.hp
	await _wait_until(func() -> bool: return game.player.darkness.value >= Tuning.DARKNESS.heal_cost, 480)
	await hold(&"move_down", 50)
	t.eq(game.player.health.hp, burned + 1, "resting in the dark healed")

	await run_to(680.0)
	await tap(&"move_up")
	t.eq(game.player.find_children("*", "PortableLantern", false, false).size(), 1, "picked up the lantern")
	await run_to(712.0)
	await tap(&"move_up")
	await t.physics_frames(2)
	t.eq(_shadow_count(), 0, "set down too far from the bar: no bridge")
	await tap(&"move_up")
	await run_to(760.0)
	await tap(&"move_up")
	await t.physics_frames(2)
	t.eq(_shadow_count(), 1, "set down by the bar: its shadow spans the pit")

	await run_and_jump_at(836.0)
	await hop_until(_in_room(&"sandbox_04"))
	t.eq(game.room.room_id, &"sandbox_04", "crossed the pit to the next room")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_03_pit_cannot_be_crossed_without_the_lantern() -> void:
	if not await _enter("sandbox_03"):
		return
	await run_and_jump_at(870.0, 900)
	await hold(&"dash", 4)
	await t.physics_frames(90)
	Input.action_release(&"move_right")
	t.ok(_y() > 200.0, "fell into the pit (y %s)" % _y())
	t.eq(game.room.room_id, &"sandbox_03", "still in the room")
	await _leave()


# --- sandbox_04: shutters and a mirror ----------------------------------------

func test_sandbox_04_close_to_pass_then_reopen_for_the_stairs() -> void:
	if not await _enter("sandbox_04"):
		return
	await run_to(96.0)
	await tap(&"move_up")  # the floodlight goes out, and the shadow wall with it
	await run_to(400.0)
	await tap(&"move_up")  # back on: the mirror relays it onto the cage
	await t.physics_frames(4)
	await hop_until(_in_room(&"sandbox_05"))
	t.eq(game.room.room_id, &"sandbox_05", "climbed the cage's shadow to the next room")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_04_shadow_wall_blocks_the_hall_while_lit() -> void:
	if not await _enter("sandbox_04"):
		return
	await hop_until(func() -> bool: return _x() >= 352.0, 300)
	t.ok(_x() < 352.0, "stopped by the bars' shadow (x %s)" % _x())
	await _leave()


func test_sandbox_04_stairs_need_the_light_back_on() -> void:
	if not await _enter("sandbox_04"):
		return
	await run_to(96.0)
	await tap(&"move_up")
	await hop_until(func() -> bool: return _x() >= 656.0, 420)
	t.ok(_x() < 656.0, "no stairs while the floodlight is out: stuck at the ledge's foot (x %s)" % _x())
	t.eq(game.room.room_id, &"sandbox_04", "still in the room")
	await _leave()


# --- sandbox_05: lantern bearers, a stolen shadow and its flash ---------------

func _nearest_bearer() -> LanternBearer:
	var nearest: LanternBearer
	for bearer: LanternBearer in game.get_tree().get_nodes_in_group(&"enemy"):
		if bearer.state == &"stunned":
			continue
		if nearest == null or absf(bearer.global_position.x - _x()) < absf(nearest.global_position.x - _x()):
			nearest = bearer
	return nearest


## Faces the bearer and swings until it sheds its shadow.
func _defeat(bearer: LanternBearer) -> void:
	for i in 40:
		if bearer.state == &"stunned":
			return
		var dx := bearer.global_position.x - _x()
		var toward := &"move_right" if dx > 0.0 else &"move_left"
		if absf(dx) > 24.0:
			await hold(toward, 4)
			continue
		await hold(toward, 1)
		await tap(&"attack")
		await t.physics_frames(12)


func test_sandbox_05_steal_a_shadow_and_flash_through_the_pair() -> void:
	if not await _enter("sandbox_05"):
		return
	await hop_until(func() -> bool: return _x() >= 200.0 and game.player.is_on_floor())
	var first := _nearest_bearer()
	await _defeat(first)
	t.eq(first.state, &"stunned", "the first bearer is down")
	var wisp: ShadowWisp = game.get_tree().get_first_node_in_group(&"shadow_wisp")
	t.ok(wisp != null, "its shadow floats free")
	if wisp != null:
		await run_to(wisp.global_position.x)
		await tap(&"steal")
	t.ok(game.player.stolen != null and game.player.stolen.power == &"flash", "stole the flash")

	await hop_until(func() -> bool: return _x() >= 500.0)
	Input.action_press(&"move_right")
	for i in 300:
		if _x() >= 690.0:
			break
		var bearer := _nearest_bearer()
		if bearer != null and bearer.global_position.distance_to(game.player.global_position) < 48.0:
			await tap(&"shadow_power")
		await t.physics_frames(1)
	await hop_until(_in_room(&"sandbox_01"))
	t.eq(game.room.room_id, &"sandbox_01", "out through the tunnel, back to the first room")
	t.ok(game.player.stolen != null and game.player.stolen.charges < 3, "the flash was used")
	t.eq(deaths, 0, "without dying")
	await _leave()


func test_sandbox_05_walking_into_the_pair_hurts() -> void:
	if not await _enter("sandbox_05"):
		return
	await hop_until(func() -> bool: return _x() >= 500.0)
	Input.action_press(&"move_right")
	await _wait_until(func() -> bool: return _x() >= 690.0, 300)
	Input.action_release(&"move_right")
	t.ok(game.player.health.hp < 5 or deaths > 0, "the bearers struck (hp %d)" % game.player.health.hp)
	await _leave()
