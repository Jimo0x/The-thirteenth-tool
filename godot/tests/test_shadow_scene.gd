extends RefCounted

var t


func _player_rect(player: Player) -> Rect2:
	return Rect2(player.global_position - Player.BODY_SIZE / 2.0, Player.BODY_SIZE)


## A lamp above a bar at z 1 whose shadow is the bar doubled away from the lamp.
func _room(rows: Array, lamp_position: Vector2, bar_position: Vector2, bar_half_size: Vector2) -> Room:
	var room := Room.new()
	room.room_id = &"test_shadow_scene"
	room.layout = "\n".join(rows)
	var light := LightSource.new()
	light.name = "Lamp"
	light.position = lamp_position
	room.add_child(light)
	var caster := ShadowCaster.new()
	caster.name = "Bar"
	caster.position = bar_position
	caster.z = 1.0
	var h := bar_half_size
	caster.polygon = PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	room.add_child(caster)
	var shadow_world := ShadowWorld.new()
	shadow_world.name = "ShadowWorld"
	room.add_child(shadow_world)
	t.root.add_child(room)
	return room


## Gap in the floor at x 64..128; the bar's shadow spans x 72..120, y 116..124.
func _gap_room() -> Room:
	var open_row := "............"
	var rows := [open_row, open_row, open_row, open_row, open_row, open_row, open_row, open_row, "####....####", "####....####"]
	return _room(rows, Vector2(96, 40), Vector2(96, 80), Vector2(12, 2))


func _add_player(room: Room, at: Vector2) -> Player:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = at
	room.add_child(player)
	return player


func _overlaps_active_shadow(room: Room, player: Player) -> bool:
	for collision: CollisionPolygon2D in room.get_node("ShadowWorld/Body").get_children():
		if not collision.disabled and OverlapResolver.overlaps(_player_rect(player), collision.global_transform * collision.polygon):
			return true
	return false


func test_player_falls_when_light_turns_off() -> void:
	var room := _gap_room()
	var player := _add_player(room, Vector2(96, 100))
	await t.physics_frames(30)
	var standing := player.position
	room.get_node("Lamp").enabled = false
	await t.physics_frames(30)
	t.ok(player.position.y > standing.y, "player falls through the gap (y %s -> %s)" % [standing.y, player.position.y])
	t.near(player.position.x, standing.x, 1.0, "no sideways shove")
	room.queue_free()


func test_player_never_inside_shadow_after_growth() -> void:
	var room := _gap_room()
	var player := _add_player(room, Vector2(96, 100))
	await t.physics_frames(30)
	var lamp: LightSource = room.get_node("Lamp")
	var inside_frames := 0
	for i in 60:
		lamp.position.y += 0.5  # the shadow top rises 0.5 px per frame into the player's feet
		await t.physics_frames(1)
		if _overlaps_active_shadow(room, player):
			inside_frames += 1
	t.eq(inside_frames, 0, "player never overlaps an active shadow")
	t.ok(player.position.y < 100.0, "player was lifted with the shadow (y %s)" % player.position.y)
	room.queue_free()


## A one-cell pocket at x 32..48, y 16..32; the bar's shadow spans x 28..52, y 12..36.
func test_boxed_in_player_disables_the_shadow_until_clear() -> void:
	var room := _room(["#####", "##.##", "#####"], Vector2(40, -40), Vector2(40, -8), Vector2(6, 6))
	var lamp: LightSource = room.get_node("Lamp")
	lamp.enabled = false
	var player := _add_player(room, Vector2(40, 24))
	await t.physics_frames(10)
	t.expect_error("warning: player trapped by Bar in test_shadow_scene")
	lamp.enabled = true
	await t.physics_frames(2)
	var shadows := room.get_node("ShadowWorld/Body").get_children()
	t.eq(shadows.size(), 1, "the bar casts a shadow over the pocket")
	t.ok(shadows[0].disabled, "escape hatch: the trapping shadow is not solid")
	t.ok(_player_rect(player).intersects(Rect2(32, 16, 16, 16)), "player stays in the pocket, not pushed into a wall")
	lamp.position.x += 40.0  # shadow slides to x -12..12, off the player
	await t.physics_frames(2)
	t.ok(not shadows[0].disabled, "shadow is solid again once the player is clear")
	room.queue_free()
