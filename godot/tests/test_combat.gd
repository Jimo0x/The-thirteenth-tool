extends RefCounted

var t


## A long floor with its top at y = 40 and the player standing on it at x = 0.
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


## Held two physics frames: a press made between frames is only seen on the second one.
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await t.physics_frames(2)
	Input.action_release(action)


func test_the_harpoon_reaches_far_whatever_the_weapon() -> void:
	var made := _world()
	var hound := _hound(made[0], 80.0)
	await t.physics_frames(2)
	hound.stagger(5.0)
	await _tap(&"harpoon")
	await t.physics_frames(20)
	t.ok(hound.health.hp < hound.max_hp, "thrown with the sword in hand, it bites five tiles away")
	made[0].queue_free()


func test_the_harpoon_catches_a_ring_once_the_lantern_is_hers() -> void:
	var made := _world()
	var player: Player = made[1]
	var ring := GrappleRing.new()
	ring.position = Vector2(30, -40)
	made[0].add_child(ring)
	await t.physics_frames(5)
	Input.action_press(&"move_up")
	await _tap(&"harpoon")
	Input.action_release(&"move_up")
	await t.physics_frames(30)
	t.ok(player.global_position.y > 0.0, "without the lantern, the ring is dead iron")
	player.arsenal.collect(Arsenal.ABILITY_LIGHT)
	Input.action_press(&"move_up")
	await _tap(&"harpoon")
	Input.action_release(&"move_up")
	await t.physics_frames(30)
	t.ok(player.global_position.y < -20.0, "with it, the ring burns and hauls her up")
	made[0].queue_free()


func test_parry_reflects_a_fireball_and_primes_a_riposte() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(5)
	var fireball := Projectile.shoot(made[0], player.global_position + Vector2(24, 0), Vector2(-200, 0), 10, Combat.PLAYER, Color.RED, Projectile.Look.FIREBALL)
	await _tap(&"parry")
	await t.physics_frames(6)
	t.eq(player.health.hp, player.health.max_hp, "a parried blow costs nothing")
	t.ok(is_instance_valid(fireball) and fireball.velocity.x > 0.0, "the fireball flies back")
	t.eq(player.final_damage(&"sword", 10.0), 20, "the next blow is a riposte")
	t.eq(player.final_damage(&"sword", 10.0), 20, "still primed while nothing has landed")
	var target := Node.new()
	player.landed_hit(target)
	target.free()
	t.eq(player.final_damage(&"sword", 10.0), 10, "a blow that lands uses it up")
	made[0].queue_free()


func test_parry_staggers_a_hound_that_touches() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 30.0)
	await t.physics_frames(2)
	player._parry_left = 1.0
	player.hurt(10, hound.global_position.x, hound)
	t.ok(hound.is_stunned(), "the hound reels")
	t.eq(player.health.hp, player.health.max_hp, "unhurt")
	made[0].queue_free()


func test_the_blow_after_a_parry_darts_at_the_foe() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 30.0)
	await t.physics_frames(2)
	player._parry_left = 1.0
	player.hurt(10, hound.global_position.x, hound)
	await _tap(&"attack")
	t.ok(player.velocity.x * player.motor.facing > 100.0, "the riposte lunges forward")
	await t.physics_frames(30)
	await _tap(&"attack")
	t.ok(absf(player.velocity.x) < 100.0, "only the first blow after the parry lunges")
	made[0].queue_free()


func test_a_parry_does_not_turn_spikes_or_rings_aside() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(2)
	player._parry_left = 1.0
	player.hurt(20, player.global_position.x)
	t.eq(player.health.hp, player.health.max_hp - 20, "spikes bite through a parry")
	made[0].queue_free()


