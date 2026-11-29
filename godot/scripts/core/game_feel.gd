extends Node
# Hit-stop and screen shake. Cameras add `shake_offset` to their own offset.

## The test runner sets 1.0: a wall-clock slow-down would make frame-counted tests depend on
## how fast the machine runs.
var hit_stop_time_scale := 0.05

var shake_offset := Vector2.ZERO
var _shake_strength := 0.0
var _shake_time := 0.0
var _shake_duration := 0.0
var _hit_stop_end := 0


func hit_stop(duration := 0.06) -> void:
	var now := Time.get_ticks_msec()
	var running := _hit_stop_end > now
	_hit_stop_end = maxi(_hit_stop_end, now + int(duration * 1000.0))
	if running:
		return
	Engine.time_scale = hit_stop_time_scale * Settings.GAME_SPEEDS[Settings.game_speed]
	# Wall-clock end time: a scaled timer would last 20x longer.
	while Time.get_ticks_msec() < _hit_stop_end:
		await get_tree().process_frame
	Engine.time_scale = Settings.GAME_SPEEDS[Settings.game_speed]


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
