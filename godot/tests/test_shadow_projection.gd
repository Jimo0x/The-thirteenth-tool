extends RefCounted

var t

const SQUARE := [Vector2(10, 0), Vector2(20, 0), Vector2(20, 10), Vector2(10, 10)]


func test_scale_factor_values() -> void:
	t.eq(ShadowProjection.scale_factor(2.0, 1.0), 2.0, "halfway caster doubles")
	t.eq(ShadowProjection.scale_factor(3.0, 1.0), 1.5, "farther light shrinks the shadow")
	t.eq(ShadowProjection.scale_factor(2.0, 1.9), 4.0, "capped at MAX_SCALE")
	t.eq(ShadowProjection.scale_factor(2.0, 2.0), 0.0, "caster at the light gives no shadow")
	t.eq(ShadowProjection.scale_factor(2.0, 0.0), 0.0, "caster on the screen gives no shadow")


func test_project_scales_around_light() -> void:
	var shadow := ShadowProjection.project(PackedVector2Array(SQUARE), Vector2.ZERO, 2.0, 1.0)
	t.eq(shadow, PackedVector2Array([Vector2(20, 0), Vector2(40, 0), Vector2(40, 20), Vector2(20, 20)]), "square doubled from the light")


func test_moving_light_sideways_shifts_shadow() -> void:
	var shadow := ShadowProjection.project(PackedVector2Array(SQUARE), Vector2(30, 0), 2.0, 1.0)
	t.eq(shadow[0], Vector2(-10, 0), "shadow slides away from the light")


func test_invalid_depth_gives_no_shadow() -> void:
	t.eq(ShadowProjection.project(PackedVector2Array(SQUARE), Vector2.ZERO, 2.0, 2.5), PackedVector2Array(), "caster behind the light")
	t.eq(ShadowProjection.project(PackedVector2Array(SQUARE), Vector2.ZERO, 2.0, 2.0), PackedVector2Array(), "caster at the light")


func test_shadow_body_is_on_shadow_layer_only() -> void:
	var room: Room = load("res://scenes/rooms/test_room.tscn").instantiate()
	t.root.add_child(room)
	var body: StaticBody2D = room.get_node("ShadowWorld/Body")
	t.eq(body.collision_layer, 1 << 2, "shadow layer only")
	t.eq(body.collision_mask, 0, "shadows detect nothing")
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 1, "the lamp projects the grate")
	room.queue_free()


## Gap in the floor at x 64..128; the bar's shadow spans x 72..120, y 116..124.
func _gap_room(shadow_world_offset := Vector2.ZERO) -> Room:
	var room := Room.new()
	var open_row := "............"
	room.layout = "\n".join([open_row, open_row, open_row, open_row, open_row, open_row, open_row, open_row, "####....####", "####....####"])
	var light := LightSource.new()
	light.name = "Lamp"
	light.position = Vector2(96, 40)
	room.add_child(light)
	var caster := ShadowCaster.new()
	caster.name = "Bar"
	caster.position = Vector2(96, 80)
	caster.z = 1.0
	caster.polygon = PackedVector2Array([Vector2(-12, -2), Vector2(12, -2), Vector2(12, 2), Vector2(-12, 2)])
	room.add_child(caster)
	var shadow_world := ShadowWorld.new()
	shadow_world.name = "ShadowWorld"
	shadow_world.position = shadow_world_offset
	room.add_child(shadow_world)
	t.root.add_child(room)
	return room


func test_shadow_world_projects_in_global_space() -> void:
	var room := _gap_room()
	var polygons: Array[PackedVector2Array] = room.get_node("ShadowWorld").shadow_polygons()
	t.eq(polygons.size(), 1, "one light, one caster")
	t.eq(polygons[0], PackedVector2Array([Vector2(72, 116), Vector2(120, 116), Vector2(120, 124), Vector2(72, 124)]), "bar doubled from the lamp")
	room.queue_free()


func test_moving_the_light_recomputes_next_physics_frame() -> void:
	var room := _gap_room()
	room.get_node("Lamp").position.x += 10.0
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons()[0][0], Vector2(62, 116), "shadow slid opposite to the lamp")
	room.queue_free()


func test_disabled_light_casts_no_shadow() -> void:
	var room := _gap_room()
	room.get_node("Lamp").enabled = false
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 0, "shadow gone with its light")
	room.queue_free()


func test_caster_outside_radius_casts_no_shadow() -> void:
	var room := _gap_room()
	room.get_node("Lamp").radius = 20.0
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 0, "bar is 38 px from the lamp")
	room.queue_free()


