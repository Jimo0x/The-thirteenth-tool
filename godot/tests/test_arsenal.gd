extends RefCounted

var t


func test_starts_with_the_sword_alone_and_swaps_once_armed() -> void:
	var arsenal := Arsenal.new()
	t.eq(arsenal.weapon(), &"sword", "the sword is drawn")
	arsenal.swap()
	t.eq(arsenal.weapon(), &"sword", "with an empty hand, swap does nothing")
	arsenal.give_weapon(&"short_sword")
	t.eq(arsenal.slots[1], &"short_sword", "a new weapon fills the empty hand")
	arsenal.swap()
	t.eq(arsenal.weapon(), &"short_sword", "swap draws it")


func test_weapons_unlock_with_ysolde_s_level() -> void:
	var arsenal := Arsenal.new()
	t.ok(arsenal.unlocked(&"short_sword") and not arsenal.unlocked(&"bow"), "at level 1 only the short sword is free")
	arsenal.rank = 3
	t.ok(arsenal.unlocked(&"bow") and arsenal.unlocked(&"axe"), "two bosses down, the bow and the axe too")


func test_an_old_save_with_an_empty_hand_loads() -> void:
	var arsenal := Arsenal.new()
	arsenal.load_dict({levels = {&"sword": 1, &"bow": 2}, slots = [&"sword", &"gauntlets"]})
	t.eq(arsenal.slots, [&"sword", &"bow"] as Array[StringName], "an unknown weapon makes way for an owned one")


func test_equip_trades_places_and_refuses_unowned() -> void:
	var arsenal := Arsenal.new()
	t.expect_error("equip a weapon not owned")
	t.ok(not arsenal.equip(&"bow", 0), "the bow is not owned yet")
	arsenal.give_weapon(&"bow")
	t.ok(arsenal.equip(&"bow", 1), "owned, it goes in hand")
	t.eq(arsenal.slots, [&"sword", &"bow"] as Array[StringName], "in the empty hand")
	arsenal.equip(&"bow", 0)
	t.eq(arsenal.slots, [&"bow", &"sword"] as Array[StringName], "the same weapon in the other slot trades places")


func test_upgrade_spends_bronze_up_to_level_five() -> void:
	var arsenal := Arsenal.new()
	t.ok(not arsenal.upgrade(&"sword"), "too poor")
	arsenal.bronze = 10000
	for i in 4:
		t.ok(arsenal.upgrade(&"sword"), "level %d" % (i + 2))
	t.eq(arsenal.level(&"sword"), Weapons.MAX_LEVEL, "maxed")
	t.eq(arsenal.bronze, 10000 - 60 - 140 - 260 - 420, "each level cost its price")
	t.ok(not arsenal.upgrade(&"sword"), "no sixth level")
	t.ok(Weapons.has_tech(&"sword", 5, &"toll_wave"), "level five rings the bell")
	t.ok(not Weapons.has_tech(&"sword", 4, &"toll_wave"), "level four does not")


func test_gigans_fit_the_notches() -> void:
	var arsenal := Arsenal.new()
	for id in [&"corde_longue", &"empenne", &"riposte"]:
		arsenal.give_gigan(id)
	t.ok(arsenal.toggle_gigan(&"corde_longue"), "1 notch")
	t.ok(arsenal.toggle_gigan(&"empenne"), "3 notches")
	t.ok(not arsenal.toggle_gigan(&"riposte"), "a fourth notch does not exist")
	t.ok(arsenal.toggle_gigan(&"empenne"), "taken off")
	t.ok(arsenal.toggle_gigan(&"riposte"), "then it fits")
	t.near(arsenal.damage_multiplier(&"sword", 1.0), 1.0, 0.001, "no Gigan is a plain damage bonus (that is the rose's)")


func test_landed_blows_fill_the_gourd_back_up() -> void:
	var arsenal := Arsenal.new()
	arsenal.flask_sips = 0
	for i in Arsenal.FLASK_HITS - 1:
		arsenal.fill_flask()
	t.eq(arsenal.flask_sips, 0, "not yet a sip")
	arsenal.fill_flask()
	t.eq(arsenal.flask_sips, 1, "enough blows make a sip")
	arsenal.refill_flask()
	arsenal.fill_flask()
	t.eq(arsenal.flask_sips, arsenal.flask_capacity(), "a full gourd stays full")


func test_gigans_come_in_order_and_felled_foes_add_notches() -> void:
	var arsenal := Arsenal.new()
	var first: StringName = Gigans.ALL.keys()[0]
	t.eq(arsenal.give_next_gigan(), first, "the first Gigan first")
	t.eq(arsenal.give_next_gigan(), Gigans.ALL.keys()[1], "then the next")
	var notches := arsenal.notches
	var said := arsenal.reward_gigan()
	t.eq(arsenal.notches, notches + 1, "a felled boss gives a notch")
	t.ok(Gigans.ALL[Gigans.ALL.keys()[2]].name in said, "and the next Gigan, by name")
	t.eq(arsenal.reward_gigan(false), Gigans.ALL[Gigans.ALL.keys()[3]].name, "a champion, only the Gigan")
	t.eq(arsenal.notches, notches + 1, "and no notch")
	for id: StringName in Gigans.ALL:
		arsenal.give_gigan(id)
	t.eq(arsenal.give_next_gigan(), &"", "none left once all are owned")
	t.eq(Gigans.ALL.size(), 12, "twelve Gigans, each changing a rule")


func test_gigan_short_names_drop_the_article() -> void:
	t.eq(Gigans.short(&"corde_longue"), "Corde longue", "de la")
	t.eq(Gigans.short(&"aube_pale"), "Aube pâle", "de l'")
	t.eq(Gigans.short(&"sang_bronze"), "Sang de bronze", "du")
