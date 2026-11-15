extends RefCounted

var t

const OPEN_ROW := "........................"


## Open room with a ShadowWorld and a solid floor at row 12 (y = 192 with 16 px tiles).
func _room() -> Room:
	var room := Room.new()
	room.room_id = &"test_steal"
	var rows := []
	for i in 12:
		rows.append(OPEN_ROW)
	rows.append("#".repeat(24))
	room.layout = "\n".join(rows)
	var shadow_world := ShadowWorld.new()
	shadow_world.name = "ShadowWorld"
	room.add_child(shadow_world)
	t.root.add_child(room)
	return room


func _bearer(room: Room, at: Vector2) -> LanternBearer:
	var bearer: LanternBearer = load("res://scenes/enemies/lantern_bearer.tscn").instantiate()
	bearer.position = at
	room.add_child(bearer)
	return bearer


func _player(room: Room, at: Vector2) -> Player:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = at
	room.add_child(player)
	return player


func _wisp(room: Room, power: StringName, at: Vector2) -> ShadowWisp:
	var wisp: ShadowWisp = load("res://scenes/combat/shadow_wisp.tscn").instantiate()
	wisp.power = power
	wisp.position = at
	room.add_child(wisp)
	return wisp


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await t.physics_frames(2)
	Input.action_release(action)
	await t.physics_frames(2)


func test_enemy_stuns_at_zero_hp_then_dies() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(100, 100))
	var exits := [0]
	bearer.tree_exiting.connect(func(): exits[0] += 1)
	for i in 3:
		bearer.take_hit(1, 0.0)
	t.eq(bearer.state, &"stunned", "stunned at zero hp")
	t.eq(room.find_children("*", "ShadowWisp", false, false).size(), 1, "one wisp appears")
	await t.physics_frames(80)
	t.eq(exits[0], 0, "still alive before stun_time")
	await t.physics_frames(20)
	t.eq(exits[0], 1, "freed exactly once after stun_time")
	room.queue_free()


func test_wisp_absorbs_once() -> void:
	var room := _room()
	var wisp := _wisp(room, &"flash", Vector2.ZERO)
	t.eq(wisp.absorb(), &"flash", "first absorb returns the power")
	t.eq(wisp.absorb(), &"", "second absorb returns nothing")
	room.queue_free()


func test_absorb_on_dissipation_frame() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(100, 100))
	var exits := [0]
	bearer.tree_exiting.connect(func(): exits[0] += 1)
	for i in 3:
		bearer.take_hit(1, 0.0)
	var wisp: ShadowWisp = room.find_children("*", "ShadowWisp", false, false)[0]
	# Both timers expire in the same step, then the player absorbs.
	bearer._physics_process(Tuning.STEAL.stun_time)
	wisp._physics_process(Tuning.STEAL.stun_time)
	var power := wisp.absorb()
	await t.physics_frames(2)
	t.eq(exits[0], 1, "enemy died exactly once")
	t.ok(power == &"flash" or power == &"", "power is granted or nothing, never garbage")
	room.queue_free()


func test_absorb_kills_enemy_immediately() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(100, 100))
	var exits := [0]
	bearer.tree_exiting.connect(func(): exits[0] += 1)
	for i in 3:
		bearer.take_hit(1, 0.0)
	var wisp: ShadowWisp = room.find_children("*", "ShadowWisp", false, false)[0]
	t.eq(wisp.absorb(), &"flash", "wisp carries the bearer's power")
	await t.physics_frames(2)
	t.eq(exits[0], 1, "enemy died on absorb")
	await t.physics_frames(100)
	t.eq(exits[0], 1, "and not a second time when its stun would have ended")
	room.queue_free()


func test_stolen_shadow_three_charges() -> void:
	var stolen := StolenShadow.of(&"flash")
	t.eq(stolen.charges, 3, "starts with three charges")
	var uses := [stolen.use(), stolen.use(), stolen.use(), stolen.use()]
	t.eq(uses, [true, true, true, false], "fourth use fails")


func test_new_steal_replaces_old() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	_wisp(room, &"flash", Vector2(100, 100))
	await _tap(&"steal")
	var first := player.stolen
	t.ok(first != null and first.power == &"flash", "stole the first shadow")
	first.use()
	_wisp(room, &"flash", Vector2(100, 100))
	await _tap(&"steal")
	t.ok(player.stolen != first, "replaced by the new one")
	t.eq(player.stolen.charges, 3, "with full charges")
	room.queue_free()


