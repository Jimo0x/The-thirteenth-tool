class_name Story
extends Control
## The opening story, told when a new game starts (and again from the settings): six slow
## tableaux over the town, the marsh and the castle at night. Confirm shows the whole line, then the next one; holding
## back skips everything.

signal finished

const TITLE := "res://scenes/title.tscn"
const TOWN := preload("res://assets/gothicvania/story/night_town.png")
const OLD_TOWN := preload("res://assets/gothicvania/story/old_town.png")
const NAVE := preload("res://assets/gothicvania/story/nave.png")
const CASTLE := preload("res://assets/gothicvania/castle/background.png")
## Where the bottom of each picture sits, just above the text.
const PICTURE_BOTTOM := 190.0
const LETTERS_PER_SECOND := 38.0
const SKIP_HOLD := 1.0
const FADE := 0.8
const INK := Color("#e9d9b8")
const BRONZE := Color(1.9, 1.3, 0.6)
## [text, picture, row of the picture set on PICTURE_BOTTOM, tint, bell glow (0 = no bell)].
const SLIDES := [
	["Sainte-Vesprée dormait sur sa falaise, au-dessus du marais. Dans son beffroi veillait la Veuve, la grande cloche que Bertrand Fondeur avait coulée avec sa fille, Ysolde, la sonneuse.", TOWN, 224, Color(1.35, 1.4, 1.5), 0.6],
	["On disait que le bronze de la Veuve cachait un métal volé : celui d'une relique qui exauce le vœu de qui la fait sonner.", NAVE, 180, Color(1.15, 0.9, 0.7), 1.0],
	["Un soir d'automne, le petit Aubin, le frère d'Ysolde, se noya dans le marais. Cette nuit-là, quelqu'un monta au beffroi et sonna la Veuve en refusant que la nuit finisse.", OLD_TOWN, 176, Color(0.6, 0.7, 1.0), 0.0],
	["La cloche entendit. Au douzième coup de minuit, la ville recommença la même soirée. Puis encore. Puis encore. Trois cents nuits ont passé.", CASTLE, 280, Color(0.55, 0.55, 0.75), 1.6],
	["Les habitants revivent ce soir sans le savoir. Usés par la répétition, ils sont devenus des Redites, réduits à un seul geste qu'ils répètent sans fin.", TOWN, 224, Color(1.5, 1.0, 1.0), 0.0],
	["Ysolde est la seule à se souvenir de chaque nuit. Elle croit savoir ce qu'il faut faire : monter au beffroi avant le douzième coup, et briser la cloche.", NAVE, 180, Color(0.9, 0.85, 1.1), 0.9],
]

## Where the story leads once told: the game on a new game, the title when replayed.
static var next_scene := TITLE

var slide := 0
var _shown := 0.0
var _hold := 0.0
var _time := 0.0
var _ending := false
var _backdrop: TextureRect
var _text: Label
var _canvas: Control
var _veil: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sky := ColorRect.new()
	sky.color = Color.BLACK
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	_backdrop = TextureRect.new()
	add_child(_backdrop)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_scene)
	add_child(_canvas)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CANVAS
	environment.environment.glow_enabled = true
	environment.environment.glow_intensity = 0.9
	environment.environment.glow_hdr_threshold = 1.0
	add_child(environment)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override(&"font_size", 12)
	_text.add_theme_color_override(&"font_color", INK)
	_text.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.02))
	_text.add_theme_constant_override(&"outline_size", 4)
	_text.add_theme_color_override(&"font_shadow_color", Color(0.45, 0.2, 0.08, 0.6))
	_text.add_theme_constant_override(&"shadow_offset_y", 1)
	_text.add_theme_constant_override(&"line_spacing", 0)
	_text.position = Vector2(26, 195)
	_text.size = Vector2(428, 64)
	add_child(_text)
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	Sound.music(&"story")
	_show(0)


func _show(index: int) -> void:
	slide = index
	_shown = 0.0
	_text.text = Lang.t(SLIDES[index][0])
	_text.visible_characters = 0
	var picture: Texture2D = SLIDES[index][1]
	_backdrop.texture = picture
	_backdrop.modulate = SLIDES[index][3]
	# Wide pictures start a third of the way in and drift right to left.
	_backdrop.position = Vector2(-maxf(0.0, picture.get_width() - 480.0) / 3.0, PICTURE_BOTTOM - SLIDES[index][2])
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 0.0, FADE)


