class_name Cinematic
extends Control
## A told scene between letterbox bars: shot after shot, a backdrop of the night drifts slowly
## behind a figure (Ysolde, the Veuve, a lantern) while the line is read beneath; then a title
## card. Jump moves on once a shot has faded in. Runs while the tree is paused.

signal finished

const SHOT_TIME := 6.0
const FADE := 1.0
const BARS := 0.14
const DRIFT := 0.06
const INK := Color("#e9d9b8")
const GOLD := Color("#f0c987")
const LANTERN := Color(2.2, 1.5, 0.6)
const HERO_IDLE := preload("res://assets/gothicvania/hero/idle.png")
const HERO_FRAMES := 4

## [{text, backdrop (a Room biome), figure (&"ysolde", &"bell", &"lantern", &"folk:<who>" for
## one of Townsfolk.PEOPLE, &""), mood (Color)}]
var shots: Array = []
var title := ""
var subtitle := "Fin"
var _shot := 0
## Townsfolk strips by file, held here: a texture loaded inside _draw and dropped at its end is
## freed before the frame is drawn.
var _strips := {}
var _time := 0.0


static func play(parent: Node, shot_list: Array, card_title: String, card_subtitle := "Fin") -> Cinematic:
	var cinematic := Cinematic.new()
	cinematic.shots = shot_list
	cinematic.title = card_title
	cinematic.subtitle = card_subtitle
	cinematic.set_anchors_preset(Control.PRESET_FULL_RECT)
	cinematic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinematic.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(cinematic)
	return cinematic


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var skip := Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept")
	if _time < SHOT_TIME and not (skip and _time > FADE):
		return
	_time = 0.0
	_shot += 1
	if _shot <= shots.size():  # the last step, past the shots, is the title card
		Sound.play(&"bell", 0.0, -10.0)
		return
	set_process(false)
	finished.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var alpha := clampf(minf(_time / FADE, (SHOT_TIME - _time) / FADE), 0.0, 1.0)
	if _shot >= shots.size():
		draw_string(Fonts.TITLE, Vector2(0, size.y / 2.0 - 4.0), Lang.t(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(GOLD, alpha))
		draw_string(get_theme_default_font(), Vector2(0, size.y / 2.0 + 18.0), Lang.t(subtitle), HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(INK, alpha))
		return
	var shot: Dictionary = shots[_shot]
	var progress := _time / SHOT_TIME
	_draw_backdrop(shot.backdrop, shot.mood, progress, alpha)
	_draw_figure(shot.figure, progress, alpha)
	var bar := size.y * BARS
	draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
	draw_rect(Rect2(0, size.y - bar * 1.6, size.x, bar * 1.6), Color.BLACK)
	var font := get_theme_default_font()
	var width := size.x * 0.8
	draw_multiline_string(font, Vector2((size.x - width) / 2.0, size.y - bar * 1.6 + 16.0), Lang.t(shot.text), HORIZONTAL_ALIGNMENT_CENTER, width, 11, -1, Color(INK, alpha))


## The biome's layers, far to near, scaled to fill the screen and drifting at their own pace.
func _draw_backdrop(biome: StringName, mood: Color, progress: float, alpha: float) -> void:
	var look: Dictionary = Room.BIOMES[biome]
	draw_rect(Rect2(Vector2.ZERO, size), Color(look.sky * mood, alpha))
	for layer: Array in look.layers:
		var texture: Texture2D = layer[0]
		var zoom := size.y / texture.get_height() * (1.0 + DRIFT * progress)
		var width := texture.get_width() * zoom
		var shift := -fmod(progress * size.x * (0.1 + layer[1]), width)
		var x := shift
		while x < size.x:
			draw_texture_rect(texture, Rect2(x, size.y - texture.get_height() * zoom, width, texture.get_height() * zoom), false, Color(layer[3] * mood, alpha))
			x += width


func _draw_figure(figure: StringName, progress: float, alpha: float) -> void:
	var ground := Vector2(size.x * 0.5, size.y * (1.0 - BARS * 1.6))
	if String(figure).begins_with("folk:"):
		_draw_townsperson(StringName(String(figure).trim_prefix("folk:")), ground, alpha)
		return
	match figure:
		&"ysolde":
			var frame_width := HERO_IDLE.get_width() / HERO_FRAMES
			var frame := int(Time.get_ticks_msec() / 160.0) % HERO_FRAMES
			var scale := 2.0
			var box := Rect2(ground - Vector2(frame_width * scale / 2.0, HERO_IDLE.get_height() * scale), Vector2(frame_width, HERO_IDLE.get_height()) * scale)
			draw_texture_rect_region(HERO_IDLE, box, Rect2(frame * frame_width, 0, frame_width, HERO_IDLE.get_height()), Color(1, 1, 1, alpha))
		&"bell":
			Veuve.draw_bell(self, Vector2(size.x * 0.5, size.y * BARS + 10.0), 40.0, progress * SHOT_TIME)
		&"lantern":
			var at := ground + Vector2(size.x * (0.15 - 0.1 * progress), -30.0 + sin(progress * 9.0) * 3.0)
			for ring in 4:
				draw_circle(at, 3.0 + ring * 5.0, Color(LANTERN, alpha * (0.5 - ring * 0.11)))


## A lucid townsperson standing at `ground`, in their idle strip, twice their size.
func _draw_townsperson(who: StringName, ground: Vector2, alpha: float) -> void:
	var person: Dictionary = Townsfolk.PEOPLE[who]
	var strip: Texture2D = _strips.get_or_add(person.strip, load(Townsfolk.FOLK + person.strip))
	var frame_width: float = strip.get_width() / person.frames
	var frame := int(Time.get_ticks_msec() / 180.0) % int(person.frames)
	var box := Rect2(ground - Vector2(frame_width, strip.get_height() * 2.0), Vector2(frame_width, strip.get_height()) * 2.0)
	draw_texture_rect_region(strip, box, Rect2(frame * frame_width, 0, frame_width, strip.get_height()), Color(1, 1, 1, alpha))
