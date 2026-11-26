class_name Title
extends Control
## The title screen: the castle at midnight, the name of the game, and the menu (play,
## settings, credits, quit). The menu colour is the one picked in the settings.

signal play_requested

const GAME := "res://scenes/game.tscn"
const STORY := "res://scenes/story.tscn"
const BACKDROP := preload("res://assets/gothicvania/castle/background.png")
const NAME := "THE THIRTEENTH TOLL"
const SUBTITLE := "Le Treizième Coup"
const TITLE_SIZE := 30
const ITEM_SIZE := 12
const ROW := 18.0
const MENU_TOP := 150.0
const INK := Color("#e9d9b8")
const DIM := Color("#7d7262")
const PAN_SPEED := 6.0
const FADE := 0.6
const MAIN := ["Jouer", "Paramètres", "Crédits", "Quitter"]
const SETTINGS := ["Musique", "Effets", "Couleur du menu", "Plein écran", "Revoir l'introduction", "Retour"]
const CREDITS := [
	"Une histoire de cloche, de deuil et de minuit.",
	"",
	"Graphismes : Gothicvania, Ansimuz (CC0)",
	"Musiques : qubodup, yd, sirolf2009, madameberry (CC0)",
	"Sons : rubberduck, artisticdude (CC0)",
	"Police : Pixelify Sans (SIL OFL)",
	"",
	"Fait avec Godot.",
]

var page := &"main"
var cursor := 0
var _time := 0.0
var _leaving := false
var _backdrop: TextureRect
var _title: Label
var _subtitle: Label
var _menu: Control
var _veil: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	Sound.music(&"title")
	Settings.changed.connect(_menu.queue_redraw)
	_veil.color.a = 1.0
	create_tween().tween_property(_veil, "color:a", 0.0, 1.2)


func _build() -> void:
	var sky := ColorRect.new()
	sky.color = Color("#07090d")
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	_backdrop = TextureRect.new()
	_backdrop.texture = BACKDROP
	_backdrop.modulate = Color(0.32, 0.36, 0.48)
	_backdrop.position = Vector2(0, -20)
	add_child(_backdrop)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _vignette()
	add_child(shade)
	add_child(_embers())
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CANVAS
	environment.environment.glow_enabled = true
	environment.environment.glow_intensity = 0.8
	environment.environment.glow_bloom = 0.05
	environment.environment.glow_hdr_threshold = 1.0
	environment.environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	add_child(environment)
	_title = _label(NAME, TITLE_SIZE, Vector2(0, 48))
	_subtitle = _label(SUBTITLE, 12, Vector2(0, 88))
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.draw.connect(_draw_menu)
	add_child(_menu)
	_veil = ColorRect.new()
	_veil.color = Color.BLACK
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)


func _label(text: String, font_size: int, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.position = at
	label.size = Vector2(480, font_size + 8)
	add_child(label)
	return label


func _vignette() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 d = (UV - 0.5) * vec2(1.6, 1.0);\n\tCOLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.25, 0.85, length(d)) * 0.9);\n}\n"
	return material


