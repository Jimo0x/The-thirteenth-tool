class_name StolenShadow
extends RefCounted

var power: StringName
var charges: int = Tuning.STEAL.charges


static func of(stolen_power: StringName) -> StolenShadow:
	var shadow := StolenShadow.new()
	shadow.power = stolen_power
	return shadow


## False when no charge is left.
func use() -> bool:
	if charges <= 0:
		return false
	charges -= 1
	return true
