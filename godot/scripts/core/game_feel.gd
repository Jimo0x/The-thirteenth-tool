extends Node
# Hit-stop and screen shake. Cameras add `shake_offset` to their own offset.

const HIT_STOP_TIME_SCALE := 0.05

var shake_offset := Vector2.ZERO
var _shake_strength := 0.0
var _shake_time := 0.0
var _shake_duration := 0.0


func hit_stop(duration := 0.06) -> void:
	Engine.time_scale = HIT_STOP_TIME_SCALE
	# Real-time timer: a scaled one would last 20x longer.
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func shake(strength: float, duration: float) -> void:
	_shake_strength = strength
	_shake_duration = duration
	_shake_time = duration


func _process(delta: float) -> void:
	if _shake_time <= 0.0:
		shake_offset = Vector2.ZERO
		return
	_shake_time -= delta
	var falloff := _shake_time / _shake_duration
	shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).round() * _shake_strength * falloff
