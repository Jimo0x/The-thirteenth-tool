class_name Champion
extends Node2D
## A champion: one Redite grown huge on the thing it keeps repeating, the warden of a stretch of
## the night. It fights as its kind does, only bigger, harder and slower to fall, under its name on
## the HUD; at half its life it rages, and from then on its stamp throws a ring along the ground.
## Felled, it stays down for good and leaves what it was guarding. Placed with a digit glyph.
## When Ysolde comes within ENGAGE of it, walls of light close its arena (ARENA_HALF either side,
## or the room's own walls if nearer): she does not leave until it falls.
## Each has its signature, the first thing it does once the talking is over and again every
## SIGNATURE_EVERY seconds: the Fossoyeur sinks into the earth and bursts out behind her; the
## Fileuse climbs her thread to the vault and drops on her; the Brûlé flares up in two rings of
## fire; the Chien du Guet bounds at her three times; the Tête du Bailli throws a crown of fire
## all round it, twice; the Grand Chantre holds his note in three rings of sound; the Limier
## charges to one wall and straight back to the other; the Pleureuse vanishes and comes back at
## Ysolde's side three times, wailing; the Crieur de nuit rings the tocsin and the watch's hounds
## come in from the walls; the Geôlier throws his chain, hauls her in and stamps; the Saint du
## Vitrail brings the window down on her, shard after shard sweeping across the floor. Each
## lights up first (the telegraph). A champion's `move` names its signature when its kind's own
## (`base`) is already taken.

const RAGE_PULSE := 3.5
const RING_RADIUS := 84.0
const RING_DAMAGE := 10
const RAGE_SPEED := 1.35
## Within this distance of Ysolde its name and bar show on the HUD.
const NOTICE := 260.0
const ENGAGE := 110.0
const ARENA_HALF := 14.0 * 16.0
const ARENA_REACH := 8.0 * 16.0
const SIGNATURE_EVERY := 7.0
const WINDUP := 0.55
const BURROW_DEPTH := 30.0
const BEHIND := 40.0
const BURST_DAMAGE := 14
const HOP_HEIGHT := 56.0
const HOP_TIME := 0.42
const CROWN := 10
const CROWN_SPEED := 120.0
const NOTE_RINGS := [70.0, 105.0, 140.0]
const NOTE_COLOR := Color(1.9, 1.6, 2.4)
const RUSH_SPEED := 330.0
const FIRE := Color(2.4, 1.1, 0.35)
const WAIL_SIDE := 34.0
const WAIL_COLOR := Color(0.9, 0.7, 1.6)
const HOUNDS := 2
const HOUND := preload("res://scenes/enemies/hound.tscn")
const CHAIN_REACH := 220.0
const CHAIN_PULL := 0.45
const CHAIN_STOP := 30.0
const SHARDS := 8
const SHARD_GAP := 28.0
const SHARD_WARNING := 0.45
const GLASS := Color(1.3, 1.8, 2.4)
## Between its signatures, its own blow when Ysolde is within BLOW_REACH (see blow()).
const BLOW_EVERY := 2.6
const BLOW_REACH := 150.0
const BLOW_WINDUP := 0.4
const CLOD := Color(0.75, 0.6, 0.45)
const THREAD_COLOR := Color(1.6, 1.6, 1.5)

## Each champion's own body (tools/assets/champions.py): look, frame width, whether the art faces
## left. Drawn at its strip's own size: pixel art scaled by anything but a whole number smears.
## Strips are named after the animations of its base Redite.
const BODIES := {
	"1": ["shadow", 80, true], "2": ["andromalius", 57, false], "3": ["thorn_mage", 87, false],
	"4": ["wartaur", 80, true], "5": ["minion", 45, false], "6": ["staff_mage", 122, false],
	"7": ["gnu", 120, true], "8": ["robe_mage", 85, false], "9": ["disciple", 45, false],
	"0": ["golem", 64, true], "U": ["blatty", 64, false],
}
## Bases whose art faces left (they flip to walk right).
const LEFT_FACING_BASES := ["z", "i", "j"]
## Enraged, it reddens without growing brighter.
const RAGE_TINT := Color(1.0, 0.72, 0.72)