func test_a_blow_does_not_pass_through_a_wall() -> void:
	var made := _world()
	var player: Player = made[1]
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(4, 60)
	wall.add_child(shape)
	wall.position = Vector2(16, 10)
	made[0].add_child(wall)
	var hound := _hound(made[0], 26.0)
	await t.physics_frames(2)
	hound.stagger(5.0)
	var hits: Array[Node] = []
	t.ok(not player.hit_box(Vector2(60, 30), Vector2(20, 0), 10, {}, hits, Color.WHITE), "the blade stops at the stone")
	t.eq(hound.health.hp, hound.max_hp, "the hound behind it is untouched")
	wall.free()
	hits.clear()
	await t.physics_frames(1)
	t.ok(player.hit_box(Vector2(60, 30), Vector2(20, 0), 10, {}, hits, Color.WHITE), "with the wall gone it lands")
	made[0].queue_free()


func test_burn_and_bronze() -> void:
	var made := _world()
	var hound := _hound(made[0], 200.0)
	await t.physics_frames(2)
	hound.apply_effects({burn = true})
	await t.physics_frames(70)
	t.ok(hound.health.hp < hound.max_hp, "burning eats hp")
	hound.take_hit(1000, 0.0)
	await t.physics_frames(int(Enemy.AT_BAY_GRACE * 60.0) + 2)
	hound.take_hit(1, 0.0)
	await t.physics_frames(1)
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is BronzeCoin), "Bronze falls from it")
	made[0].queue_free()


func test_bronze_flies_to_the_player() -> void:
	var made := _world()
	var player: Player = made[1]
	BronzeCoin.scatter(made[0], Vector2(0, 0), 3)
	await t.physics_frames(120)
	t.eq(player.arsenal.bronze, 3, "picked up")
	made[0].queue_free()


func test_bow_shoots_and_the_axe_slams() -> void:
	var made := _world()
	var player: Player = made[1]
	player.arsenal.give_weapon(&"bow")
	player.arsenal.equip(&"bow", 0)
	await t.physics_frames(5)
	await _tap(&"attack")
	await t.physics_frames(2)
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is Projectile), "an arrow flies")
	player.arsenal.give_weapon(&"axe")
	player.arsenal.levels[&"axe"] = 2
	player.arsenal.equip(&"axe", 0)
	await t.physics_frames(20)
	player.launch(Vector2(0, -300))
	await t.physics_frames(4)
	Input.action_press(&"move_down")
	await _tap(&"attack")
	Input.action_release(&"move_down")
	await t.physics_frames(2)
	t.ok(player.velocity.y > 300.0, "the Hache d'armes drags her down into a slam")
	made[0].queue_free()


func test_relic_and_forge() -> void:
	var made := _world()
	var player: Player = made[1]
	var stand := Relic.new()
	stand.weapon = &"bow"
	stand.position = Vector2(4, 24)
	made[0].add_child(stand)
	var altar := Relic.new()
	altar.position = Vector2(-4, 24)
	made[0].add_child(altar)
	await t.physics_frames(2)
	t.ok(not player.arsenal.levels.has(&"bow"), "at level 1 the bow's stand is sealed")
	player.arsenal.rank = Weapons.ALL[&"bow"].unlock
	await t.physics_frames(2)
	t.ok(player.arsenal.levels.has(&"bow"), "the bow is taken")
	t.eq(player.arsenal.gigans_owned.size(), 1, "and a Gigan")
	var forge := Forge.new()
	forge.position = Vector2(0, 32)
	made[0].add_child(forge)
	player.arsenal.bronze = 100
	await t.physics_frames(2)
	await _tap(&"move_up")
	await t.physics_frames(1)
	t.eq(player.arsenal.level(&"sword"), 2, "the forge raises the drawn weapon")
	t.eq(player.arsenal.bronze, 40, "for its price")
	made[0].queue_free()


func test_beast_raises_fire_and_dies() -> void:
	var made := _world()
	var beast: HellBeast = load("res://scenes/enemies/hell_beast.tscn").instantiate()
	beast.position = Vector2(120, 16)
	made[0].add_child(beast)
	var defeated := [false]
	beast.defeated.connect(func() -> void: defeated[0] = true)
	await t.physics_frames(int((HellBeast.REST + HellBeast.BREATH_WINDUP) * 60.0) + 10)
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is Projectile), "it breathes fire")
	beast.phase = beast.phases
	beast.take_hit(10000, 0.0)
	t.ok(defeated[0], "defeated")
	made[0].queue_free()


