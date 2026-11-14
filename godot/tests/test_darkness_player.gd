extends RefCounted

var t


## A flat floor room with one lamp; the player stands at x 380 on the floor.
func _setup(lit: bool) -> Array:
	var game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.physics_frames(1)
	game.load_room("res://scenes/rooms/test_room.tscn", &"start")
	await t.physics_frames(1)
	var lamp: LightSource = game.room.get_node("Lamp")
	lamp.radius = 300.0
	lamp.enabled = lit
	game.player.global_position = Vector2(380, 248)
	await t.physics_frames(5)
	return [game, game.player]


func test_dark_player_heals_holding_down() -> void:
	var setup := await _setup(false)
	var player: Player = setup[1]
	player.health.hp = 3
	player.darkness.value = 5.0
	Input.action_press(&"move_down")
	await t.physics_frames(50)
	Input.action_release(&"move_down")
	t.eq(player.health.hp, 4, "one hp healed")
	t.near(player.darkness.value, 2.0 + Tuning.DARKNESS.dark_gain_per_s * 50.0 / 60.0, 0.1, "3 spent")
	setup[0].queue_free()


func test_lit_player_cannot_heal() -> void:
	var setup := await _setup(true)
	var player: Player = setup[1]
	player.health.hp = 3
	player.darkness.value = 9.0
	Input.action_press(&"move_down")
	await t.physics_frames(50)
	Input.action_release(&"move_down")
	t.eq(player.health.hp, 3, "no heal in light")
	setup[0].queue_free()


func test_releasing_down_cancels_heal() -> void:
	var setup := await _setup(false)
	var player: Player = setup[1]
	player.health.hp = 3
	player.darkness.value = 9.0
	Input.action_press(&"move_down")
	await t.physics_frames(20)
	Input.action_release(&"move_down")
	await t.physics_frames(60)
	t.eq(player.health.hp, 3, "heal needs an unbroken hold")
	setup[0].queue_free()


## Gap room as in test_shadow_scene: the bar's shadow spans x 72..120, y 116..124, and the
## player at x 73 has a clear line to the lamp, so only the shadow rule can make it dark.
func test_standing_on_a_shadow_counts_as_dark() -> void:
	var room := Room.new()
	room.room_id = &"test_darkness_player"
	var open_row := "............"
	room.layout = "\n".join([open_row, open_row, open_row, open_row, open_row, open_row, open_row, open_row, "####....####", "####....####"])
	var lamp := LightSource.new()
	lamp.position = Vector2(96, 40)
	room.add_child(lamp)
	var bar := ShadowCaster.new()
	bar.position = Vector2(96, 80)
	bar.z = 1.0
	bar.polygon = PackedVector2Array([Vector2(-12, -2), Vector2(12, -2), Vector2(12, 2), Vector2(-12, 2)])
	room.add_child(bar)
	var shadow_world := ShadowWorld.new()
	shadow_world.name = "ShadowWorld"
	room.add_child(shadow_world)
	t.root.add_child(room)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(73, 100)
	room.add_child(player)
	player.room = room
	await t.physics_frames(30)
	var open_line := LightExposure.is_lit(player.global_position, [LightExposure.from_node(lamp)] as Array[Dictionary], [bar.global_polygon()] as Array[PackedVector2Array])
	t.ok(open_line, "geometry alone says lit (y %s)" % player.position.y)
	t.ok(not player.is_lit(), "standing on the shadow is dark")
	room.queue_free()
