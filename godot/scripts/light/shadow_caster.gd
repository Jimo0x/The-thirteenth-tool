class_name ShadowCaster
extends Node2D

signal changed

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
	sprite.color = Color(0.35, 0.33, 0.3)
	add_child(sprite)
	set_notify_transform(true)


func global_polygon() -> PackedVector2Array:
	return global_transform * polygon


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		changed.emit()
