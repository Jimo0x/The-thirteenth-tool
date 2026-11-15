extends RefCounted

var t

const OPEN_ROW := "........................"


## Open room with a ShadowWorld; props are added by the tests.
func _room() -> Room:
	var room := Room.new()
	room.room_id = &"test_props"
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


func _prop(room: Room, path: String, at: Vector2) -> Node2D:
	var prop: Node2D = load(path).instantiate()
	prop.position = at
	room.add_child(prop)
	return prop


func _player(room: Room, at: Vector2) -> Player:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = at
	room.add_child(player)
	player.room = room
	return player


func _lamp(room: Room, at: Vector2) -> LightSource:
	var lamp := LightSource.new()
	lamp.position = at
	room.add_child(lamp)
	return lamp


func _press_up() -> void:
	Input.action_press(&"move_up")
	await t.physics_frames(2)
	Input.action_release(&"move_up")
	await t.physics_frames(2)


func test_rail_lamp_clamps_to_end() -> void:
	var room := _room()
	var lamp: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(10, 20))
	lamp.start = Vector2(10, 20)
	lamp.end = Vector2(110, 20)
	lamp.set_moving(1)
	await t.physics_frames(180)
	t.eq(lamp.position, lamp.end, "stopped at the end of the rail")
	room.queue_free()


func test_depth_rail_clamps_z() -> void:
	var room := _room()
	var lamp: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(10, 20))
	lamp.depth_rail = true
	lamp.set_moving(1)
	await t.physics_frames(600)
	t.near(lamp.z, lamp.z_max, 0.0001, "z stops at z_max")
	lamp.set_moving(-1)
	await t.physics_frames(600)
	t.near(lamp.z, lamp.z_min, 0.0001, "z stops at z_min")
	room.queue_free()


func test_lever_reverses_rail() -> void:
	var room := _room()
	var lamp: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(60, 20))
	lamp.name = "Lamp"
	lamp.start = Vector2(10, 20)
	lamp.end = Vector2(110, 20)
	var lever: Lever = _prop(room, "res://scenes/props/lever.tscn", Vector2(200, 20))
	lever.target = ^"../Lamp"
	lever.interacted.emit(null)
	await t.physics_frames(30)
	t.ok(lamp.position.x > 60.0, "first use sends the lamp toward the end")
	lever.interacted.emit(null)
	var after_first := lamp.position.x
	await t.physics_frames(30)
	t.ok(lamp.position.x < after_first, "second use reverses it")
	room.queue_free()


func test_mirror_rotates_on_hit() -> void:
	var room := _room()
	var mirror: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(100, 100))
	var light: LightSource = mirror.get_node("Light")
	t.eq(light.direction, Vector2.RIGHT, "starts facing right")
	mirror.take_hit(1, 0.0)
	t.ok(light.direction.is_equal_approx(Vector2.RIGHT.rotated(PI / 4)), "one hit turns one step")
	room.queue_free()


func test_mirror_inactive_without_light() -> void:
	var room := _room()
	var mirror: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(100, 100))
	await t.physics_frames(3)
	t.ok(not mirror.get_node("Light").enabled, "dark mirror emits nothing")
	room.queue_free()


func test_mirror_active_when_lit() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 40))
	lamp.z = 2.5
	var mirror: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(100, 100))
	await t.physics_frames(3)
	var light: LightSource = mirror.get_node("Light")
	t.ok(light.enabled, "lit mirror emits")
	t.eq(light.z, 2.5, "takes the z of the light that lights it")
	lamp.enabled = false
	await t.physics_frames(3)
	t.ok(not light.enabled, "stops when the light goes out")
	room.queue_free()


func test_mirror_ignores_its_own_light() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 40))
	var mirror: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(100, 100))
	await t.physics_frames(3)
	lamp.enabled = false
	await t.physics_frames(3)
	t.ok(not mirror.get_node("Light").enabled, "own light cannot keep it lit")
	room.queue_free()


func test_mirror_rotates_when_player_attacks_it() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 150))
	await t.physics_frames(60)
	var mirror: Mirror = _prop(room, "res://scenes/props/mirror.tscn", player.position + Vector2(15, 0))
	await t.physics_frames(2)
	player.motor.facing = 1
	Input.action_press(&"attack")
	await t.physics_frames(3)
	Input.action_release(&"attack")
	await t.physics_frames(10)
	var light: LightSource = mirror.get_node("Light")
	t.ok(light.direction.is_equal_approx(Vector2.RIGHT.rotated(PI / 4)), "attack turned the mirror")
	room.queue_free()