const ALL := {
	"1": {base = "z", name = "Le Fossoyeur", epithet = "Qui creusait la fosse avant qu'on ait le corps", hp = 260, scale = 1.8, tint = Color(1.25, 1.15, 0.95), reward = &"coeur", entrance = &"ground",
		lines = [
			["Le Fossoyeur", "Tu marches sur ma fosse, sonneuse. Trois cents nuits que je la creuse."],
			[BossIntro.YSOLDE, "C'est celle d'Aubin. On n'a jamais retrouvé son corps."],
			["Le Fossoyeur", "Alors je creuse plus profond. Elle n'est jamais assez profonde pour ce que tu y as jeté."],
			[BossIntro.YSOLDE, "Pose ta pelle."],
			["Le Fossoyeur", "Viens me la prendre. Et prends ta place dedans."],
		]},
	"2": {base = "i", name = "La Fileuse", epithet = "Qui tend ses filets sous l'eau noire", hp = 220, scale = 2.4, tint = Color(1.1, 1.4, 1.1), reward = &"tear", entrance = &"above",
		lines = [
			["La Fileuse", "Chut. Tu fais trembler mes fils, sonneuse."],
			[BossIntro.YSOLDE, "Tes filets sont dans l'eau où Aubin est tombé."],
			["La Fileuse", "Il s'y est pris comme une mouche. J'ai tiré, tiré… et le fil a cassé."],
			[BossIntro.YSOLDE, "Tu as voulu le sortir de là ?"],
			["La Fileuse", "J'ai voulu le garder. Viens. J'ai du fil pour deux."],
		]},
	"3": {base = "j", name = "Le Brûlé de la Chapelle", epithet = "Qui chantait encore quand le toit tomba", hp = 300, scale = 1.7, tint = Color(1.6, 1.0, 0.7), reward = &"cire", entrance = &"flare",
		lines = [
			["Le Brûlé de la Chapelle", "Kyrie… Kyrie… Le toit brûle, et la messe n'est pas finie."],
			[BossIntro.YSOLDE, "La chapelle est tombée. Il n'y a plus personne pour t'entendre."],
			["Le Brûlé de la Chapelle", "Ils sont tous là, sous les poutres. On chantait pour qu'il revienne du marais."],
			[BossIntro.YSOLDE, "Il n'est pas revenu."],
			["Le Brûlé de la Chapelle", "Alors chante avec moi, sonneuse. Ça brûle moins quand on chante."],
		]},
	"4": {base = "w", name = "Le Chien du Guet", epithet = "Qui n'a pas aboyé cette nuit-là", hp = 300, scale = 1.9, tint = Color(0.9, 0.95, 1.4), reward = &"coeur", entrance = &"above",
		lines = [
			[BossIntro.YSOLDE, "Le chien du guet. Cette nuit-là, tu n'as pas aboyé."],
			["Le Chien du Guet", "Grrr… On m'avait dit de me taire. Le Bailli tenait ma laisse."],
			[BossIntro.YSOLDE, "Aubin a crié aux portes. Tu l'as entendu."],
			["Le Chien du Guet", "J'ai tout entendu. Je n'ai rien dit. Maintenant j'aboie pour rien, toutes les nuits."],
			[BossIntro.YSOLDE, "Alors tais-toi pour de bon."],
		]},
	"5": {base = "s", name = "La Tête du Bailli", epithet = "Qui signa l'ordre de fermer les portes", hp = 240, scale = 1.3, tint = Color(1.5, 1.2, 0.8), reward = &"tear", entrance = &"above",
		lines = [
			["La Tête du Bailli", "Qui entre sans sauf-conduit ? Les portes sont fermées. Par ordre."],
			[BossIntro.YSOLDE, "Par ton ordre. Mon frère était dehors."],
			["La Tête du Bailli", "Un enfant contre une ville. J'ai signé. J'ai bien signé. J'ai toute ma tête."],
			[BossIntro.YSOLDE, "Tu n'as plus que ta tête."],
			["La Tête du Bailli", "Et elle brûle encore de l'avoir fait. Approche, que je te montre."],
		]},
	"6": {base = "M", name = "Le Grand Chantre", epithet = "Qui tient la note depuis neuf heures", hp = 320, scale = 1.6, tint = Color(1.3, 1.2, 1.6), reward = &"cire", entrance = &"flare",
		lines = [
			["Le Grand Chantre", "Aaaaah… Ne m'interromps pas. Neuf heures n'ont pas fini de sonner."],
			[BossIntro.YSOLDE, "Il est minuit passé. Depuis trois cents nuits."],
			["Le Grand Chantre", "Si je lâche la note, la messe finit. Si la messe finit, on enterre un enfant sans corps."],
			[BossIntro.YSOLDE, "Il faut bien finir un jour."],
			["Le Grand Chantre", "Pas avant le dernier souffle. Le mien… ou le tien."],
		]},
	"7": {base = "h", name = "Le Limier du Gouffre", epithet = "Qui flaire encore la trace d'Aubin", hp = 240, scale = 1.8, tint = Color(2.0, 1.25, 1.15), reward = &"coeur", entrance = &"above",
		lines = [
			["Le Limier du Gouffre", "Snff… snff… La vase. Les joncs. Et lui, toujours lui."],
			[BossIntro.YSOLDE, "Tu sens encore Aubin ?"],
			["Le Limier du Gouffre", "Sa trace descend dans le gouffre et ne remonte jamais. Je la suis chaque nuit jusqu'au fond."],
			[BossIntro.YSOLDE, "Il n'y a rien au fond."],
			["Le Limier du Gouffre", "Il y a toi, maintenant. Et tu sens comme lui."],
		]},
	"8": {base = "g", move = &"wail", name = "La Pleureuse", epithet = "Payée deux sous la larme", hp = 260, scale = 1.7, tint = Color(1.2, 1.1, 1.7), reward = &"coeur", entrance = &"flare",
		lines = [
			["La Pleureuse", "Hhh… hhh… On m'a payée pour pleurer. Deux sous la larme."],
			[BossIntro.YSOLDE, "Tu as pleuré à l'enterrement d'Aubin."],
			["La Pleureuse", "Un cercueil vide, et pas une larme dans la famille. Alors j'ai pleuré pour vous tous."],
			[BossIntro.YSOLDE, "Je n'avais plus de larmes."],
			["La Pleureuse", "Je t'en prête. Elles sont lourdes, tu verras."],
		]},
	"9": {base = "z", move = &"tocsin", name = "Le Crieur de nuit", epithet = "Qui cria la fermeture des portes", hp = 280, scale = 1.7, tint = Color(1.4, 1.25, 0.9), reward = &"tear", entrance = &"above",
		lines = [
			["Le Crieur de nuit", "Oyez ! Oyez ! Par ordre du Bailli, les portes sont closes jusqu'à l'aube !"],
			[BossIntro.YSOLDE, "Tu l'as crié dans toutes les rues. Mon frère t'a entendu ?"],
			["Le Crieur de nuit", "Tout le monde m'a entendu. Personne n'a ouvert. C'était l'ordre."],
			[BossIntro.YSOLDE, "C'est fini, l'ordre. Il n'y a plus de Bailli."],
			["Le Crieur de nuit", "Il reste le guet. Oyez ! Qu'on lâche les chiens !"],
		]},
	"0": {base = "z", move = &"chain", name = "Le Geôlier", epithet = "Qui avait la clé de la porte du marais", hp = 320, scale = 1.9, tint = Color(1.05, 1.1, 1.3), reward = &"cire", entrance = &"ground",
		lines = [
			["Le Geôlier", "Clic. Clac. Toutes les clés sont là. Aucune porte n'a bougé."],
			[BossIntro.YSOLDE, "Tu avais la clé de la porte du marais."],
			["Le Geôlier", "Je l'avais à la ceinture. Il frappait. J'ai compté les coups pour ne pas l'entendre."],
			[BossIntro.YSOLDE, "Combien ?"],
			["Le Geôlier", "Trente-deux. Approche, sonneuse. Ma chaîne est assez longue pour toi."],
		]},
	"U": {base = "g", move = &"shards", name = "Le Saint du Vitrail", epithet = "Qui vit la lanterne s'éteindre", hp = 300, scale = 1.8, tint = Color(1.2, 1.6, 2.0), reward = &"coeur", entrance = &"flare",
		lines = [
			["Le Saint du Vitrail", "Je regardais la ville depuis ma fenêtre. Toute la nuit. Je n'ai que des yeux de verre."],
			[BossIntro.YSOLDE, "Tu as vu Aubin tomber."],
			["Le Saint du Vitrail", "J'ai vu sa lanterne s'éteindre dans le marais. Je n'ai rien pu faire. Je ne suis qu'un dessin."],
			[BossIntro.YSOLDE, "Alors descends de ta fenêtre."],
			["Le Saint du Vitrail", "J'en descends. Et le verre descend avec moi."],
		]},
}