func test_steal_takes_nearest_wisp() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	var far := _wisp(room, &"far", Vector2(106, 100))
	var near := _wisp(room, &"near", Vector2(101, 100))
	await _tap(&"steal")
	t.eq(player.stolen.power, &"near", "nearest wisp absorbed")
	t.ok(is_instance_valid(far) and not far.is_queued_for_deletion(), "other wisp untouched")
	room.queue_free()


func test_flash_stuns_nearby_only() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	var near := _bearer(room, Vector2(150, 100))
	var far := _bearer(room, Vector2(180, 100))
	player.stolen = StolenShadow.of(&"flash")
	await _tap(&"shadow_power")
	t.eq(near.state, &"stunned", "bearer at 50 px stunned")
	t.ok(far.state != &"stunned", "bearer at 80 px not stunned")
	t.eq(player.stolen.charges, 2, "one charge spent")
	t.eq(player.find_children("*", "FlashRing", false, false).size(), 1, "the flash shows a ring")
	room.queue_free()


func test_flash_ring_reaches_the_flash_radius_then_fades() -> void:
	var ring := FlashRing.new()
	t.root.add_child(ring)
	await t.physics_frames(int(FlashRing.LIFETIME * 60.0) - 2)
	t.ok(ring.radius > Tuning.STEAL.flash_radius * 0.8, "the ring grows to the flash's reach (%s)" % ring.radius)
	await t.physics_frames(6)
	t.ok(not is_instance_valid(ring), "then it is gone")


func test_flash_stun_ends_without_killing() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(100, 100))
	bearer.stun(Tuning.STEAL.flash_stun)
	await t.physics_frames(70)
	t.ok(is_instance_valid(bearer) and bearer.state != &"stunned", "healthy bearer resumes after a flash")
	t.eq(room.find_children("*", "ShadowWisp", false, false).size(), 0, "no wisp from a flash")
	room.queue_free()


func test_flash_ignores_mirrors() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	var mirror: Mirror = load("res://scenes/props/mirror.tscn").instantiate()
	mirror.position = Vector2(120, 100)
	room.add_child(mirror)
	player.stolen = StolenShadow.of(&"flash")
	await _tap(&"shadow_power")
	t.eq(player.stolen.charges, 2, "flash fired with a mirror in range")
	t.ok(mirror.is_inside_tree(), "mirror untouched")
	room.queue_free()


func test_shadow_power_without_stolen_does_nothing() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	await _tap(&"shadow_power")
	t.eq(player.stolen, null, "still nothing stolen")
	player.stolen = StolenShadow.of(&"flash")
	player.stolen.charges = 0
	await _tap(&"shadow_power")
	t.eq(player.stolen.charges, 0, "no charges, no effect")
	room.queue_free()


func test_stunned_bearer_stops_burning() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(100, 100))
	var light: LightSource = bearer.get_node("Light")
	t.ok(light.enabled, "light on while patrolling")
	bearer.stun(1.0)
	t.ok(not light.enabled, "light off while stunned")
	await t.physics_frames(70)
	t.ok(light.enabled, "light back on after a flash stun")
	room.queue_free()


func test_contact_hurts_player_unless_stunned() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 100))
	var bearer := _bearer(room, Vector2(100, 100))
	await t.physics_frames(4)
	t.eq(player.health.hp, 4, "contact costs one hp")
	player.health.hp = 5
	player.health.iframes = 0.0
	bearer.stun(1.0)
	await t.physics_frames(4)
	t.eq(player.health.hp, 5, "stunned bearer is harmless")
	room.queue_free()


func test_player_attack_kills_bearer_in_three_hits() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 176))
	var bearer := _bearer(room, Vector2(118, 176))
	bearer.set_physics_process(false)  # keeps it still and harmless under the swings
	await t.physics_frames(30)
	for i in 3:
		await _tap(&"attack")
		await t.physics_frames(20)
	t.eq(bearer.state, &"stunned", "three swings stun the bearer")
	t.eq(room.find_children("*", "ShadowWisp", false, false).size(), 1, "its shadow floats free")
	room.queue_free()


func test_bearer_turns_at_ledge_and_wall() -> void:
	var room := _room()
	var bearer := _bearer(room, Vector2(20, 176))
	await t.physics_frames(300)
	t.ok(bearer.global_position.x > 8.0 and bearer.global_position.x < 24.0 * 16.0, "stays on its platform")
	t.ok(bearer.global_position.y < 200.0, "did not walk off")
	room.queue_free()