func test_caster_deeper_than_light_casts_no_shadow() -> void:
	var room := _gap_room()
	t.expect_error("warning: caster Bar is not between the screen and Lamp")
	room.get_node("Bar").z = 3.0
	await t.physics_frames(2)
	t.eq(room.get_node("ShadowWorld").shadow_polygons().size(), 0, "invalid depth projects nothing")
	room.queue_free()


const BAR_SHADOW := [Vector2(72, 116), Vector2(120, 116), Vector2(120, 124), Vector2(72, 124)]


func _shadow_count(room: Room) -> int:
	return room.get_node("ShadowWorld").shadow_polygons().size()


func _solid_shadow_at(room: Room, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = ShadowWorld.SHADOW_LAYER
	return not room.get_world_2d().direct_space_state.intersect_point(query).is_empty()


func test_offset_shadow_world_keeps_shadows_global() -> void:
	var room := _gap_room(Vector2(50, 30))
	t.eq(room.get_node("ShadowWorld").shadow_polygons(), [PackedVector2Array(BAR_SHADOW)], "same global shadow despite the offset")
	await t.physics_frames(1)
	t.ok(_solid_shadow_at(room, Vector2(96, 120)), "collision sits on the projected shadow")
	t.ok(not _solid_shadow_at(room, Vector2(146, 150)), "collision is not shifted by the offset")
	room.queue_free()


func test_freeing_a_caster_removes_its_solid_shadow() -> void:
	var room := _gap_room()
	await t.physics_frames(1)
	t.ok(_solid_shadow_at(room, Vector2(96, 120)), "shadow solid before")
	room.get_node("Bar").free()
	await t.physics_frames(2)
	t.eq(_shadow_count(room), 0, "no shadow left")
	t.ok(not _solid_shadow_at(room, Vector2(96, 120)), "no ghost collision")
	room.queue_free()


func test_light_added_at_runtime_casts_a_shadow() -> void:
	var room := _gap_room()
	room.get_node("Lamp").free()
	await t.physics_frames(1)
	t.eq(_shadow_count(room), 0, "no light, no shadow")
	var lamp := LightSource.new()
	lamp.position = Vector2(96, 40)
	room.add_child(lamp)
	await t.physics_frames(1)
	t.eq(_shadow_count(room), 1, "new lamp projects the bar")
	room.queue_free()


func test_registered_external_light_casts_until_unregistered() -> void:
	var room := _gap_room()
	room.get_node("Lamp").free()
	var lantern := LightSource.new()
	lantern.position = Vector2(96, 40)
	t.root.add_child(lantern)
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	await t.physics_frames(1)
	t.eq(_shadow_count(room), 0, "a light outside the room is ignored")
	shadow_world.register_light(lantern)
	await t.physics_frames(1)
	t.eq(shadow_world.shadow_polygons(), [PackedVector2Array(BAR_SHADOW)], "registered lantern projects the bar")
	shadow_world.unregister_light(lantern)
	await t.physics_frames(1)
	t.eq(_shadow_count(room), 0, "unregistered lantern casts nothing")
	lantern.queue_free()
	room.queue_free()


func test_collinear_caster_casts_no_shadow() -> void:
	var room := _gap_room()
	t.expect_error("warning: caster Bar polygon has no area")
	room.get_node("Bar").polygon = PackedVector2Array([Vector2(-12, 0), Vector2(0, 0), Vector2(12, 0)])
	await t.physics_frames(1)
	t.eq(_shadow_count(room), 0, "a flat polygon projects nothing")
	room.queue_free()


func test_player_stands_on_shadow_and_enemy_falls_through() -> void:
	var room := _gap_room()
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(96, 100)
	room.add_child(player)
	var enemy := CharacterBody2D.new()
	enemy.collision_layer = 1 << 3
	enemy.collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(10, 14)
	enemy.add_child(shape)
	enemy.position = Vector2(100, 100)
	room.add_child(enemy)
	for i in 60:
		enemy.velocity = Vector2(0, 300)
		enemy.move_and_slide()
		await t.physics_frames(1)
	t.ok(player.is_on_floor(), "player lands on the shadow")
	t.near(player.position.y, 116.0 - 7.0, 1.0, "player rests on top of the shadow")
	t.ok(enemy.position.y > 160.0, "enemy fell through the shadow and the gap (y %s)" % enemy.position.y)
	room.queue_free()