var data: Dictionary
## "champion:glyph" (each stands in one place only), kept in Arsenal.found once felled.
var id := ""
## Its layout glyph, the key of ALL and BODIES.
var glyph := ""
var enraged := false
var engaged := false
var _pulse_left := RAGE_PULSE
var _walls: Array[ArenaWall] = []
var _signature_left := SIGNATURE_EVERY
var _blow_left := BLOW_EVERY
## A signature moving its body by hand: the Redite's own will waits, and touching it still hurts.
var _moving := false
var _move: Tween
## The height of the vault the Fileuse hangs from while she is up her thread (INF: no thread).
var _vault_y := INF
## Where the current bound or crossing of a signature set out from and goes to: kept here, as a
## lambda only holds a copy of the locals it was made with.
var _from := Vector2.ZERO
var _to := Vector2.ZERO
## The Crieur's hounds, still running: they go down with him.
var _hounds: Array[Enemy] = []
## Where the Geôlier's chain ends while it is out (INF: coiled at his belt).
var _chain_end := Vector2.INF
## Where weapons strike it: the size of the body drawn, open to blows whenever its body is.
var _hurtbox := Area2D.new()


## Makes `glyph`'s champion out of a fresh Redite of its kind, before it enters the tree.
static func make(glyph: String) -> Enemy:
	var champion := Champion.new()
	champion.data = ALL[glyph]
	champion.id = "champion:%s" % glyph
	champion.glyph = glyph
	var enemy: Enemy = Room.ENTITIES[champion.data.base].instantiate()
	enemy.max_hp = champion.data.hp
	enemy.contact_damage = roundi(enemy.contact_damage * 1.3)
	enemy.bronze = 40
	enemy.heavy = true
	enemy.scale = Vector2.ONE * champion.data.scale
	enemy.add_to_group(&"champion")
	enemy.add_child(champion)
	return enemy


## Felled once, a champion never stands again.
static func felled(glyph: String, tree: SceneTree) -> bool:
	var player := tree.get_first_node_in_group(&"player") as Player
	return player != null and "champion:%s" % glyph in player.arsenal.found


func _ready() -> void:
	var enemy := get_parent() as Enemy
	enemy.died.connect(_on_died)
	# The Redite fills its sprite in its own _ready, after this one: dress it once that is done.
	enemy.ready.connect(_dress, CONNECT_ONE_SHOT)
	# The layout stands Redites on a cell's middle: lift the bigger body clear of the floor.
	var shape := enemy.get_node(^"Shape") as CollisionShape2D
	enemy.position.y -= (shape.shape as RectangleShape2D).size.y * (data.scale - 1.0) / 2.0


