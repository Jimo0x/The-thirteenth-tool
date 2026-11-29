class_name Ferry
extends Door
## The ferryman's boat (glyph F), between the quay of the Ville basse and the far shore. He takes
## nobody across while the night lasts: once the Veuve has rung one of its endings, Up beside
## him rows Ysolde over the black water, told as a short Cinematic.

const SHORES := {
	&"ville_01": ["res://scenes/rooms/rive_01.tscn", &"ferry"],
	&"rive_01": ["res://scenes/rooms/ville_01.tscn", &"ferry"],
}
const CROSSING := [
	{text = "Le passeur ne dit rien. La barque glisse sur l'eau noire, sans un bruit de rame.", backdrop = &"swamp", figure = &"lantern", mood = Color(0.6, 0.65, 1.0)},
	{text = "Derrière elle, Sainte-Vesprée s'éteint, une fenêtre après l'autre. Devant, des lampions.", backdrop = &"swamp", figure = &"ysolde", mood = Color(1.1, 0.75, 1.0)},
]
const HULL := Color("#3a2a1e")
const CLOAK := Color(0.35, 0.3, 0.45)

var _ferryman := AnimatedSprite2D.new()


static func at(room_id: StringName) -> Ferry:
	var ferry := Ferry.new()
	if not SHORES.has(room_id):
		push_error("Ferry: no shore across from \"%s\". Add it to Ferry.SHORES." % room_id)
		return ferry
	ferry.target_room = SHORES[room_id][0]
	ferry.target_spawn = SHORES[room_id][1]
	return ferry


## The night is over once any ending has been told.
static func open(arsenal: Arsenal) -> bool:
	return arsenal.found.any(func(id: String) -> bool: return id.begins_with("ending:"))


func _ready() -> void:
	super()
	_prompt.text = Lang.t("Haut : le passeur")
	_ferryman.sprite_frames = SpriteSheet.build([{name = &"idle", texture = load(Townsfolk.FOLK + "oldman.png"), count = 8, fps = 4.0, loop = true}], Townsfolk.BODY_HEIGHT)
	_ferryman.centered = false
	_ferryman.offset = -Vector2(SpriteSheet.ANCHOR)
	_ferryman.position = Vector2(14, SIZE.y / 2.0 - 4.0)
	_ferryman.modulate = CLOAK
	_ferryman.flip_h = true
	_ferryman.play(&"idle")
	add_child(_ferryman)


func _draw() -> void:
	var waterline := SIZE.y / 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(-6, waterline - 6), Vector2(40, waterline - 6), Vector2(32, waterline), Vector2(2, waterline)]), HULL)
	draw_line(Vector2(36, waterline - 30), Vector2(26, waterline + 2), Color("#5a4630"), 1.5)  # the pole
	draw_circle(Vector2(36, waterline - 32), 2.5, Cinematic.LANTERN)


func _process(_delta: float) -> void:
	var player := get_overlapping_bodies().filter(func(body: Node2D) -> bool: return body is Player and not body.is_dead())
	_prompt.visible = not player.is_empty()
	if player.is_empty() or not Input.is_action_just_pressed(&"move_up") or get_tree().paused:
		return
	if not open(player[0].arsenal):
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -34), "« Pas tant que la nuit dure, sonneuse. »", Color(0.9, 0.85, 1.1), 10)
		return
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	get_tree().paused = true
	var crossing := Cinematic.play(layer, CROSSING, "L'Autre Rive" if target_room.contains("rive") else "Sainte-Vesprée", "")
	crossing.finished.connect(func() -> void:
		layer.queue_free()
		get_tree().paused = false
		entered.emit(target_room, target_spawn))