func test_the_bailli_weighs_on_ysolde() -> void:
	var made := _world()
	var player: Player = made[1]
	var bailli: Bailli = load("res://scenes/enemies/bailli.tscn").instantiate()
	bailli.position = Vector2(160, 20)
	made[0].add_child(bailli)
	await t.physics_frames(30)
	t.ok(bailli.global_position.x < 160.0, "he walks at her, dragging his ball")
	bailli._begin(&"well", player)
	var star: BlackStar = made[0].find_children("*", "BlackStar", false, false)[0]
	var gap := absf(star.global_position.x - player.global_position.x)
	star.global_position.x = player.global_position.x + 60.0
	await t.physics_frames(int((Bailli.WELL_GROW + 0.5) * 60.0))
	t.ok(gap < 1.0 and star.global_position.x - player.global_position.x < 55.0, "a black star opens on her and drags her to it")
	star.queue_free()
	bailli.phase = 2
	bailli._begin(&"stones", player)
	await t.physics_frames(int((Bailli.STONE_WARNING + 0.1) * 60.0))
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is Projectile and node.look == Projectile.Look.STONE), "the vault drops its stones")
	await t.physics_frames(90)
	player.health.hp = player.health.max_hp
	player.global_position.x = bailli.global_position.x - Bailli.SMASH_REACH
	bailli._begin(&"swing", player)
	await t.physics_frames(int(Bailli.SWING_TIME * 60.0) + 6)
	t.ok(player.health.hp < player.health.max_hp, "the ball comes round and down on her")
	bailli.phase = bailli.phases
	bailli.take_hit(100000, 0.0)
	t.ok(not is_instance_valid(bailli) or bailli.is_queued_for_deletion() or bailli.health.hp <= 0, "and he falls")
	made[0].queue_free()


func test_the_cocher_hovers_throws_lanterns_and_swoops() -> void:
	var made := _world()
	var cocher: Cocher = load("res://scenes/enemies/cocher.tscn").instantiate()
	cocher.position = Vector2(200, -40)
	made[0].add_child(cocher)
	await t.physics_frames(int((cocher.rest_time() + 0.75) * 60.0) + 10)
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is Projectile), "his lanterns throw ghost-fire")
	t.near(cocher.position.y, -40.0, Cocher.BOB + 4.0, "he hangs in the air, no gravity")
	cocher.begin(&"swoop", made[1])
	await t.physics_frames(int(Cocher.SWOOP_WINDUP * 60.0) + 20)
	t.eq(cocher.state, &"swoop", "after rising, he swoops")
	t.ok(absf(cocher.position.x - 200.0) > 20.0, "towards her")
	made[0].queue_free()


func test_the_angel_throws_feathers_and_sweeps_a_ray_through_ysolde() -> void:
	var made := _world()
	var angel: Angel = load("res://scenes/enemies/angel.tscn").instantiate()
	angel.position = Vector2(150, -60)
	angel.random_patterns = false  # its first attack in the cycle, not a draw
	made[0].add_child(angel)
	await t.physics_frames(int((angel.rest_time() + 0.5) * 60.0) + 10)
	t.ok(made[0].get_children().any(func(node: Node) -> bool: return node is Projectile and node.look == Projectile.Look.BLADE), "a fan of feathers")
	angel.begin(&"light", made[1])
	await t.physics_frames(2)
	var beams: Array = made[0].get_children().filter(func(node: Node) -> bool: return node is LightBeam)
	t.eq(beams.size(), 1, "one ray in the first phase")
	var aim: float = (made[1].global_position - beams[0].global_position).angle()
	t.ok(angle_difference(beams[0].angle_from, aim) * angle_difference(beams[0].angle_to, aim) < 0.0, "sweeping through where she stands")
	made[0].queue_free()


