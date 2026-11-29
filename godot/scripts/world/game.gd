class_name Game
extends Node

const START_ROOM := "res://scenes/rooms/gouffre.tscn"
const BOSS_CIRE := 5
## Walking into a room, no Redite stands on her (within ARRIVAL_CLEAR of where she comes in) and
## the others hold still for ARRIVAL_CALM before they notice her.
const ARRIVAL_CLEAR := 56.0
const ARRIVAL_CALM := 1.0
## Room to room: the fade to black, the moment held in the dark, the fade back.
const FADE_OUT := 0.25
const FADE_HOLD := 0.1
const FADE_IN := 0.35
## Around a Cierge votif, a townsperson or a house's door no Redite stands: those are havens.
const HAVEN_RADIUS := 160.0
## What a boss leaves behind besides its technique: the abilities that open the rest of the night.
const EPILOGUE := [
	{text = "Le dernier masque du Clown roule sur la piste. Dessous, pas de visage : une corde de cloche, nouée en collerette.", backdrop = &"hall", figure = &"", mood = Color(1.2, 0.8, 1.1)},
	{text = "Il n'a jamais été qu'un rôle. Celui que Sainte-Vesprée s'est donné pour ne pas pleurer : rejouer la nuit d'Aubin, et en rire, soir après soir.", backdrop = &"cemetery", figure = &"bell", mood = Color(0.8, 0.75, 1.1)},
	{text = "Les Redites, les bêtes, les boss : la ville jouait sa faute pour ne pas l'avouer. Et le premier rôle, celui de la sonneuse qui ne descend pas, c'était le sien.", backdrop = &"church", figure = &"ysolde", mood = Color(1.0, 0.85, 1.0)},
	{text = "Au premier rang, la lanterne d'Aubin brûle encore. Ysolde la prend. Elle est légère, comme une main d'enfant.", backdrop = &"swamp", figure = &"lantern", mood = Color(0.7, 0.75, 1.0)},
	{text = "« Le spectacle est fini, Aubin. On rentre. » Sur l'eau noire, pour la première fois, la barque revient avec deux passagers.", backdrop = &"swamp", figure = &"ysolde", mood = Color(1.3, 1.05, 0.9)},
]

var room: Room
## The room of the last lit Cierge votif, or "" before the first one.
var checkpoint_room := ""
## Rooms whose boss is down for good.
var bosses_down: Array[String] = []
## Rooms whose boss has already spoken: the next meetings skip the words, not the name.
var bosses_met: Array[String] = []
## Room path -> cells of the enemies killed there. They stay dead until Ysolde rests or dies.
var slain := {}
## Black over the whole screen while Ysolde goes from one room to the next (see travel).
var _black := ColorRect.new()
var _travelling := false

## The world is drawn at 480×270 in its own viewport, scaled up whole pixels at a time, so the
## pixel art stays crisp; the HUD, the Livre and the dialogues sit outside it, at full resolution.
@onready var world: SubViewport = $View/World
@onready var player: Player = $View/World/Player


func _ready() -> void:
	add_to_group(&"game")
	Settings.changed.connect(_apply_brightness)
	_apply_brightness()
	add_child(Book.new())
	var veil := CanvasLayer.new()
	veil.layer = 10
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.add_child(_black)
	add_child(veil)
	player.death_finished.connect(_respawn)
	var save := SaveGame.read()
	if save.is_empty():
		# A new game opens on Ysolde thrown from the top of the chasm.
		load_room(START_ROOM, &"sky")
		player.dropped_in = true
		return
	player.arsenal.load_dict(save.arsenal)
	bosses_down.assign(save.bosses_down)
	bosses_met.assign(save.bosses_met)
	checkpoint_room = save.room
	player.arsenal.rank = 1 + bosses_down.size()
	load_room(checkpoint_room, &"shrine")
	player.health.hp = player.health.max_hp


## Dying wakes Ysolde at the last Cierge votif (or the start of the room before she lit one),
## with every enemy back.
func _respawn() -> void:
	slain.clear()
	player.arsenal.refill_flask()
	if checkpoint_room == "":
		load_room(room.scene_file_path, &"start")
		player.respawn_at(room.spawn_position(&"start"))
		return
	load_room(checkpoint_room, &"shrine")
	player.respawn_at(player.global_position)


## The first time Ysolde enters a zone, its hour of Aubin's night is struck (see WorldMap.ZONES).
func _strike_the_hour(path: String) -> void:
	var zone: Dictionary = WorldMap.ZONES[WorldMap.zone_of(path)]
	var struck := "hour:%s" % zone.name
	if struck in player.arsenal.found:
		return
	player.arsenal.found.append(struck)
	ZoneCard.strike(self, zone)


## The night is drawn dark; the Luminosité setting lifts it for the screen at hand.
func _apply_brightness() -> void:
	var environment := ($View/World/WorldEnvironment as WorldEnvironment).environment
	environment.adjustment_enabled = true
	environment.adjustment_brightness = Settings.brightness_factor()


## Through a way out: the screen fades to black, the next room is laid, and it fades back in.
func travel(path: String, spawn: StringName) -> void:
	if _travelling:
		return
	_travelling = true
	player.set_physics_process(false)
	var fade := create_tween()
	fade.tween_property(_black, "color:a", 1.0, FADE_OUT)
	fade.tween_callback(func() -> void:
		load_room(path, spawn)
		player.set_physics_process(true))
	fade.tween_interval(FADE_HOLD)
	fade.tween_property(_black, "color:a", 0.0, FADE_IN)
	fade.tween_callback(func() -> void: _travelling = false)