func _process(delta: float) -> void:
	_time += delta
	_backdrop.position.x -= 3.0 * delta
	_canvas.queue_redraw()
	if _ending:
		return
	_shown += LETTERS_PER_SECOND * delta
	_text.visible_characters = int(_shown)
	_hold = _hold + delta if _back_held() else 0.0
	if _hold >= SKIP_HOLD:
		_finish()
		return
	if MenuInput.confirm():
		advance()


## Shows the whole line if it is still being written, otherwise moves on.
func advance() -> void:
	if _ending:
		return
	if _text.visible_characters < _text.text.length():
		_shown = _text.text.length()
		_text.visible_characters = _text.text.length()
		return
	Sound.play(&"menu_move", 0.0, -6.0)
	if slide + 1 >= SLIDES.size():
		_finish()
		return
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, FADE * 0.6)
	fade.tween_callback(_show.bind(slide + 1))


func skip() -> void:
	_finish()


func _back_held() -> bool:
	return Input.is_action_pressed(&"dash") or Input.is_action_pressed(&"ui_cancel") or Input.is_action_pressed(&"pause")


func _finish() -> void:
	if _ending:
		return
	_ending = true
	Sound.play(&"bell", 0.0)
	Sound.music(&"")
	finished.emit()
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, FADE)
	fade.tween_callback(func() -> void:
		if get_tree().current_scene == self:
			get_tree().change_scene_to_file(next_scene)
		next_scene = TITLE)


func _draw_scene() -> void:
	# Vignette bands top and bottom, like a frame around the tableau.
	_canvas.draw_rect(Rect2(0, 0, 480, 22), Color.BLACK)
	# The text sits on a solid band, faded in from the picture above and ruled in bronze.
	for i in 12:
		_canvas.draw_rect(Rect2(0, 178 + i, 480, 1), Color(0, 0, 0, 0.08 * (i + 1)))
	_canvas.draw_rect(Rect2(0, 190, 480, 80), Color(0.02, 0.015, 0.02, 0.97))
	var rule := Color(BRONZE * 0.6, 0.8)
	_canvas.draw_line(Vector2(60, 191), Vector2(420, 191), rule, 1.0)
	_canvas.draw_colored_polygon(PackedVector2Array([Vector2(240, 188), Vector2(243, 191), Vector2(240, 194), Vector2(237, 191)]), rule)
	for i in SLIDES.size():
		_canvas.draw_rect(Rect2(240 - SLIDES.size() * 4 + i * 8, 264, 4, 2), Color(INK, 0.8 if i == slide else 0.2))
	var glow: float = SLIDES[slide][4]
	if glow > 0.0:
		_draw_bell(Vector2(240, 92 + 2.0 * sin(_time * 1.4)), glow)
	var font := get_theme_default_font()
	if _hold > 0.0:
		var at := Vector2(452, 252)
		_canvas.draw_arc(at, 7.0, -PI / 2.0, -PI / 2.0 + TAU * _hold / SKIP_HOLD, 24, INK, 2.0)
		_canvas.draw_string(font, Vector2(300, 256), Lang.t("Passer"), HORIZONTAL_ALIGNMENT_RIGHT, 140, 11, INK)
	elif _text.visible_characters >= _text.text.length():
		var bob := Vector2(452, 258 + 1.5 * sin(_time * 4.0))
		_canvas.draw_colored_polygon(PackedVector2Array([bob + Vector2(-4, -2), bob + Vector2(4, -2), bob + Vector2(0, 2)]), Color(INK, 0.7))


## La Veuve: a bronze bell swinging a little, its rim lit from inside.
func _draw_bell(at: Vector2, glow: float) -> void:
	var swing := 0.12 * sin(_time * 1.1)
	var shape := PackedVector2Array()
	for point in [Vector2(-6, -40), Vector2(6, -40), Vector2(14, -30), Vector2(18, -6), Vector2(26, 18), Vector2(34, 26), Vector2(-34, 26), Vector2(-26, 18), Vector2(-18, -6), Vector2(-14, -30)]:
		shape.append(at + point.rotated(swing))
	_canvas.draw_line(at + Vector2(0, -70), at + Vector2(0, -40).rotated(swing), Color(0.3, 0.25, 0.2), 2.0)
	_canvas.draw_colored_polygon(shape, Color(0.16, 0.11, 0.08))
	_canvas.draw_polyline(shape + PackedVector2Array([shape[0]]), Color(BRONZE * glow, 1.0), 1.5)
	_canvas.draw_circle(at + Vector2(0, 30).rotated(swing), 5.0, Color(BRONZE * (glow * (0.8 + 0.2 * sin(_time * 3.0))), 1.0))
