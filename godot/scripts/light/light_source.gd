class_name LightSource
extends Node2D

signal changed

## Texture radius in pixels; PointLight2D.texture_scale maps it onto `radius`.
const TEXTURE_RADIUS := 64
## A PointLight2D only shows on what it lights, and the backdrop is not lit, so a
## cone draws its beam itself or it is invisible crossing air.
const BEAM_COLOR := Color(1.0, 0.92, 0.65, 0.22)
const BEAM_SEGMENTS := 12

@export var z := 2.0:
	set(value):
		z = value
		changed.emit()
@export var radius := 120.0:
	set(value):
		radius = value
		if _light != null:
			_light.texture_scale = radius / TEXTURE_RADIUS
		queue_redraw()
		changed.emit()
@export var cone_half_angle := PI:
	set(value):
		cone_half_angle = value
		if _light != null:
			_light.texture = _texture()
		queue_redraw()
		changed.emit()
@export var direction := Vector2.RIGHT:
	set(value):
		direction = value
		if _light != null:
			_light.rotation = direction.angle()
		queue_redraw()
		changed.emit()
@export var enabled := true:
	set(value):
		enabled = value
		if _light != null:
			_light.enabled = enabled
		queue_redraw()
		changed.emit()

var _light: PointLight2D


func _init() -> void:
	add_to_group(&"light")


func _ready() -> void:
	_light = PointLight2D.new()
	_light.name = "Light"
	_light.texture = _texture()
	_light.rotation = direction.angle()
	_light.texture_scale = radius / TEXTURE_RADIUS
	_light.enabled = enabled
	add_child(_light)
	set_notify_transform(true)


## The lit sector in local coordinates, origin first; empty for a round or dark light.
func beam_polygon() -> PackedVector2Array:
	if not enabled or cone_half_angle >= PI:
		return PackedVector2Array()
	var sector := PackedVector2Array([Vector2.ZERO])
	for i in BEAM_SEGMENTS + 1:
		var angle := -cone_half_angle + 2.0 * cone_half_angle * i / BEAM_SEGMENTS
		sector.append(direction.normalized().rotated(angle) * radius)
	return sector


func _draw() -> void:
	var beam := beam_polygon()
	if not beam.is_empty():
		draw_colored_polygon(beam, BEAM_COLOR)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		changed.emit()


## A disc fading outward; a cone light keeps only the slice around +x, which the
## PointLight2D rotation then turns onto `direction`.
func _texture() -> Texture2D:
	if cone_half_angle >= PI:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var disc := GradientTexture2D.new()
		disc.gradient = gradient
		disc.width = TEXTURE_RADIUS * 2
		disc.height = TEXTURE_RADIUS * 2
		disc.fill = GradientTexture2D.FILL_RADIAL
		disc.fill_from = Vector2(0.5, 0.5)
		disc.fill_to = Vector2(1.0, 0.5)
		return disc
	var image := Image.create_empty(TEXTURE_RADIUS * 2, TEXTURE_RADIUS * 2, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var offset := (Vector2(x, y) + Vector2(0.5, 0.5)) / TEXTURE_RADIUS - Vector2.ONE
			var inside := absf(offset.angle()) <= cone_half_angle
			image.set_pixel(x, y, Color(1, 1, 1, maxf(0.0, 1.0 - offset.length()) if inside else 0.0))
	return ImageTexture.create_from_image(image)
