class_name ShadowCaster
extends Node2D

signal changed

const PROPS := preload("res://assets/sprites/props.png")
const PATTERN_SIZE := 16
const CAGE_FRAME := 7
const PILLAR_FRAME := 8

## One cropped pattern per sheet frame, shared by every caster.
static var _patterns := {}

@export var polygon := PackedVector2Array():
	set(value):
		polygon = value
		changed.emit()
@export var z := 0.5:
	set(value):
		z = value
		changed.emit()


func _init() -> void:
	add_to_group(&"shadow_caster")


func _ready() -> void:
	var occluder := LightOccluder2D.new()
	occluder.name = "Occluder"
	occluder.occluder = OccluderPolygon2D.new()
	occluder.occluder.polygon = polygon
	add_child(occluder)
	var sprite := Polygon2D.new()
	sprite.name = "Sprite"
	sprite.polygon = polygon
	sprite.texture = _pattern()
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(sprite)
	set_notify_transform(true)


## Upright casters look like a stone pillar, the rest like an iron cage; both tile.
func _pattern() -> ImageTexture:
	var bounds := Rect2()
	for point in polygon:
		bounds = bounds.expand(point)
	var frame := PILLAR_FRAME if bounds.size.y > bounds.size.x else CAGE_FRAME
	if not _patterns.has(frame):
		# A standalone copy, not an AtlasTexture: texture repeat ignores atlas regions and
		# would tile the whole props sheet.
		var region := Rect2i(frame * PATTERN_SIZE, 0, PATTERN_SIZE, PATTERN_SIZE)
		_patterns[frame] = ImageTexture.create_from_image(PROPS.get_image().get_region(region))
	return _patterns[frame]


func global_polygon() -> PackedVector2Array:
	return global_transform * polygon


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		changed.emit()
