extends RefCounted
## The Livre and what it shows: skills, techniques, the harpoon's grab, the knockout blow.

var t


func _world() -> Array:
	var world := Node2D.new()
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(2000, 20)
	floor_body.add_child(shape)
	floor_body.position = Vector2(0, 50)
	world.add_child(floor_body)
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(0, 24)
	world.add_child(player)
	player.arsenal.give_weapon(&"short_sword")  # in hand B, as found in the moat
	t.root.add_child(world)
	return [world, player]


func _hound(world: Node, x: float) -> Hound:
	var hound: Hound = load("res://scenes/enemies/hound.tscn").instantiate()
	hound.position = Vector2(x, 32)
	world.add_child(hound)
	return hound


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await t.physics_frames(2)
	Input.action_release(action)


## Book input is read in _process: hold across rendered frames.
func _tap_frames(action: StringName) -> void:
	Input.action_press(action)
	await t.process_frame
	await t.process_frame
	Input.action_release(action)
	await t.process_frame


func test_skills_need_cire_and_the_skill_above() -> void:
	var arsenal := Arsenal.new()
	t.ok(not arsenal.learn(&"vitalite"), "no Cire, no skill")
	arsenal.cire = 3
	t.ok(not arsenal.learn(&"gorgee"), "a skill needs the one above it")
	t.ok(arsenal.learn(&"vitalite") and arsenal.learn(&"gorgee"), "with Cire, down the branch")
	t.eq(arsenal.cire, 1, "each skill costs its Cire")
	var again := Arsenal.new()
	again.load_dict(arsenal.to_dict())
	t.eq(again.skills.size(), 2, "skills are saved")


func test_vitality_raises_max_health() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(2)
	player.arsenal.cire = 1
	player.arsenal.learn(&"vitalite")
	t.eq(player.health.max_hp, Player.BASE_MAX_HP + 15, "Vitalité adds 15 hp")
	made[0].queue_free()


func test_pickups_are_taken_once() -> void:
	var arsenal := Arsenal.new()
	t.ok(arsenal.collect("cire:ville_03:4:5"), "a drop of Cire is taken")
	t.ok(not arsenal.collect("cire:ville_03:4:5"), "but only once")
	t.eq(arsenal.cire, 1, "and counts one")
	arsenal.collect("tourbillon:ville_03:9:9")
	t.eq(arsenal.technique, &"tourbillon", "a scroll teaches its technique, held ready if none was")


func test_a_technique_spends_fervour_and_hits() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 30.0)
	await t.physics_frames(4)
	player.arsenal.learn_technique(&"glas")
	await _tap(&"technique")
	t.eq(hound.health.hp, hound.max_hp, "without Ferveur nothing happens")
	player.fervour = Techniques.FERVOUR_MAX
	await _tap(&"technique")
	await t.physics_frames(20)
	t.ok(hound.health.hp < hound.max_hp, "the Glas wave hits")
	t.ok(absf(player.fervour - (Techniques.FERVOUR_MAX - Techniques.COST)) < 1.0, "it costs a third of the Ferveur")
	made[0].queue_free()


func test_landing_blows_fills_fervour_and_the_bestiary() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 20.0)
	await t.physics_frames(2)
	hound.stagger(5.0)
	await _tap(&"attack")
	await t.physics_frames(10)
	t.ok(player.fervour > 0.0, "a blow fills the Ferveur")
	t.ok(&"hound" in player.arsenal.seen, "the hound enters the Bestiaire")
	made[0].queue_free()


func test_the_harpoon_grabs_then_throws() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 80.0)
	await t.physics_frames(2)
	hound.stagger(5.0)
	await _tap(&"harpoon")
	await t.physics_frames(16)
	var moves := player.harpoon
	t.ok(moves.holding(), "the harpoon catches the hound")
	t.ok(absf(hound.global_position.x - player.global_position.x) < 40.0, "and hauls it in front of Ysolde")
	var before := hound.health.hp
	await _tap(&"harpoon")
	await t.physics_frames(2)
	t.ok(not moves.holding(), "thrown again, it flings it")
	t.ok(hound.health.hp < before, "the throw hurts")
	t.ok(hound.velocity.y < 0.0, "and sends it flying")
	made[0].queue_free()


