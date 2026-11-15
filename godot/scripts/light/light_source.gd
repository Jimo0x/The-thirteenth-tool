class_name LightSource
extends Node2D

signal changed

## Texture radius in pixels; PointLight2D.texture_scale maps it onto `radius`.
const TEXTURE_RADIUS := 64

@export var z := 2.0:
	set(value):
		z = value
		changed.emit()
@export var radius := 120.0:
	set(value):
		radius = value
		if _light != null:
			_light.texture_scale = radius / TEXTURE_RADIUS
		changed.emit()
@export var cone_half_angle := PI:
	set(value):
		cone_half_angle = value
		changed.emit()
@export var direction := Vector2.RIGHT:
	set(value):
		direction = value
		changed.emit()
@export var enabled := true:
	set(value):
		enabled = value
		if _light != null:
			_light.enabled = enabled
		changed.emit()

var _light: PointLight2D


func _init() -> void:
	add_to_group(&"light")


func _ready() -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = TEXTURE_RADIUS * 2
	texture.height = TEXTURE_RADIUS * 2
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_light = PointLight2D.new()
	_light.name = "Light"
	_light.texture = texture
	_light.texture_scale = radius / TEXTURE_RADIUS
	_light.enabled = enabled
	add_child(_light)
	set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		changed.emit()
