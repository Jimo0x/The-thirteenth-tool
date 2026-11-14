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
