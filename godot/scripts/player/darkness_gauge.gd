class_name DarknessGauge
extends RefCounted

var value := 0.0

var _empty_time := 0.0


## Returns the hit points to remove this step.
func tick(dt: float, lit: bool) -> int:
	var tuning := Tuning.DARKNESS
	if not lit:
		_empty_time = 0.0
		value = minf(tuning.max, value + tuning.dark_gain_per_s * dt)
		return 0
	var drain_time: float = value / tuning.light_drain_per_s
	value = maxf(0.0, value - tuning.light_drain_per_s * dt)
	if value > 0.0:
		return 0
	_empty_time += dt - drain_time
	if _empty_time < tuning.light_damage_interval:
		return 0
	_empty_time -= tuning.light_damage_interval
	return 1


func add_hit() -> void:
	value = minf(Tuning.DARKNESS.max, value + Tuning.DARKNESS.per_hit)


func can_heal(lit: bool) -> bool:
	return not lit and value >= Tuning.DARKNESS.heal_cost


func spend_heal() -> void:
	value -= Tuning.DARKNESS.heal_cost


func reset() -> void:
	value = 0.0
	_empty_time = 0.0
