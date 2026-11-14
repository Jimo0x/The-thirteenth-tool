class_name SpriteSheet
extends RefCounted
## Slices a sheet with one animation per row (layout documented in assets/sprites/README.md).


## `anims` is [[name: StringName, count: int, fps: float, loop: bool], ...] in row order.
static func build(texture: Texture2D, frame: Vector2i, anims: Array) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in anims.size():
		var anim: StringName = anims[row][0]
		var count: int = anims[row][1]
		if (row + 1) * frame.y > texture.get_height() or count * frame.x > texture.get_width():
			push_error("Sprite sheet %s is too small for '%s' (row %d, %d frames of %s). Regenerate it with tools/art/generate.py or fix the animation table." % [texture.resource_path, anim, row, count, frame])
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, anims[row][2])
		frames.set_animation_loop(anim, anims[row][3])
		for column in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2(column * frame.x, row * frame.y), frame)
			frames.add_frame(anim, atlas)
	return frames
