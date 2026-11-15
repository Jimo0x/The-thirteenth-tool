class_name FlashRing
extends Node2D
## The stolen flash going off: a ring that grows to the flash's reach and fades.

const LIFETIME := 0.25
const COLOR := Color(0.85, 0.8, 1.0)
const WIDTH := 2.0

var radius := 0.0

var _age := 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	radius = Tuning.STEAL.flash_radius * _age / LIFETIME
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _age / LIFETIME
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(COLOR, fade), WIDTH)
