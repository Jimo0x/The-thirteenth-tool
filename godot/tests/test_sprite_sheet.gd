extends RefCounted

var t


func test_build_slices_player_sheet_by_rows() -> void:
	var texture: Texture2D = load("res://assets/sprites/player.png")
	var frames := SpriteSheet.build(texture, Vector2i(32, 32), [
		[&"idle", 6, 6.0, true],
		[&"run", 8, 14.0, true],
	])
	t.eq(frames.get_frame_count(&"run"), 8, "run has eight frames")
	t.ok(not frames.has_animation(&"default"), "no leftover default animation")
	t.ok(frames.get_animation_loop(&"run"), "run loops")
	t.eq(frames.get_animation_speed(&"run"), 14.0, "run speed")
	var second: AtlasTexture = frames.get_frame_texture(&"run", 1)
	t.eq(second.region, Rect2(32, 32, 32, 32), "second run frame is column 1 of row 1")


func test_player_plays_idle_at_rest() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	t.root.add_child(player)
	var sprite: AnimatedSprite2D = player.get_node("Sprite")
	t.eq(sprite.animation, &"idle", "idle at rest")
	t.eq(sprite.sprite_frames.get_frame_count(&"death"), 8, "full player sheet loaded")
	player.queue_free()