func test_shutter_toggles_light() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 40))
	lamp.name = "Lamp"
	var shutter: Shutter = _prop(room, "res://scenes/props/shutter.tscn", Vector2(200, 100))
	shutter.target = ^"../Lamp"
	shutter.interacted.emit(null)
	t.ok(not lamp.enabled, "closed")
	shutter.interacted.emit(null)
	t.ok(lamp.enabled, "open again")
	room.queue_free()


func _interactable(room: Room, at: Vector2) -> Interactable:
	var interactable := Interactable.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	interactable.add_child(shape)
	interactable.position = at
	room.add_child(interactable)
	return interactable


func test_interact_picks_only_the_nearest() -> void:
	var room := _room()
	_player(room, Vector2(100, 150))
	var near := _interactable(room, Vector2(104, 150))
	var far := _interactable(room, Vector2(94, 150))
	var used := []
	near.interacted.connect(func(_by: Player) -> void: used.append("near"))
	far.interacted.connect(func(_by: Player) -> void: used.append("far"))
	await t.physics_frames(5)
	await _press_up()
	t.eq(used, ["near"], "only the nearest reacts")
	room.queue_free()


func test_lantern_pick_up_registers_light_and_casts_shadow() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 150))
	await t.physics_frames(60)
	var lantern: PortableLantern = _prop(room, "res://scenes/props/portable_lantern.tscn", player.position)
	var caster := ShadowCaster.new()
	caster.position = Vector2(100, 120)
	caster.z = 1.0
	caster.polygon = PackedVector2Array([Vector2(-6, -2), Vector2(6, -2), Vector2(6, 2), Vector2(-6, 2)])
	room.add_child(caster)
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	await t.physics_frames(2)
	await _press_up()
	var light: LightSource = lantern.get_node("Light")
	t.eq(lantern.get_parent(), player, "carried by the player")
	t.ok(shadow_world.lights().has(light), "light registered with the room")
	t.near(light.global_position.y, player.global_position.y - 18.0, 0.01, "above the head")
	t.eq(shadow_world.shadow_polygons().size(), 1, "the caster now throws a shadow")
	room.queue_free()


func test_lantern_put_down_returns_to_room() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 150))
	await t.physics_frames(60)
	var lantern: PortableLantern = _prop(room, "res://scenes/props/portable_lantern.tscn", player.position)
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	await t.physics_frames(2)
	await _press_up()
	await _press_up()
	t.eq(lantern.get_parent(), room, "back in the room")
	t.near(lantern.global_position.y, player.global_position.y + Player.BODY_SIZE.y / 2.0, 0.01, "at the player's feet")
	t.ok(shadow_world.lights().has(lantern.get_node("Light")), "still tracked by the room")
	room.queue_free()


func test_lantern_light_sits_one_above_the_player_plane() -> void:
	var room := _room()
	var lantern: PortableLantern = _prop(room, "res://scenes/props/portable_lantern.tscn", Vector2(100, 150))
	t.eq(lantern.get_node("Light").z, ShadowProjection.PLAYER_Z + 1.0, "z set from PLAYER_Z")
	room.queue_free()


func test_mirrors_do_not_light_each_other() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 40))
	var left: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(100, 100))
	var right: Mirror = _prop(room, "res://scenes/props/mirror.tscn", Vector2(130, 100))
	await t.physics_frames(5)
	t.ok(left.get_node("Light").enabled and right.get_node("Light").enabled, "both lit by the lamp")
	lamp.enabled = false
	await t.physics_frames(5)
	t.ok(not left.get_node("Light").enabled, "left mirror dark")
	t.ok(not right.get_node("Light").enabled, "right mirror dark")
	room.queue_free()


func test_hitting_a_mirror_grants_no_darkness() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 150))
	await t.physics_frames(60)
	_prop(room, "res://scenes/props/mirror.tscn", player.position + Vector2(15, 0))
	await t.physics_frames(2)
	var hits := []
	player.hit_enemy.connect(func(node: Node) -> void: hits.append(node))
	Input.action_press(&"attack")
	await t.physics_frames(3)
	Input.action_release(&"attack")
	await t.physics_frames(10)
	t.eq(hits, [], "no hit_enemy for a mirror")
	t.ok(player.darkness.value < Tuning.DARKNESS.per_hit, "no darkness from the hit")
	room.queue_free()


