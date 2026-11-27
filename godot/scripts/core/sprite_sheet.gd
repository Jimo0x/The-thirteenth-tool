class_name SpriteSheet
extends RefCounted
## Builds SpriteFrames from strips: one texture per animation, frames side by side.
##
## Every frame is placed on a common CANVAS so that the anchor point of the character sits at
## ANCHOR, whatever the strip's frame size. The sprite then only needs `offset = -ANCHOR`.
## - `align = &"feet"`: the strip draws the feet on its bottom row, horizontally centred.
## - `align = &"center"`: the strip moves the character inside its frames (jumps, flips);
##   each frame's visible content is centred on the body, `body_height` above the feet, but never
##   reaches below the feet.
## - `body_x`: the body sits this far right of that centre in the strip (a cape trailing behind);
##   the frames shift left by as much so the body stands over the anchor.

## Wide and tall enough for the largest frame (the Cocher's breath, 240×192 with its body offset).
const CANVAS := Vector2i(320, 224)
const ANCHOR := Vector2i(160, 208)


## `anims`: [{name, texture, count, fps, loop, first = 0, take = count, align = &"feet", body_x = 0}, ...]
static func build(anims: Array, body_height: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: Dictionary in anims:
		var texture: Texture2D = anim.texture
		var count: int = anim.count
		if texture.get_width() % count != 0:
			push_error("Strip %s is %d px wide, not a multiple of %d frames for '%s'. Fix the count in the animation table." % [texture.resource_path, texture.get_width(), count, anim.name])
			continue
		var frame_size := Vector2i(texture.get_width() / count, texture.get_height())
		var image := texture.get_image()
		frames.add_animation(anim.name)
		frames.set_animation_speed(anim.name, anim.fps)
		frames.set_animation_loop(anim.name, anim.loop)
		var first: int = anim.get("first", 0)
		for column in range(first, first + anim.get("take", count - first)):
			var cell := Rect2i(Vector2i(column * frame_size.x, 0), frame_size)
			frames.add_frame(anim.name, _placed(texture, image, cell, anim.get("align", &"feet"), body_height, anim.get("body_x", 0)))
	return frames


static func _placed(texture: Texture2D, image: Image, cell: Rect2i, align: StringName, body_height: float, body_x: float) -> AtlasTexture:
	var used := image.get_region(cell).get_used_rect()
	used.position += cell.position
	var at: Vector2
	if align == &"center":
		at = Vector2(ANCHOR) - Vector2(0, body_height / 2.0) - Vector2(used.size) / 2.0
		if body_height > 0.0:
			at.y = minf(at.y, ANCHOR.y - used.size.y)  # a tall frame grows upwards, never into the floor
	else:
		var feet := Vector2(cell.position) + Vector2(cell.size.x / 2.0, cell.size.y)
		at = Vector2(ANCHOR) + Vector2(used.position) - feet
	at.x -= body_x
	at = at.round()
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(used)
	atlas.margin = Rect2(at, Vector2(CANVAS) - Vector2(used.size))
	return atlas