func test_the_axe_chop_breaks_guard() -> void:
	var made := _world()
	var player: Player = made[1]
	player.arsenal.give_weapon(&"axe")
	player.arsenal.equip(&"axe", 0)
	var hound := _hound(made[0], 20.0)
	hound.max_hp = 999
	await t.physics_frames(2)
	hound.health.hp = 999
	for i in 2:
		hound.global_position.x = player.global_position.x + 20.0
		hound.stagger(0.2)  # held still for the blow; the chop must stun far longer
		await _tap(&"attack")
		await t.physics_frames(int(AxeMoves.SWINGS[AxeMoves.COMBO[i]].time * 60.0) - 2)
	t.ok(hound._stun_left > 0.8, "the overhead chop leaves it reeling")
	t.ok(hound.health.hp < 999, "and the axe bites")
	made[0].queue_free()


func test_the_book_pauses_equips_and_learns() -> void:
	var made := _world()
	var player: Player = made[1]
	var book := Book.new()
	made[0].add_child(book)
	player.arsenal.give_weapon(&"bow")
	player.arsenal.cire = 1
	player.arsenal.give_gigan(&"corde_longue")
	await t.process_frame
	await _tap_frames(&"book")
	t.ok(book.is_open() and t.paused, "the book opens and pauses")
	book.cursor = Weapons.ALL.keys().find(&"bow")
	await _tap_frames(&"attack")
	t.eq(player.arsenal.slots[1], &"bow", "attack puts the weapon in hand B")
	await _tap_frames(&"page_next")
	t.eq(book.chapter, Book.GIGANS, "the next page is the Gigans")
	await _tap_frames(&"jump")
	t.ok(player.arsenal.wears(&"corde_longue"), "jump wears the Gigan under the cursor")
	await _tap_frames(&"move_right")
	await _tap_frames(&"jump")
	t.eq(player.arsenal.gigans_worn.size(), 1, "an unfound Gigan cannot be worn")
	await _tap_frames(&"page_next")
	t.eq(book.chapter, Book.SKILLS, "then the skills")
	await _tap_frames(&"jump")
	t.ok(player.arsenal.has_skill(&"vitalite"), "confirm learns the skill")
	await _tap_frames(&"book")
	t.ok(not book.is_open() and not t.paused, "the book closes")
	t.paused = false
	made[0].queue_free()


func test_the_tip_of_the_blade_hits_harder() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 36.0)
	await t.physics_frames(2)
	var before := hound.health.hp
	var hits: Array[Node] = []
	player.hit_box(Vector2(36, 30), Vector2(22, -4), 10, {}, hits, Color.WHITE)
	t.eq(before - hound.health.hp, 14, "a foe at the tip takes 40 % more")
	made[0].queue_free()


func test_a_guard_break_throws_the_foe_into_the_wall() -> void:
	var made := _world()
	var hound := _hound(made[0], 60.0)
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(20, 200)
	wall.add_child(shape)
	wall.position = Vector2(130, 0)
	made[0].add_child(wall)
	await t.physics_frames(2)
	var before := hound.health.hp
	Combat.strike(hound, 5, 0.0, {guard_break = true})
	await t.physics_frames(30)
	t.eq(before - hound.health.hp, 5 + Enemy.WALL_DAMAGE, "the wall hurts as much as the blow")
	made[0].queue_free()


func test_a_stunned_redite_can_be_delivered() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 20.0)
	var mercy := [false]
	hound.died.connect(func(by_mercy: bool) -> void: mercy[0] = by_mercy)
	await t.physics_frames(2)
	t.ok(not hound.can_be_delivered(), "standing, it fights")
	hound.stagger(2.0)
	t.ok(hound.can_be_delivered(), "stunned, it can be laid to rest")
	Input.action_press(&"move_up")
	await t.physics_frames(2)
	Input.action_release(&"move_up")
	t.ok(mercy[0], "Up delivers it, by mercy")
	t.eq(made[0].find_children("*", "SoulAscent", false, false).size(), 1, "its soul climbs to the light")
	player.arsenal.felure = 20
	player.arsenal.deliver()
	t.eq(player.arsenal.felure, 20 - Arsenal.FELURE_MERCY, "and the Fêlure closes a little")
	made[0].queue_free()


func test_the_felure_strengthens_blows_and_weakens_the_gourd() -> void:
	var arsenal := Arsenal.new()
	var plain := arsenal.damage_multiplier(&"sword", 1.0)
	arsenal.felure = Arsenal.FELURE_MAX
	t.near(arsenal.damage_multiplier(&"sword", 1.0), plain * (1.0 + Arsenal.FELURE_POWER), 0.001, "full, it hits 40 % harder")
	arsenal.mark(500)
	t.eq(arsenal.felure, Arsenal.FELURE_MAX, "never past full")