func test_carrying_a_lantern_up_always_puts_it_down() -> void:
	var room := _room()
	var player := _player(room, Vector2(100, 150))
	await t.physics_frames(60)
	var lantern: PortableLantern = _prop(room, "res://scenes/props/portable_lantern.tscn", player.position)
	await t.physics_frames(2)
	await _press_up()
	var lever := _interactable(room, player.position + Vector2(1, 0))
	var lever_used := []
	lever.interacted.connect(func(_by: Player) -> void: lever_used.append(true))
	await t.physics_frames(3)
	await _press_up()
	t.eq(lantern.get_parent(), room, "lantern put down although the lever is nearer")
	t.eq(lever_used, [], "lever untouched")
	room.queue_free()


func test_mirror_outside_a_room_reports_it() -> void:
	t.expect_error("not inside a Room")
	var mirror: Mirror = load("res://scenes/props/mirror.tscn").instantiate()
	t.root.add_child(mirror)
	mirror.queue_free()
	t.ok(not mirror.is_physics_processing(), "mirror stops processing")


func test_lantern_carried_out_of_its_room_is_gone_and_returns_home() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	await t.physics_frames(2)
	var lantern: PortableLantern = game.room.get_node("Lantern")
	var home := lantern.global_position
	game.player.global_position = home
	await t.physics_frames(3)
	await _press_up()
	t.eq(lantern.get_parent(), game.player, "picked up")
	game.player.global_position = game.room.get_node("ExitToSandbox").global_position
	await t.physics_frames(10)
	t.eq(game.room.room_id, &"sandbox_01", "left through the exit")
	t.ok(not is_instance_valid(lantern), "the lantern did not follow")
	t.eq(game.player.find_children("*", "PortableLantern", false, false).size(), 0, "player carries nothing")
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	await t.physics_frames(2)
	t.eq(game.room.get_node("Lantern").global_position, home, "lantern back at its spawn")
	game.queue_free()


func _bar(room: Room, at: Vector2) -> ShadowCaster:
	var caster := ShadowCaster.new()
	caster.position = at
	caster.z = 1.0
	caster.polygon = PackedVector2Array([Vector2(-6, -2), Vector2(6, -2), Vector2(6, 2), Vector2(-6, 2)])
	room.add_child(caster)
	return caster


func test_cone_light_projects_only_what_it_points_at() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 100))
	lamp.cone_half_angle = 0.4
	lamp.direction = Vector2.LEFT
	_bar(room, Vector2(140, 100))
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	await t.physics_frames(2)
	t.eq(shadow_world.shadow_polygons().size(), 0, "a cone pointed away casts no shadow of a caster in range")
	lamp.direction = Vector2.RIGHT
	await t.physics_frames(2)
	t.eq(shadow_world.shadow_polygons().size(), 1, "turned toward the caster, it does")
	room.queue_free()


func test_mirror_turns_its_shadow_onto_the_caster() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 75))
	lamp.radius = 30.0  # the lamp itself cannot reach the bar
	var mirror: Mirror = load("res://scenes/props/mirror.tscn").instantiate()
	mirror.position = Vector2(100, 100)
	mirror.initial_angle = PI
	room.add_child(mirror)
	_bar(room, Vector2(160, 100))
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	await t.physics_frames(3)
	t.ok(mirror.get_node("Light").direction.is_equal_approx(Vector2.LEFT), "initial angle applied")
	t.near(mirror.get_node("Sprite").rotation, PI, 0.0001, "the mirror is drawn facing its beam")
	t.eq(shadow_world.shadow_polygons().size(), 0, "the lit mirror faces away from the bar")
	for i in 4:
		mirror.take_hit(1, 0.0)
	await t.physics_frames(3)
	t.eq(shadow_world.shadow_polygons().size(), 1, "turned half a circle, it throws the bar's shadow")
	t.near(mirror.get_node("Sprite").rotation, 2.0 * PI, 0.0001, "and is drawn turned with it")
	room.queue_free()


func _lever(room: Room, at: Vector2) -> Lever:
	var lever: Lever = _prop(room, "res://scenes/props/lever.tscn", at)
	lever.target = ^"../Lamp"
	return lever


