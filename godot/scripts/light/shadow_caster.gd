class_name ShadowCaster
extends Node2D

signal changed

const PROPS := preload("res://assets/sprites/props.png")
const PATTERN_SIZE := 16
const CAGE_FRAME := 7
const PILLAR_FRAME := 8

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
	var region := Rect2i(frame * PATTERN_SIZE, 0, PATTERN_SIZE, PATTERN_SIZE)
	return ImageTexture.create_from_image(PROPS.get_image().get_region(region))


func global_polygon() -> PackedVector2Array:
	return global_transform * polygon


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		changed.emit()