func test_townsfolk_speak_to_the_ysolde_in_front_of_them() -> void:
	var arsenal := Arsenal.new()
	var folk := Townsfolk.new()
	folk.who = &"corentin"
	t.root.add_child(folk)
	t.eq(folk.say(arsenal), Quests.ALL[&"registre"].ask, "he first asks his favour")
	var first := folk.say(arsenal)
	t.ok("Délivrés : 0" in first, "then keeps the register")
	var box := t.root.get_tree().get_first_node_in_group(&"speech_box") as SpeechBox
	t.ok(box != null and box.speaker.begins_with("Corentin") and box.text == first, "in the speech box, under his name")
	arsenal.felure = Arsenal.FELURE_MAX
	t.ok(folk.say(arsenal) in Townsfolk.PEOPLE[&"corentin"].lines[2].map(func(line: String) -> String: return line % 0 if "%d" in line else line), "a full Fêlure frightens him")
	arsenal.felure = 0
	arsenal.delivered = Townsfolk.TRUST
	t.eq(folk.say(arsenal), Townsfolk.PEOPLE[&"corentin"].confide % Townsfolk.TRUST, "earned, the confidence comes")
	t.ok(folk.say(arsenal) != Townsfolk.PEOPLE[&"corentin"].confide % Townsfolk.TRUST, "only once")
	folk.queue_free()
	box.queue_free()


func test_a_souvenir_is_remembered_once_and_can_be_read_again() -> void:
	var arsenal := Arsenal.new()
	var souvenir := Souvenir.new()
	souvenir.id = "souvenir:marais_02"
	souvenir.text = Souvenir.TEXTS[&"marais_02"]
	t.root.add_child(souvenir)
	souvenir.remember(arsenal)
	souvenir.remember(arsenal)
	t.eq(arsenal.found.count("souvenir:marais_02"), 1, "kept once in the save")
	var box := t.root.get_tree().get_first_node_in_group(&"speech_box") as SpeechBox
	t.ok(box != null and box.is_showing() and box.text == Souvenir.TEXTS[&"marais_02"], "read in the speech box")
	souvenir.queue_free()
	box.queue_free()


func test_every_souvenir_has_a_title_and_lies_in_its_room() -> void:
	t.eq(Souvenir.TITLES.keys().filter(func(room: StringName) -> bool: return not Souvenir.TEXTS.has(room)), [], "a text for every title")
	t.eq(Souvenir.TEXTS.keys().filter(func(room: StringName) -> bool: return not Souvenir.TITLES.has(room)), [], "a title for every text")
	for room: StringName in Souvenir.TITLES:
		var path := "res://scenes/rooms/%s.tscn" % room
		if not ResourceLoader.exists(path):
			path = "res://scenes/interiors/%s.tscn" % room
		var scene: Room = load(path).instantiate()
		t.ok(RoomLayout.parse(scene.layout).entities.any(func(entity: Array) -> bool: return entity[0] == "e"), "%s holds its Souvenir" % room)
		scene.free()


func test_the_book_opens_its_chapters_as_they_are_needed() -> void:
	var arsenal := Arsenal.new()
	t.eq(Book.chapters(arsenal), [Book.ARSENAL, Book.MEMORY, Book.MAP] as Array[int], "a new night: weapons, memory, map")
	arsenal.gigans_owned.append(Gigans.ALL.keys()[0])
	arsenal.cire = 1
	t.ok(Book.GIGANS in Book.chapters(arsenal) and Book.SKILLS in Book.chapters(arsenal), "a Gigan and some Cire open their pages")
	t.ok("Gigans" in Book.unread(arsenal), "a new page is marked unread")
	arsenal.found.append("chapter:Gigans")
	t.ok("Gigans" not in Book.unread(arsenal), "read once, the seal goes")