func test_lever_sends_a_lamp_at_rest_away_from_the_end_it_is_at() -> void:
	var room := _room()
	var lamp: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(110, 20))
	lamp.name = "Lamp"
	lamp.start = Vector2(10, 20)
	lamp.end = Vector2(110, 20)
	var lever := _lever(room, Vector2(200, 20))
	await t.physics_frames(1)
	lever.interacted.emit(null)
	await t.physics_frames(30)
	t.ok(lamp.position.x < 110.0, "parked at the end, the first pull sends it back")
	var depth: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(60, 60))
	depth.name = "DepthLamp"
	depth.depth_rail = true
	depth.z = depth.z_max
	var depth_lever: Lever = _prop(room, "res://scenes/props/lever.tscn", Vector2(260, 20))
	depth_lever.target = ^"../DepthLamp"
	await t.physics_frames(1)
	depth_lever.interacted.emit(null)
	await t.physics_frames(30)
	t.ok(depth.z < depth.z_max, "a depth lamp at its far end comes closer")
	room.queue_free()


func test_two_levers_on_one_lamp_share_its_direction() -> void:
	var room := _room()
	var lamp: RailLamp = _prop(room, "res://scenes/props/rail_lamp.tscn", Vector2(10, 20))
	lamp.name = "Lamp"
	lamp.start = Vector2(10, 20)
	lamp.end = Vector2(110, 20)
	var near := _lever(room, Vector2(150, 20))
	var far := _lever(room, Vector2(250, 20))
	await t.physics_frames(1)
	near.interacted.emit(null)
	await t.physics_frames(10)
	t.eq(far.get_node("Sprite").frame, Lever.FRAME_ON, "the other lever shows the lamp moving out")
	var out_at := lamp.position.x
	far.interacted.emit(null)
	await t.physics_frames(10)
	t.ok(lamp.position.x < out_at, "the other lever's first pull turns it back")
	t.eq(near.get_node("Sprite").frame, Lever.FRAME_OFF, "and both levers show it")
	room.queue_free()


func test_two_shutters_on_one_lamp_stay_in_sync() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 40))
	lamp.name = "Lamp"
	var near: Shutter = _prop(room, "res://scenes/props/shutter.tscn", Vector2(50, 100))
	var far: Shutter = _prop(room, "res://scenes/props/shutter.tscn", Vector2(200, 100))
	near.target = ^"../Lamp"
	far.target = ^"../Lamp"
	await t.physics_frames(1)
	near.interacted.emit(null)
	t.eq(far.get_node("Sprite").frame, Shutter.FRAME_CLOSED, "the other shutter shows the lamp closed")
	far.interacted.emit(null)
	t.eq(near.get_node("Sprite").frame, Shutter.FRAME_OPEN, "and open again")
	room.queue_free()


func test_narrow_cone_projects_a_wide_caster_across_its_axis() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(60, 100))
	lamp.cone_half_angle = 0.1
	var caster := ShadowCaster.new()
	caster.position = Vector2(110, 100)
	caster.z = 1.0
	caster.polygon = PackedVector2Array([Vector2(-2, -40), Vector2(2, -40), Vector2(2, 40), Vector2(-2, 40)])
	room.add_child(caster)
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 1, "the beam crosses the bar though no corner is inside it")
	lamp.radius = 40.0
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 0, "a bar beyond the beam's reach casts nothing")
	room.queue_free()


func test_cone_light_is_drawn_as_a_beam_along_its_direction() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 100))
	lamp.cone_half_angle = 0.4
	lamp.direction = Vector2.DOWN
	var glow: PointLight2D = lamp.get_node("Light")
	t.near(glow.rotation, PI / 2.0, 0.0001, "the beam points down")
	var image := glow.texture.get_image()
	var center := image.get_width() / 2
	t.ok(image.get_pixel(center + 20, center).a > 0.5, "lit along the axis")
	t.near(image.get_pixel(center - 20, center).a, 0.0, 0.001, "dark behind the lamp")
	t.near(image.get_pixel(center + 20, center + 20).a, 0.0, 0.001, "dark outside the cone")
	room.queue_free()


func test_cone_light_draws_its_beam_where_it_points() -> void:
	var room := _room()
	var lamp := _lamp(room, Vector2(100, 100))
	lamp.radius = 80.0
	lamp.cone_half_angle = 0.4
	lamp.direction = Vector2.DOWN
	var beam := lamp.beam_polygon()
	t.ok(beam.size() > 3, "a cone light has a beam to draw")
	var within := true
	for point in beam.slice(1):
		within = within and absf(point.angle_to(Vector2.DOWN)) <= 0.4001 and point.length() <= 80.001
	t.ok(within, "every point of it lies inside the cone, down to the radius")
	lamp.enabled = false
	t.eq(lamp.beam_polygon().size(), 0, "a dark lamp draws no beam")
	t.eq(_lamp(room, Vector2(50, 50)).beam_polygon().size(), 0, "a round light draws no beam")
	room.queue_free()