func test_a_boss_kneels_then_evolves() -> void:
	var made := _world()
	var beast: HellBeast = load("res://scenes/enemies/hell_beast.tscn").instantiate()
	beast.position = Vector2(200, 16)
	made[0].add_child(beast)
	await t.physics_frames(2)
	beast.take_hit(10000, 0.0)
	t.ok(not beast.is_dead(), "a huge blow only ends the first phase")
	t.eq(beast.health.hp, beast.max_hp * 2 / 3, "with three phases, it stops at two thirds")
	t.ok(beast.kneeling(), "and it kneels")
	beast.take_hit(50, 0.0)
	t.eq(beast.health.hp, beast.max_hp * 2 / 3, "kneeling, it takes no blows")
	await t.physics_frames(int(Boss.KNEEL_TIME * 60.0) + 4)
	t.eq(beast.phase, 2, "then rises in its second form")
	t.ok(beast.base_tint != Color.WHITE, "changed")
	t.ok(beast.get_node("Sprite").scale.x > 1.0, "and bigger")
	made[0].queue_free()


## The third phases' own attacks, each of its own element: the Cocher drives his hearse across
## with the dead grasping up behind him; the Angel's Judgement draws a constellation of burning
## lines; the Prieur's Twelve Strokes put out the light and drive lances of shadow.
func test_third_phase_attacks_are_each_their_own() -> void:
	var made_of := {&"hearse": "GraveHand", &"judgement": "LightBeam", &"strokes": "LightBeam"}
	for scene in ["res://scenes/enemies/cocher.tscn", "res://scenes/enemies/angel.tscn", "res://scenes/enemies/prieur.tscn"]:
		var made := _world()
		var boss: FlyingBoss = load(scene).instantiate()
		boss.position = Vector2(150, 0)
		made[0].add_child(boss)
		await t.physics_frames(2)
		boss.phase = 3
		var attack: StringName = boss.attacks()[2][0]
		var start_x: float = boss.global_position.x
		boss.begin(attack, made[1])
		# Past the hearse's windup and well into its drive; the constellation while it kindles.
		await t.physics_frames(20 if attack == &"judgement" else 100)
		var found: Array = made[0].find_children("*", made_of[attack], false, false)
		t.ok(found.size() >= 3, "%s's %s: %d %s" % [boss.title(), attack, found.size(), made_of[attack]])
		t.eq(made[0].find_children("*", "FirePillar", false, false).size(), 0, "and no fire: fire is the Bête's")
		if attack == &"strokes":
			t.eq(made[0].find_children("*", "Eclipse", false, false).size(), 1, "the light dies for Midnight")
		if attack == &"hearse":
			t.ok(boss.global_position.x < start_x - 40.0, "the hearse drives at Ysolde")
		made[0].queue_free()
		await t.physics_frames(1)


func test_each_boss_phase_has_its_own_music() -> void:
	for scene in ["res://scenes/enemies/hell_beast.tscn", "res://scenes/enemies/nightmare.tscn", "res://scenes/enemies/cocher.tscn", "res://scenes/enemies/angel.tscn", "res://scenes/enemies/prieur.tscn", "res://scenes/enemies/bailli.tscn"]:
		var boss: Boss = load(scene).instantiate()
		for phase in boss.phases:
			boss.phase = phase + 1
			var track := boss.music_track()
			t.ok(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % track), "%s exists" % track)
		boss.free()


func test_a_pressed_boss_guards_until_its_guard_is_broken() -> void:
	var made := _world()
	var beast: HellBeast = load("res://scenes/enemies/hell_beast.tscn").instantiate()
	beast.position = Vector2(200, 16)
	made[0].add_child(beast)
	await t.physics_frames(2)
	for i in Boss.PRESSURE_HITS:
		Combat.strike(beast, 5, 150.0)
	t.ok(beast.guarding(), "blow after blow, it raises its guard")
	var before := beast.health.hp
	Combat.strike(beast, 5, 150.0)
	t.eq(beast.health.hp, before, "a plain blow glances off the guard")
	Combat.strike(beast, 5, 150.0, {guard_break = true})
	t.ok(not beast.guarding() and beast.dazed(), "a guard-breaking blow shatters it")
	t.ok(beast.is_stunned(), "and leaves it stunned")
	t.ok(beast.health.hp < before, "the blow lands")
	var dazed_hp := beast.health.hp
	beast.take_hit(10, 150.0)
	t.eq(beast.health.hp, dazed_hp - roundi(10 * Boss.DAZED_DAMAGE), "dazed, it takes harder blows")
	await t.physics_frames(int(Boss.GUARD_SHATTER_STUN * 60.0) + 4)
	t.ok(not beast.dazed() and not beast.is_stunned(), "until it shakes it off")
	made[0].queue_free()