## Swaps the Redite's frames for the champion's own body, keeping each animation's name, speed
## and looping so the Redite's will (which waits on some of them) runs unchanged.
func _dress() -> void:
	var enemy := get_parent() as Enemy
	var sprite := enemy.get_node(^"Sprite") as AnimatedSprite2D
	var look: String = BODIES[glyph][0]
	var width: int = BODIES[glyph][1]
	var base := sprite.sprite_frames
	var anims := []
	for anim in base.get_animation_names():
		var path := "res://assets/champions/%s/%s.png" % [look, anim]
		if not ResourceLoader.exists(path):
			push_error("Champion %s: no strip %s for its base's animation '%s'. Add it in tools/assets/champions.py." % [glyph, path, anim])
			return
		var texture: Texture2D = load(path)
		anims.append({name = anim, texture = texture, count = texture.get_width() / width, fps = base.get_animation_speed(anim), loop = base.get_animation_loop(anim), align = &"center" if data.base == "s" else &"feet"})
	var current := sprite.animation
	var playing := sprite.is_playing()
	var frame := sprite.frame
	sprite.sprite_frames = SpriteSheet.build(anims, 0.0)
	sprite.animation = current
	sprite.frame = mini(frame, sprite.sprite_frames.get_frame_count(current) - 1)
	if playing:
		sprite.play()
	var height: float = 1.0 / data.scale
	var mirrored: bool = BODIES[glyph][2] != (data.base in LEFT_FACING_BASES)
	sprite.scale = Vector2(-height if mirrored else height, height)
	# Blows land on the body drawn, not on the Redite's box made for a body a fraction of its size:
	# its widest pose, a little inside the art (stray limbs, cloth), feet where they were. A box of
	# its own, which weapons find (Combat.overlapping) and walls ignore: the body it moves with stays
	# the Redite's, so it fits under every vault it fitted under before.
	var drawn := Vector2.ZERO
	for anim in anims:
		drawn = drawn.max(Vector2(anim.texture.get_image().get_region(Rect2i(0, 0, width, anim.texture.get_height())).get_used_rect().size))
	var body := enemy.get_node(^"Shape") as CollisionShape2D
	var box := RectangleShape2D.new()
	box.size = drawn * height * Vector2(0.8, 0.9)
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position.y = body.position.y + (body.shape as RectangleShape2D).size.y / 2.0 - box.size.y / 2.0
	_hurtbox.collision_layer = enemy.collision_layer
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.add_to_group(&"hurtbox")
	_hurtbox.add_child(shape)
	enemy.add_child(_hurtbox)


func title() -> String:
	return data.name


func _physics_process(delta: float) -> void:
	var enemy := get_parent() as Enemy
	# Under the earth, mid-burrow or dead, its body leaves the weapons' layer: so does its box.
	_hurtbox.collision_layer = enemy.collision_layer
	if enemy.is_dead():
		return
	if not engaged and enemy.spot_player(Vector2(ENGAGE, ENGAGE)) != null:
		_close_arena(enemy)
	if not enraged and enemy.health.hp <= enemy.max_hp / 2:
		_enrage(enemy)
	if _moving:
		enemy._hurt_overlapping_player()
		queue_redraw()
	if engaged and not _moving and not enemy.is_stunned():
		_signature_left -= delta
		_blow_left -= delta
		if _signature_left <= 0.0:
			signature()
		# Not out of the earth yet (its body off the weapons' layer), not a breath before its signature.
		elif _blow_left <= 0.0 and _signature_left > 1.0 and enemy.collision_layer != 0 and enemy.spot_player(Vector2(BLOW_REACH, BLOW_REACH)) != null:
			blow()
	if not enraged or enemy.is_stunned():
		return
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		_pulse_left = RAGE_PULSE
		_stamp(enemy)


## Walls of light either side, where the room has none of its own nearer; its name is struck.
func _close_arena(enemy: Enemy) -> void:
	engaged = true
	var space := enemy.get_world_2d().direct_space_state
	var centre := enemy.global_position
	for side in [-1.0, 1.0]:
		var out := centre + Vector2(side * ARENA_HALF, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(centre, out, Combat.WORLD, [enemy.get_rid()]))
		if hit.is_empty():
			_walls.append(ArenaWall.raise(enemy.get_parent(), out.x, centre, ARENA_REACH, data.tint))
	Sound.play(&"slam", 0.0)
	GameFeel.shake(4.0, 0.3)
	FloatingText.spawn(enemy.get_parent(), centre + Vector2(0, -64), data.name, Color(2.0, 1.6, 1.0), 14)
	FloatingText.spawn(enemy.get_parent(), centre + Vector2(0, -50), data.epithet, Color(1.5, 1.3, 1.1), 9)


func _enrage(enemy: Enemy) -> void:
	enraged = true
	(enemy.get_node(^"Sprite") as AnimatedSprite2D).speed_scale = RAGE_SPEED
	enemy.base_tint = RAGE_TINT
	FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -50), "%s enrage !" % data.name, Color(2.0, 0.8, 0.5), 11)
	GameFeel.shake(5.0, 0.35)
	_stamp(enemy)


## A ring along the ground from its feet: jump it or roll through it.
func _stamp(enemy: Enemy) -> void:
	Shockwave.spawn(enemy.get_parent(), enemy.global_position, data.tint, RING_RADIUS, RING_DAMAGE, Combat.PLAYER)
	Sound.play(&"slam", 0.1, -4.0)


