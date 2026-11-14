extends RefCounted

var t


func test_hit_adds_two_capped_at_nine() -> void:
	var gauge := DarknessGauge.new()
	gauge.add_hit()
	t.eq(gauge.value, 2.0, "one hit adds 2")
	for i in 10:
		gauge.add_hit()
	t.eq(gauge.value, 9.0, "capped at 9")


func test_dark_gains_slowly() -> void:
	var gauge := DarknessGauge.new()
	gauge.tick(2.0, false)
	t.near(gauge.value, 1.0, 0.001, "2 s of dark gives 1")


func test_light_drains_then_damages() -> void:
	var gauge := DarknessGauge.new()
	gauge.value = 4.0
	t.eq(gauge.tick(2.0, true), 0, "draining costs no hp")
	t.eq(gauge.value, 0.0, "gauge empty after 2 s")
	t.eq(gauge.tick(1.5, true), 1, "empty gauge costs 1 hp after 1.5 s")
	t.eq(gauge.tick(1.0, true), 0, "next hp is not due yet")


func test_cannot_heal_in_light() -> void:
	var gauge := DarknessGauge.new()
	gauge.value = 9.0
	t.ok(not gauge.can_heal(true), "no heal while lit")
	t.ok(gauge.can_heal(false), "heal in the dark")


func test_heal_costs_three() -> void:
	var gauge := DarknessGauge.new()
	gauge.value = 5.0
	gauge.spend_heal()
	t.eq(gauge.value, 2.0, "3 spent")
	t.ok(not gauge.can_heal(false), "2 is not enough")