func test_the_memory_page_says_what_comes_next() -> void:
	var arsenal := Arsenal.new()
	t.ok(Book.objective(arsenal).contains(BossRemains.PARTS[&"cocher"].where), "first, the Cocher in the marsh")
	arsenal.found.append_array([Arsenal.ABILITY_LIGHT, Arsenal.ABILITY_ELAN])
	t.ok(Book.objective(arsenal).contains(BossRemains.PARTS[&"nightmare"].boss), "then the next guardian not yet beaten")
	for id: StringName in BossRemains.PARTS:
		arsenal.found.append(BossRemains.PARTS[id].ability)
	t.ok(Book.objective(arsenal).contains("Beffroi est ouvert"), "all down, the belfry")
	arsenal.found.append("ending:dawn")
	t.ok(Book.objective(arsenal).contains("Autre Rive"), "after an ending, the far shore")


func test_the_rose_forks_and_its_capstone_needs_either_side() -> void:
	var arsenal := Arsenal.new()
	arsenal.cire = 20
	for id in [&"tranchant", &"enchainement", &"main_lourde"]:
		t.ok(arsenal.learn(id), "%s along the Lame petal" % id)
	t.ok(arsenal.can_learn(&"pointe"), "the other side of the fork stays open")
	t.ok(arsenal.learn(&"bourreau"), "one side of the fork opens the capstone")
	var fresh := Arsenal.new()
	fresh.cire = 20
	t.ok(not fresh.can_learn(&"bourreau"), "the capstone waits on the fork")
	t.eq(Skills.ALL.size(), 30, "six petals of five")
	for branch in Skills.BRANCHES.size():
		t.eq(Skills.in_branch(branch).size(), 5, "%s has five skills" % Skills.BRANCHES[branch].name)


func test_a_save_from_before_the_rim_was_taken_out_gets_its_cire_back() -> void:
	var arsenal := Arsenal.new()
	arsenal.load_dict({skills = [&"tranchant", &"lame_sainte"], cire = 2})
	t.eq(arsenal.skills, [&"tranchant"] as Array[StringName], "the retired skill is dropped")
	t.eq(arsenal.cire, 2 + Arsenal.RETIRED_SKILL_COST, "and its Cire refunded")


func test_delivering_gives_cire() -> void:
	var arsenal := Arsenal.new()
	arsenal.deliver()
	t.eq(arsenal.cire, 1, "a delivered Redite leaves its wax")
	arsenal.cire = 2
	arsenal.learn(&"cantique")
	arsenal.learn(&"main_tendue")
	arsenal.cire = 2
	arsenal.learn(&"absolution")
	arsenal.felure = 30
	arsenal.deliver()
	t.eq(arsenal.felure, 30 - 2 * Arsenal.FELURE_MERCY, "Absolution closes the Fêlure twice as much")


func test_body_skills_change_ysolde() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(2)
	player.arsenal.collect(Arsenal.ABILITY_WINGS)
	player.arsenal.collect(Arsenal.ABILITY_ELAN)
	player.arsenal.skills.assign([&"pas_leger", &"roulade_vive", &"envol", &"elan", &"peau_bronze", &"gourde_large"])
	player.arsenal.changed.emit()
	t.eq(player.motor.max_air_jumps, 2, "Second envol: one more jump in the air")
	t.eq(player.motor.air_dashes, 2, "Élan du vent: two dashes in the air")
	t.eq(player.arsenal.flask_capacity(), Arsenal.FLASK_BASE + 1, "Gourde de pèlerin: one more sip")
	var before := player.health.hp
	player.hurt(20, player.global_position.x - 10.0)
	t.eq(before - player.health.hp, 17, "Peau de bronze takes 15 % off a blow")
	made[0].queue_free()


func test_dernier_souffle_saves_her_once() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(2)
	player.arsenal.skills.assign([&"sursaut"])
	player.hurt(10000, player.global_position.x - 10.0)
	t.eq(player.health.hp, 1, "a lethal blow leaves her at 1")
	player.health.tick(Tuning.COMBAT.hurtIFrames)
	player.hurt(10000, player.global_position.x - 10.0)
	t.ok(player.is_dead(), "but only once between two Cierges")
	made[0].queue_free()


func test_left_at_bay_a_redite_falls_by_itself() -> void:
	var made := _world()
	var hound := _hound(made[0], 120.0)
	var mercy := [true]
	hound.died.connect(func(by_mercy: bool) -> void: mercy[0] = by_mercy)
	await t.physics_frames(2)
	hound.take_hit(100000, 0.0)
	t.ok(hound.at_bay(), "struck down, it waits for her choice")
	await t.physics_frames(int(Enemy.AT_BAY * 60.0) + 4)
	t.ok(not mercy[0], "unchosen, it falls as if cut down")
	made[0].queue_free()