## Its own move: it lights up, then does what only it does.
func signature() -> void:
	var enemy := get_parent() as Enemy
	if enemy.is_dead() or _moving:
		return
	_signature_left = SIGNATURE_EVERY * (0.7 if enraged else 1.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	Sound.play(&"roar", 0.15, -4.0)
	ImpactFx.spawn(enemy.get_parent(), enemy.global_position, data.tint, 18.0)
	var windup := _light_up(enemy, 1.9, WINDUP)
	match data.get("move", data.base):
		&"wail":
			for i in 3:
				_wail(windup, enemy, player, -1.0 if i % 2 == 0 else 1.0)
		&"tocsin":
			windup.tween_callback(func() -> void: _tocsin(enemy))
			windup.tween_interval(0.6)
		&"chain":
			_chain(windup, enemy, player)
		&"shards":
			windup.tween_callback(func() -> void: _shards(enemy, player))
			windup.tween_interval(SHARD_WARNING + SHARDS * 0.08 + 0.3)
		"z":
			_burrow(windup, enemy, player)
		"i":
			_climb_and_drop(windup, enemy, player)
		"j":
			for ring in 2:
				windup.tween_callback(func() -> void: _ring(enemy, FIRE, 80.0 + ring * 40.0, 16, &"fire"))
				windup.tween_interval(0.4)
		"w":
			for hop in 3:
				_bound(windup, enemy, player)
		"s":
			for volley in 2:
				windup.tween_callback(func() -> void: _crown(enemy, volley * PI / CROWN))
				windup.tween_interval(0.5)
		"M":
			for radius in NOTE_RINGS:
				windup.tween_callback(func() -> void: _ring(enemy, NOTE_COLOR, radius, 12, &"bell"))
				windup.tween_interval(0.45)
		"h":
			var toward := 1.0 if player.global_position.x >= enemy.global_position.x else -1.0
			_rush(windup, enemy, _rush(windup, enemy, enemy.global_position.x, toward), -toward)


## Its blow, what its body is made for: lit up a moment (the telegraph), then it strikes.
func blow() -> void:
	var enemy := get_parent() as Enemy
	if enemy.is_dead() or _moving:
		return
	_blow_left = BLOW_EVERY * (0.7 if enraged else 1.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead():
		return
	var sprite := enemy.get_node(^"Sprite") as AnimatedSprite2D
	var was := sprite.animation
	_face(enemy, player.global_position.x)
	Sound.play(&"punch", 0.2, -6.0)
	var move := _light_up(enemy, 1.5, BLOW_WINDUP)
	var heading := signf(player.global_position.x - enemy.global_position.x)
	var feet := enemy.global_position.y + _half_height(enemy)
	match glyph:
		"1":  # the Fossoyeur's shovel: a sweep in front, and the earth it throws at her
			move.tween_callback(func() -> void:
				_cleave(enemy, heading, Vector2(56, 44), 14)
				for i in 3:
					_shoot(enemy, Vector2(heading * (90.0 + i * 45.0), -170.0), 10, CLOD, Projectile.Look.STONE, 500.0))
		"2":  # the Fileuse's threads, three in a fan
			move.tween_callback(func() -> void:
				Sound.play(&"lash")
				var aim := (player.global_position - enemy.global_position).angle()
				for i in 3:
					_shoot(enemy, Vector2.from_angle(aim + (i - 1) * 0.22) * 170.0, 10, THREAD_COLOR, Projectile.Look.BLADE))
		"3":  # the Brûlé's pillars of fire, up from the floor where she stands, smoke first
			move.tween_callback(func() -> void:
				for i in 3:
					var at := Vector2(_inside(enemy, player.global_position.x + (i - 1) * 34.0), feet)
					Dust.spawn(enemy.get_parent(), at, &"land")
					get_tree().create_timer(0.5 + i * 0.12).timeout.connect(func() -> void:
						if not is_inside_tree():
							return
						Shockwave.spawn(enemy.get_parent(), at, FIRE, 20.0, 12, Combat.PLAYER)
						Projectile.shoot(enemy.get_parent(), at + Vector2(0, -6), Vector2(0, -150.0), 12, Combat.PLAYER, FIRE, Projectile.Look.FIREBALL)
						Sound.play(&"fire", 0.2, -4.0)))
			move.tween_interval(0.5)
		"4":  # the Chien du Guet's axe, down from over its head, and the floor splits ahead
			move.tween_callback(func() -> void: sprite.play(&"crouch"))
			move.tween_interval(0.2)
			move.tween_callback(func() -> void:
				_cleave(enemy, heading, Vector2(70, 56), 16)
				Shockwave.spawn(enemy.get_parent(), Vector2(enemy.global_position.x + heading * 56.0, feet), data.tint, 36.0, 12, Combat.PLAYER)
				GameFeel.shake(4.0, 0.2))
		"5":  # the Tête du Bailli spits fire at her, three times
			for i in 3:
				move.tween_callback(func() -> void:
					Sound.play(&"fire", 0.2, -4.0)
					_shoot(enemy, (player.global_position - enemy.global_position).normalized() * 160.0, 11, FIRE, Projectile.Look.FIREBALL))
				move.tween_interval(0.18)
		"6":  # the Grand Chantre's sceptre lifted: five notes in a fan
			move.tween_callback(func() -> void:
				sprite.play(&"cast")
				Sound.play(&"bell", 0.1, -4.0)
				var aim := (player.global_position - enemy.global_position).angle()
				for i in 5:
					_shoot(enemy, Vector2.from_angle(aim + (i - 2) * 0.25) * 130.0, 10, NOTE_COLOR, Projectile.Look.FIREBALL))
			move.tween_interval(0.4)
		"7":  # the Limier lowers its horns and butts: a short rush, touching it hurts
			move.tween_callback(func() -> void:
				sprite.play(&"windup")
				_from = enemy.global_position
				_to = Vector2(_inside(enemy, _from.x + heading * 110.0), _from.y)
				Sound.play(&"swing_heavy", 0.2, -4.0))
			move.tween_method(func(t: float) -> void: enemy.global_position = _from.lerp(_to, t), 0.0, 1.0, 0.28).set_ease(Tween.EASE_OUT)
			move.tween_callback(func() -> void: Dust.spawn(enemy.get_parent(), Vector2(enemy.global_position.x, feet), &"land"))
		"8":  # the Pleureuse's tears, falling on her from above
			move.tween_callback(func() -> void:
				sprite.play(&"shriek")
				Sound.play(&"roar", 0.3, -6.0)
				for i in 5:
					var x := _inside(enemy, player.global_position.x + (i - 2) * 26.0)
					var top := _probe(enemy, Vector2(0, -110.0), Vector2(x, player.global_position.y)).y + 8.0
					_shoot(enemy, Vector2(0, 40.0), 9, WAIL_COLOR, Projectile.Look.ARROW, 400.0, Vector2(x, top)))
			move.tween_interval(0.5)
		"9":  # the Crieur's handbell: a near peal, then a far one
			for radius in [50.0, 90.0]:
				move.tween_callback(func() -> void: _ring(enemy, data.tint, radius, 10, &"bell"))
				move.tween_interval(0.35)
		"0":  # the Geôlier's fist on the floor, the stone cracking either side
			move.tween_callback(func() -> void:
				_cleave(enemy, heading, Vector2(50, 40), 15)
				for side in [-1.0, 1.0]:
					Shockwave.spawn(enemy.get_parent(), Vector2(enemy.global_position.x + side * 44.0, feet), data.tint, 40.0, 12, Combat.PLAYER)
				GameFeel.shake(5.0, 0.25))
		"U":  # the Saint's glass, shard after shard straight at her
			for i in 3:
				move.tween_callback(func() -> void:
					Sound.play(&"parry", 0.2, -6.0)
					_shoot(enemy, (player.global_position - enemy.global_position).normalized() * 220.0, 10, GLASS, Projectile.Look.BLADE))
				move.tween_interval(0.12)
	move.tween_interval(0.3)
	# Back to what its will was showing: its will waits on some of its animations.
	move.tween_callback(func() -> void: sprite.play(was))


## Lit up by hand (its own tint is laid on each frame of its will, which waits now), dimmed again
## after `seconds`: the move that follows is chained on the tween returned.
func _light_up(enemy: Enemy, glow: float, seconds: float) -> Tween:
	var look := (enemy.get_node(^"Sprite") as AnimatedSprite2D).material as ShaderMaterial
	look.set_shader_parameter(&"tint", enemy.base_tint * glow)
	var move := _take_over(enemy)
	move.tween_interval(seconds)
	move.tween_callback(func() -> void: look.set_shader_parameter(&"tint", enemy.base_tint))
	return move


## A blow `box` wide in front of it (`heading`), on her if she is in it.
func _cleave(enemy: Enemy, heading: float, box: Vector2, damage: int) -> void:
	var reach := Rect2(enemy.global_position + Vector2(heading * box.x / 2.0, -box.y * 0.2) - box / 2.0, box)
	SlashFx.spawn(enemy.get_parent(), enemy.global_position + Vector2(heading * 12.0, -10.0), int(heading), box.x * 0.6, -1.4, 0.9, data.tint, 6.0)
	Sound.play(&"swing_heavy", 0.15)
	for body in Combat.overlapping(enemy, reach, Combat.PLAYER):
		if body is Player:
			body.hurt(damage, enemy.global_position.x, enemy)


## A shot at her from its middle (or `at`), falling under `gravity`.
func _shoot(enemy: Enemy, velocity: Vector2, damage: int, color: Color, look: Projectile.Look, gravity := 0.0, at := Vector2.INF) -> void:
	var shot := Projectile.shoot(enemy.get_parent(), enemy.global_position if at == Vector2.INF else at, velocity, damage, Combat.PLAYER, color, look)
	shot.gravity = gravity


## Gone in a breath, back at her side (`side` of where she faces) with a wail that rings out.
func _wail(move: Tween, enemy: Enemy, player: Player, side: float) -> void:
	move.tween_property(enemy, "modulate:a", 0.0, 0.15)
	move.tween_callback(func() -> void:
		enemy.global_position.x = _inside(enemy, player.global_position.x + player.motor.facing * side * WAIL_SIDE)
		enemy.global_position.y = player.global_position.y
		_face(enemy, player.global_position.x))
	move.tween_property(enemy, "modulate:a", 1.0, 0.15)
	move.tween_callback(func() -> void:
		Shockwave.spawn(enemy.get_parent(), enemy.global_position, WAIL_COLOR, 58.0, 12, Combat.PLAYER)
		Sound.play(&"roar", 0.3, -2.0)
		GameFeel.shake(3.0, 0.2))
	move.tween_interval(0.4)


## The bell of the watch, and a hound of the watch in from each wall of the arena.
func _tocsin(enemy: Enemy) -> void:
	_hounds = _hounds.filter(func(hound: Enemy) -> bool: return is_instance_valid(hound) and not hound.is_dead())
	_ring(enemy, data.tint, 60.0, 10, &"bell")
	for side in [-1.0, 1.0]:
		if _hounds.size() >= HOUNDS:
			return
		var hound: Enemy = HOUND.instantiate()
		hound.position = enemy.position + Vector2(_inside(enemy, enemy.global_position.x + side * 2000.0) - enemy.global_position.x, 0)
		enemy.get_parent().add_child(hound)
		ImpactFx.spawn(enemy.get_parent(), hound.global_position, data.tint, 16.0)
		_hounds.append(hound)


## His chain flies out to her, hauls her in to his feet, and he stamps.
func _chain(move: Tween, enemy: Enemy, player: Player) -> void:
	move.tween_callback(func() -> void:
		_from = player.global_position
		_face(enemy, _from.x)
		Sound.play(&"lash"))
	move.tween_method(func(t: float) -> void:
		_chain_end = enemy.global_position.lerp(_from, t), 0.0, 1.0, 0.15)
	move.tween_callback(func() -> void:
		if player.global_position.distance_to(enemy.global_position) > CHAIN_REACH:
			_chain_end = Vector2.INF  # out of reach, it falls short
			return
		player.hurt(8, enemy.global_position.x, enemy)
		_to = Vector2(enemy.global_position.x + signf(_from.x - enemy.global_position.x) * CHAIN_STOP, _from.y))
	move.tween_method(func(t: float) -> void:
		if _chain_end == Vector2.INF:
			return
		var step := _from.lerp(_to, t) - player.global_position
		if not player.test_move(player.global_transform, step):
			player.global_position += step
		_chain_end = player.global_position, 0.0, 1.0, CHAIN_PULL).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void:
		_chain_end = Vector2.INF
		_ring(enemy, data.tint, 64.0, BURST_DAMAGE, &"slam"))


## Glass from the vault, one shard after the other from its side across to past her: dust falls
## first where each will.
func _shards(enemy: Enemy, player: Player) -> void:
	var heading := signf(player.global_position.x - enemy.global_position.x)
	for i in SHARDS:
		var x := _inside(enemy, enemy.global_position.x + heading * (24.0 + i * SHARD_GAP))
		var top := _probe(enemy, Vector2(0, -400), Vector2(x, enemy.global_position.y)).y + 6.0
		Dust.spawn(enemy.get_parent(), Vector2(x, top), &"land")
		get_tree().create_timer(SHARD_WARNING + i * 0.08).timeout.connect(func() -> void:
			if not is_inside_tree():
				return
			var shard := Projectile.shoot(enemy.get_parent(), Vector2(x, top), Vector2(0, 80.0), 12, Combat.PLAYER, GLASS, Projectile.Look.BLADE)
			shard.gravity = 600.0)
	Sound.play(&"parry", 0.2, -2.0)


## Holds the Redite still under the signature's hand; it gets its will back when the move ends.
func _take_over(enemy: Enemy) -> Tween:
	_moving = true
	enemy.set_physics_process(false)
	enemy.velocity = Vector2.ZERO
	_move = create_tween()
	_move.finished.connect(func() -> void:
		_moving = false
		_vault_y = INF
		queue_redraw()
		enemy.set_physics_process(true))
	return _move


## Into the earth, untouchable, and up again behind her through a grave that cracks open first.
func _burrow(move: Tween, enemy: Enemy, player: Player) -> void:
	var layer := enemy.collision_layer
	var rest_y := enemy.position.y
	move.tween_callback(func() -> void:
		enemy.collision_layer = 0
		Dust.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, 16), &"land"))
	move.tween_property(enemy, "position:y", rest_y + BURROW_DEPTH, 0.3).set_ease(Tween.EASE_IN)
	move.tween_callback(func() -> void:
		enemy.visible = false
		var behind := _inside(enemy, player.global_position.x - player.motor.facing * BEHIND)
		enemy.global_position.x = behind
		GraveHand.rise(enemy.get_parent(), Vector2(behind, enemy.global_position.y - BURROW_DEPTH + _half_height(enemy)), 0.45, data.tint))
	move.tween_interval(0.6)
	move.tween_callback(func() -> void:
		enemy.visible = true
		enemy.collision_layer = layer
		_ring(enemy, data.tint, 40.0, BURST_DAMAGE, &"slam")
		_face(enemy, player.global_position.x))
	move.tween_property(enemy, "position:y", rest_y, 0.18).set_ease(Tween.EASE_OUT)