func _embers() -> CPUParticles2D:
	var embers := CPUParticles2D.new()
	embers.position = Vector2(240, 290)
	embers.amount = 40
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(260, 4)
	embers.direction = Vector2.UP
	embers.spread = 25.0
	embers.gravity = Vector2(4, -6)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 30.0
	embers.color = Color(2.0, 0.9, 0.4, 0.8)
	embers.color_ramp = Gradient.new()
	embers.color_ramp.set_color(0, Color(1, 1, 1, 0))
	embers.color_ramp.add_point(0.2, Color.WHITE)
	embers.color_ramp.set_color(embers.color_ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	embers.material = Combat.additive()
	return embers


func _process(delta: float) -> void:
	_time += delta
	# The far wall drifts slowly from side to side, the title breathes in the menu colour.
	var span := BACKDROP.get_width() - 480.0
	_backdrop.position.x = -span * (0.5 + 0.5 * sin(_time * PAN_SPEED / span))
	var accent := Settings.accent_color()
	_title.modulate = accent.lerp(Color.WHITE, 0.3) * (1.35 + 0.15 * sin(_time * 1.3))
	_subtitle.modulate = Color(INK, 0.75)
	_menu.queue_redraw()
	if _leaving:
		return
	var rows := _rows().size()
	if MenuInput.down():
		_move(1, rows)
	elif MenuInput.up():
		_move(-1, rows)
	elif MenuInput.sideways() != 0 and page == &"settings":
		_adjust(MenuInput.sideways())
	elif MenuInput.confirm():
		_choose()
	elif MenuInput.back() and page != &"main":
		_open(&"main")


func _gui_input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var row := floori((event.position.y - _menu_top() + ROW * 0.7) / ROW)
		if row < 0 or row >= _rows().size():
			return
		if row != cursor:
			cursor = row
			Sound.play(&"menu_move", 0.05, -6.0)
		if event is InputEventMouseButton:
			_choose()


func _rows() -> Array:
	match page:
		&"settings":
			return SETTINGS
		&"credits":
			return ["Retour"]
	return MAIN


func _move(step: int, rows: int) -> void:
	cursor = (cursor + step + rows) % rows
	Sound.play(&"menu_move", 0.05, -6.0)


func _open(next: StringName) -> void:
	page = next
	cursor = 0
	Sound.play(&"menu_move", 0.0, -4.0)


func _choose() -> void:
	match [page, cursor]:
		[&"main", 0]:
			_play()
		[&"main", 1]:
			_open(&"settings")
		[&"main", 2]:
			_open(&"credits")
		[&"main", 3]:
			get_tree().quit()
		[&"settings", 4]:
			Settings.story_seen = false
			Settings.save()
			_play()
		[&"settings", 5], [&"credits", 0]:
			_open(&"main")
		[&"settings", _]:
			_adjust(1)


func _adjust(step: int) -> void:
	match cursor:
		0:
			Settings.music_volume = clampi(Settings.music_volume + step, 0, Settings.VOLUME_STEPS)
		1:
			Settings.sfx_volume = clampi(Settings.sfx_volume + step, 0, Settings.VOLUME_STEPS)
		2:
			Settings.accent = (Settings.accent + step + Settings.ACCENTS.size()) % Settings.ACCENTS.size()
		3:
			Settings.fullscreen = not Settings.fullscreen
		_:
			return
	Settings.save()
	Sound.play(&"menu_move", 0.0, -4.0)


## Rings the bell, fades out, then the story (first time) or the game.
func _play() -> void:
	_leaving = true
	Sound.play(&"bell", 0.0)
	Sound.music(&"")
	play_requested.emit()
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, FADE)
	fade.tween_callback(func() -> void:
		if get_tree().current_scene == self:
			get_tree().change_scene_to_file(GAME if Settings.story_seen else STORY))


func _draw_menu() -> void:
	var font := get_theme_default_font()
	var accent := Settings.accent_color()
	if page == &"credits":
		for i in CREDITS.size():
			_menu.draw_string(font, Vector2(0, 118 + i * 13), CREDITS[i], HORIZONTAL_ALIGNMENT_CENTER, 480, 10, INK)
	var rows := _rows()
	var top := _menu_top()
	for i in rows.size():
		var selected := i == cursor
		var text: String = rows[i] + _value(i)
		var y := top + i * ROW
		var color := accent.lerp(Color.WHITE, 0.25) * 1.3 if selected else DIM
		_menu.draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 480, ITEM_SIZE, 4, Color.BLACK)
		_menu.draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 480, ITEM_SIZE, color)
		if selected:
			var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ITEM_SIZE).x / 2.0 + 12.0
			var sway := 2.0 * sin(_time * 4.0)
			for side in [-1.0, 1.0]:
				var at := Vector2(240.0 + side * (half + sway), y - 4.0)
				_menu.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 0), at + Vector2(0, 4), at + Vector2(-3, 0)]), accent * 1.4)
				_menu.draw_line(at + Vector2(side * 5.0, 0), at + Vector2(side * 18.0, 0), Color(accent, 0.6), 1.0)


## Baseline of the first row: settings start higher (more rows), credits lower (text above).
func _menu_top() -> float:
	match page:
		&"settings":
			return MENU_TOP - 24.0
		&"credits":
			return MENU_TOP + 110.0
	return MENU_TOP


func _value(row: int) -> String:
	if page != &"settings":
		return ""
	match row:
		0:
			return "   < %s >" % _gauge(Settings.music_volume)
		1:
			return "   < %s >" % _gauge(Settings.sfx_volume)
		2:
			return "   < %s >" % Settings.accent_name()
		3:
			return "   %s" % ("Oui" if Settings.fullscreen else "Non")
	return ""


func _gauge(volume: int) -> String:
	return "|".repeat(volume) + ".".repeat(Settings.VOLUME_STEPS - volume)