func load_room(path: String, spawn: StringName) -> void:
	if room != null:
		world.remove_child(room)
		room.queue_free()
	room = load(path).instantiate()
	room.boss_down = path in bosses_down
	room.slain = slain.get_or_add(path, [])
	player.arsenal.visit(path)
	player.room = room
	world.add_child(room)
	world.move_child(room, 0)
	# A Cierge votif that has since been moved: she wakes at the room's start instead.
	player.global_position = room.spawn_position(spawn if room.has_spawn(spawn) or spawn != &"shrine" else &"start")
	player.set_camera_limits(room.bounds)
	Sound.music(room.music)
	player.snap_camera()
	_strike_the_hour(path)
	for shrine: Shrine in room.find_children("*", "Shrine", true, false):
		shrine.lit = path == checkpoint_room
		shrine.rested.connect(_on_rested)
	var havens: Array[Vector2] = []
	for haven in room.find_children("*", "Shrine", true, false) + room.find_children("*", "Townsfolk", true, false) + room.find_children("*", "Door", true, false):
		havens.append(haven.global_position)
	for redite: Enemy in room.find_children("*", "Enemy", true, false):
		if redite is Boss:
			continue
		var at := redite.global_position
		if at.distance_to(player.global_position) < ARRIVAL_CLEAR or havens.any(func(haven: Vector2) -> bool: return at.distance_to(haven) < HAVEN_RADIUS):
			redite.queue_free()
			continue
		redite.calm(ARRIVAL_CALM)
		redite.died.connect(_on_redite_down)
	for boss: Boss in room.find_children("*", "Boss", true, false):
		boss.defeated.connect(_on_boss_defeated.bind(boss))
		_meet(boss, path)
	# Doors are added by the room itself, so they have no owner: not only the owned exits.
	for exit in room.find_children("*", "RoomExit", true, false):
		exit.entered.connect(travel, CONNECT_DEFERRED)
		exit.ignore_until_left()


## Cut down, a Redite widens the Fêlure; delivered, it closes it a little.
func _on_redite_down(mercy: bool) -> void:
	if mercy:
		player.arsenal.deliver()
	else:
		player.arsenal.mark(Arsenal.FELURE_KILL)


func _on_rested() -> void:
	slain.clear()
	checkpoint_room = room.scene_file_path
	_save()


## The gates slam behind Ysolde; the boss and she hold still while the intro plays, then the
## fight begins.
func _meet(boss: Boss, path: String) -> void:
	Sound.play(&"slam", 0.0)
	GameFeel.shake(4.0, 0.3)
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.arsenal.see(boss.bestiary_id())
	Sound.music(&"")
	var intro := BossIntro.play(self, boss, path not in bosses_met)
	if path not in bosses_met:
		bosses_met.append(path)
	intro.finished.connect(func() -> void:
		if is_instance_valid(boss):
			boss.set_physics_process(true)
			Sound.music(boss.music_track())
		player.set_physics_process(true))
	boss.evolved.connect(func(_phase: int) -> void: Sound.music(boss.music_track()))


## A boss stays down even if Ysolde dies before reaching the next Cierge votif. It leaves Cire
## and teaches its technique.
func _on_boss_defeated(boss: Boss) -> void:
	bosses_down.append(room.scene_file_path)
	player.arsenal.found.append("boss:%s" % boss.bestiary_id())
	player.arsenal.rank = 1 + bosses_down.size()
	FloatingText.spawn(room, player.global_position + Vector2(0, -52), "Niveau %d" % player.arsenal.rank, Color(2.0, 1.7, 1.0), 12)
	Sound.music(room.music)
	player.arsenal.cire += BOSS_CIRE
	player.arsenal.mark(Arsenal.FELURE_BOSS)
	var said := "+%d Cire" % BOSS_CIRE
	for id: StringName in Techniques.ALL:
		if Techniques.ALL[id].boss == boss.bestiary_id():
			player.arsenal.learn_technique(id)
			said = "Technique apprise : %s — %s" % [Techniques.ALL[id].name, said]
	FloatingText.spawn(room, player.global_position + Vector2(0, -36), said, Color(2.0, 1.6, 0.9), 11)
	if BossRemains.PARTS.has(boss.bestiary_id()):
		BossRemains.lay(room, boss.bestiary_id(), room.to_local(boss.global_position), true, (boss.get_node(^"Sprite") as AnimatedSprite2D).flip_h)
	FloatingText.spawn(room, player.global_position + Vector2(0, -20), player.arsenal.reward_gigan(), Relic.GIGAN_COLOR, 10)
	_save()
	if boss is Clown:
		_tell_epilogue()


## Under the Clown's last mask, what the night was: told once he falls, then she plays on.
func _tell_epilogue() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	get_tree().paused = true
	Sound.music(&"story")
	var told := Cinematic.play(layer, EPILOGUE, "La treizième heure", "La nuit vue à %s" % Completion.label(player.arsenal))
	told.finished.connect(func() -> void:
		layer.queue_free()
		get_tree().paused = false
		Sound.music(room.music))


## The night is over (Ending): kept in the save, so the title can know it.
func end_night(ending: StringName) -> void:
	player.arsenal.found.append("ending:%s" % ending)
	_save()


func _save() -> void:
	SaveGame.write(checkpoint_room if checkpoint_room != "" else START_ROOM, player.arsenal, bosses_down, bosses_met)