## Up her thread into the vault, across above Ysolde, a beat hanging there, then down on her.
func _climb_and_drop(move: Tween, enemy: Enemy, player: Player) -> void:
	var rest_y := enemy.position.y
	var vault := _probe(enemy, Vector2(0, -400)).y
	var high := rest_y - (enemy.global_position.y - vault - _half_height(enemy) - 4.0)
	move.tween_callback(func() -> void: _vault_y = vault)
	move.tween_property(enemy, "position:y", high, 0.7).set_trans(Tween.TRANS_SINE)
	move.tween_callback(func() -> void: _from = enemy.global_position)
	move.tween_method(func(t: float) -> void:
		enemy.global_position.x = lerpf(_from.x, _inside(enemy, player.global_position.x), t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	move.tween_interval(0.35)
	move.tween_callback(func() -> void: _vault_y = INF)
	move.tween_property(enemy, "position:y", rest_y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	move.tween_callback(func() -> void:
		_ring(enemy, data.tint, 70.0, BURST_DAMAGE, &"slam")
		GameFeel.shake(5.0, 0.3))


## One bound at where she stands now, a ring where it lands.
func _bound(move: Tween, enemy: Enemy, player: Player) -> void:
	move.tween_callback(func() -> void:
		_from = enemy.global_position
		_to = Vector2(_inside(enemy, player.global_position.x), _from.y)
		_face(enemy, _to.x)
		Sound.play(&"swing_heavy", 0.2, -4.0))
	move.tween_method(func(t: float) -> void:
		enemy.global_position = _from.lerp(_to, t) + Vector2(0, -sin(PI * t) * HOP_HEIGHT), 0.0, 1.0, HOP_TIME)
	move.tween_callback(func() -> void:
		_ring(enemy, data.tint, 50.0, 12, &"slam")
		Dust.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, _half_height(enemy)), &"land"))
	move.tween_interval(0.12)


## Straight along the floor from `from_x` to the wall that way, which shakes as it hits it.
## Returns where it stops.
func _rush(move: Tween, enemy: Enemy, from_x: float, heading: float) -> float:
	var to_x := _probe(enemy, Vector2(heading * 2000.0, 0), Vector2(from_x, enemy.global_position.y)).x - heading * (_half_width(enemy) + 2.0)
	move.tween_callback(func() -> void: _face(enemy, to_x))
	move.tween_method(func(x: float) -> void: enemy.global_position.x = x, from_x, to_x, absf(to_x - from_x) / RUSH_SPEED)
	move.tween_callback(func() -> void:
		GameFeel.shake(5.0, 0.3)
		Sound.play(&"slam", 0.0)
		Dust.spawn(enemy.get_parent(), enemy.global_position + Vector2(heading * _half_width(enemy), _half_height(enemy)), &"land"))
	move.tween_interval(0.25)
	return to_x


## A ring of fireballs flung out all round it.
func _crown(enemy: Enemy, turn: float) -> void:
	Sound.play(&"fire")
	for i in CROWN:
		var out := Vector2.from_angle(turn + i * TAU / CROWN)
		Projectile.shoot(enemy.get_parent(), enemy.global_position + out * 12.0, out * CROWN_SPEED, 12, Combat.PLAYER, FIRE, Projectile.Look.FIREBALL)


func _ring(enemy: Enemy, color: Color, radius: float, damage: int, sound: StringName) -> void:
	var feet := enemy.global_position + Vector2(0, _half_height(enemy))
	Shockwave.spawn(enemy.get_parent(), feet, color, radius, damage, Combat.PLAYER)
	Sound.play(sound, 0.1, -2.0)
	GameFeel.shake(3.0, 0.2)


## Where a ray from `from` (its middle by default) meets the world; `reach` past it if nothing does.
func _probe(enemy: Enemy, reach: Vector2, from := Vector2.INF) -> Vector2:
	if from == Vector2.INF:
		from = enemy.global_position
	var hit := enemy.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + reach, Combat.WORLD, [enemy.get_rid()]))
	return hit.position if not hit.is_empty() else from + reach