func test_putting_the_bow_away_hides_it() -> void:
	var made := _world()
	var player: Player = made[1]
	player.arsenal.give_weapon(&"bow")
	player.arsenal.give_weapon(&"axe")
	player.arsenal.equip(&"bow", 0)
	await t.physics_frames(5)
	Input.action_press(&"attack")
	await t.physics_frames(10)
	player.arsenal.equip(&"axe", 0)
	Input.action_release(&"attack")
	await t.physics_frames(2)
	await _tap(&"attack")
	await t.physics_frames(20)
	var bows := player.find_children("*", "BowFx", false, false)
	t.ok(bows.all(func(bow: BowFx) -> bool: return not bow.visible), "no bow left in hand")
	made[0].queue_free()


func test_switching_weapons_mid_combo_builds_a_chain() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 30.0)
	hound.max_hp = 10000
	hound.health.max_hp = 10000
	hound.health.hp = 10000
	await t.physics_frames(2)
	hound.stagger(10.0)
	await _tap(&"attack")
	await t.physics_frames(8)
	t.eq(player.chain(), 0, "one weapon alone is no chain")
	await _tap(&"swap_weapon")
	await _tap(&"attack")
	await t.physics_frames(14)
	t.eq(player.chain(), 1, "the short sword following the long one links")
	t.near(player.final_damage(&"sword", 10.0), 12.0, 0.6, "and hits harder")
	await t.physics_frames(int(Player.CHAIN_WINDOW * 60.0) + 5)
	t.eq(player.chain(), 0, "the chain breaks after a pause")
	made[0].queue_free()


func test_double_jump_spreads_wings() -> void:
	var made := _world()
	var player: Player = made[1]
	await t.physics_frames(3)
	Input.action_press(&"jump")
	await t.physics_frames(12)
	Input.action_release(&"jump")
	await t.physics_frames(2)
	t.ok(not player.is_on_floor(), "high in the air")
	await _tap(&"jump")
	t.ok(player.velocity.y < -200.0, "a second jump in the air")
	t.eq(player.motor.air_jumps_left, 0, "spends the wings")
	t.eq(player.find_children("*", "WingsFx", false, false).size(), 1, "with wings")
	made[0].queue_free()


func test_the_cocher_raises_his_dead_and_they_go_with_him() -> void:
	var made := _world()
	var cocher: Cocher = load("res://scenes/enemies/cocher.tscn").instantiate()
	cocher.position = Vector2(150, -40)
	made[0].add_child(cocher)
	await t.physics_frames(2)
	cocher.phase = 2
	cocher.begin(&"raise", made[1])
	await t.physics_frames(60)
	var dead: Array = made[0].find_children("*", "Skeleton", false, false)
	t.eq(dead.size(), 2, "two of the drowned rise, one on either side of her")
	cocher.begin(&"raise", made[1])
	await t.physics_frames(60)
	t.eq(made[0].find_children("*", "Skeleton", false, false).size(), Cocher.RAISED_AT_MOST, "never more than three")
	cocher.phase = cocher.phases
	cocher.take_hit(100000, 0.0)
	await t.physics_frames(2)
	t.eq(made[0].find_children("*", "Skeleton", false, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size(), 0, "his dead do not outlast him")
	made[0].queue_free()


func test_aim_assist_bends_the_harpoon_toward_a_redite_above() -> void:
	var made := _world()
	var player: Player = made[1]
	var hound := _hound(made[0], 0.0)
	await t.physics_frames(2)
	hound.global_position = player.global_position + Vector2(60 * player.motor.facing, -40)
	t.ok(player.harpoon._assisted_angle() < -0.3, "the throw tilts up toward the Redite")
	hound.global_position = player.global_position + Vector2(-60 * player.motor.facing, -40)
	t.eq(player.harpoon._assisted_angle(), player.harpoon._angle, "one behind her is ignored")
	made[0].queue_free()
