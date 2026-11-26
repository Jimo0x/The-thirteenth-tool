extends RefCounted

var t


func test_damage_then_iframes() -> void:
	var health := Health.new()
	t.ok(health.damage(1), "first hit accepted")
	t.eq(health.hp, health.max_hp - 1, "hp after first hit")
	t.ok(not health.damage(1), "second hit ignored during i-frames")
	t.eq(health.hp, health.max_hp - 1, "hp unchanged")
	health.tick(Tuning.COMBAT.hurtIFrames)
	t.ok(health.damage(1), "hit accepted after i-frames")
	t.eq(health.hp, health.max_hp - 2, "hp after third hit")


func test_heal_caps_at_max() -> void:
	var health := Health.new()
	health.damage(2)
	health.heal(10)
	t.eq(health.hp, health.max_hp, "capped at max")


func test_dead_at_zero() -> void:
	var health := Health.new()
	health.damage(health.max_hp)
	t.ok(health.is_dead(), "dead at zero")
	health.tick(Tuning.COMBAT.hurtIFrames)
	t.ok(not health.damage(1), "no damage once dead")
	t.eq(health.hp, 0, "hp stays at zero")