## `x`, kept clear of the walls on either side of it.
func _inside(enemy: Enemy, x: float) -> float:
	var left := _probe(enemy, Vector2(-2000, 0)).x + _half_width(enemy) + 2.0
	var right := _probe(enemy, Vector2(2000, 0)).x - _half_width(enemy) - 2.0
	return clampf(x, left, right)


func _half_width(enemy: Enemy) -> float:
	return ((enemy.get_node(^"Shape") as CollisionShape2D).shape as RectangleShape2D).size.x * enemy.scale.x / 2.0


func _half_height(enemy: Enemy) -> float:
	return ((enemy.get_node(^"Shape") as CollisionShape2D).shape as RectangleShape2D).size.y * enemy.scale.y / 2.0


## The strips of the Redites face left.
func _face(enemy: Enemy, x: float) -> void:
	(enemy.get_node(^"Sprite") as AnimatedSprite2D).flip_h = x > enemy.global_position.x


func _draw() -> void:
	if _chain_end != Vector2.INF:
		draw_line(Vector2.ZERO, to_local(_chain_end), Color(0.75, 0.75, 0.85), 1.5)
	if _vault_y != INF:
		draw_line(Vector2.ZERO, to_local(Vector2(global_position.x, _vault_y)), Spider.THREAD, 0.6)


func _on_died(_mercy: bool) -> void:
	var enemy := get_parent() as Enemy
	for hound in _hounds:  # his watch scatters: no Fêlure for them
		if is_instance_valid(hound) and not hound.is_dead():
			ImpactFx.spawn(hound.get_parent(), hound.global_position, data.tint, 16.0)
			hound.queue_free()
	for wall in _walls:
		if is_instance_valid(wall):
			wall.fall()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.arsenal.found.append(id)
		FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -36), player.arsenal.reward_gigan(false), Relic.GIGAN_COLOR, 10)
	var prize := Pickup.new()
	prize.kind = data.reward
	prize.id = "%s:%s" % [data.reward, id]
	prize.position = enemy.position + Vector2(0, -8)
	enemy.get_parent().add_child.call_deferred(prize)
	FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(0, -50), "%s est tombé" % data.name, Color(1.8, 1.5, 1.0), 12)
	GameFeel.shake(7.0, 0.4)
