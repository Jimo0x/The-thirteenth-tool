class_name Health
extends RefCounted

var max_hp: int = Tuning.COMBAT.playerMaxHp
var hp: int = max_hp
var iframes := 0.0


## Returns false when the hit is ignored (invulnerable or already dead).
func damage(amount: int) -> bool:
	if iframes > 0.0 or is_dead():
		return false
	hp = maxi(0, hp - amount)
	iframes = Tuning.COMBAT.hurtIFrames
	return true


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)


func tick(dt: float) -> void:
	iframes = maxf(0.0, iframes - dt)


func is_dead() -> bool:
	return hp <= 0
