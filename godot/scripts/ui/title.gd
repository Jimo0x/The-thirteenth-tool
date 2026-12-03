class_name Title
extends Control
## The title screen: the castle at midnight, the name of the game, and the menu (play,
## settings, controls, credits, quit). The menu colour is the one picked in the settings.

signal play_requested

const GAME := "res://scenes/game.tscn"
const STORY := "res://scenes/story.tscn"
const BACKDROP := preload("res://assets/gothicvania/castle/background.png")
const NAME := "The Thirteenth Toll"
const SUBTITLE := "Le Treizième Coup"
const TITLE_SIZE := 46
const INK := Color("#e9d9b8")
const DIM := Color("#9a8c76")
const BRONZE := Color("#c9934a")
const PAN_SPEED := 6.0
const FADE := 0.6
const MAIN := ["Jouer", "Paramètres", "Crédits", "Quitter"]
const MAIN_WITH_SAVE := ["Continuer", "Nouvelle partie", "Paramètres", "Crédits", "Quitter"]
const SETTINGS := ["Musique", "Effets", "Couleur du menu", "Taille de la fenêtre", "Mise à l'échelle", "Plein écran", "Vie des boss", "Luminosité", "Langue", "Vitesse du jeu", "Aide à la visée", "Taille des dialogues", "Commandes", "Revoir l'introduction", "Retour"]
## Baseline of the first row, row height and text size of each page.
const LAYOUTS := {
	&"main": [146.0, 20.0, 13],
	&"settings": [90.0, 11.0, 10],
	&"controls": [40.0, 13.0, 11],
	&"credits": [260.0, 18.0, 11],
}
const CREDITS := [
	"Une histoire de cloche, de deuil et de minuit.",
	"",
	"Graphismes : Gothicvania, Ansimuz (CC0)",
	"Mini-boss : Balmer, Redshrike, Emcee Flesher (CC-BY, OpenGameArt.org)",
	"Musiques : qubodup, yd, sirolf2009, madameberry, nene,",
	"Juhani Junkala, Emma_MA, CleytonKauffman, XCVG (CC0)",
	"Sons : rubberduck, artisticdude (CC0)",
	"Polices : Alegreya, Pirata One (SIL OFL)",
	"",
	"Fait avec Godot.",
]

var page := &"main"
var cursor := 0
var _time := 0.0
var _leaving := false
## Set while the controls page waits for the key or button to bind.
var _waiting := false
## Set after a first press on "Nouvelle partie" while a save exists: the second one erases it.
var _erase_armed := false
var _backdrop: TextureRect
var _title: Label
var _subtitle: Label
var _menu: Control
var _veil: ColorRect
var _dial: Control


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
	_backdrop.modulate = Color(0.48, 0.54, 0.7)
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
	_dial = Control.new()
	_dial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	add_child(_dial)
	_title = _label(NAME, TITLE_SIZE, Vector2(0, 34))
	_title.add_theme_font_override(&"font", Fonts.TITLE)
	_title.material = _gilding()
	_subtitle = _label(SUBTITLE, 12, Vector2(0, 86))
	add_child(_ysolde())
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
	label.text = Lang.t(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.03))
	label.add_theme_constant_override(&"outline_size", 6 if font_size > 20 else 4)
	label.add_theme_color_override(&"font_shadow_color", Color(0.45, 0.25, 0.08, 0.9))
	label.add_theme_constant_override(&"shadow_offset_y", 3 if font_size > 20 else 1)
	label.position = at
	label.size = Vector2(480, font_size + 8)
	add_child(label)
	return label


## Ysolde keeps watch by the menu, in the moonlight, cape stirring.
func _ysolde() -> AnimatedSprite2D:
	var ysolde := AnimatedSprite2D.new()
	ysolde.sprite_frames = SpriteSheet.build([Player.ANIMS[0]], Player.BODY_SIZE.y)
	ysolde.centered = false
	ysolde.offset = -Vector2(SpriteSheet.ANCHOR)
	ysolde.position = Vector2(408, 236)
	ysolde.scale = Vector2(2, 2)
	ysolde.flip_h = true
	ysolde.modulate = Color(0.78, 0.82, 1.0)
	ysolde.play(&"idle")
	return ysolde


## Gilt lettering: pale gold at the top of the letters, deep bronze at their foot, and a glint
## sweeping across now and then.
func _gilding() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """shader_type canvas_item;
uniform float time = 0.0;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float t = clamp((local.y - 10.0) / 40.0, 0.0, 1.0);
	vec3 gold = mix(vec3(1.25, 1.1, 0.78), vec3(0.72, 0.38, 0.14), t);
	float sweep = fract(time * 0.12) * 900.0 - 200.0;
	float glint = smoothstep(26.0, 0.0, abs(local.x - sweep - local.y * 0.6)) * 0.7;
	COLOR = vec4(COLOR.rgb * (gold + glint), COLOR.a);
}
"""
	return material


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
	_title.modulate = accent.lerp(Color.WHITE, 0.85) * (1.05 + 0.06 * sin(_time * 1.3))
	(_title.material as ShaderMaterial).set_shader_parameter(&"time", _time)
	_dial.visible = page == &"main" or page == &"credits"
	_dial.queue_redraw()
	_subtitle.modulate = Color(INK, 0.75)
	_title.visible = page != &"controls"
	_subtitle.visible = page == &"main" or page == &"credits"
	_menu.queue_redraw()
	if _leaving or _waiting:
		return
	var rows := _rows().size()
	if MenuInput.down():
		_move(1, rows)
	elif MenuInput.up():
		_move(-1, rows)
	elif MenuInput.sideways() != 0 and page == &"settings" and cursor <= SETTINGS.find("Taille des dialogues"):
		_adjust(MenuInput.sideways())
	elif MenuInput.confirm():
		_choose()
	elif MenuInput.back() and page == &"controls":
		_open(&"settings", "Commandes")
	elif MenuInput.back() and page == &"settings":
		_open(&"main", "Paramètres")
	elif MenuInput.back() and page == &"credits":
		_open(&"main", "Crédits")


## The next key or gamepad button after choosing an action is its new binding.
func _input(event: InputEvent) -> void:
	if not _waiting or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	Settings.rebind(Settings.REBINDABLE[cursor][0], event)
	Settings.save()
	_waiting = false
	Sound.play(&"menu_move", 0.0, -4.0)


func _gui_input(event: InputEvent) -> void:
	if _leaving or _waiting:
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		var row_height: float = LAYOUTS[page][1]
		var row := floori((event.position.y - LAYOUTS[page][0] + row_height * 0.7) / row_height)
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
		&"controls":
			return Settings.REBINDABLE.map(func(pair: Array) -> String: return pair[1]) + ["Réinitialiser", "Retour"]
		&"credits":
			return ["Retour"]
	return MAIN_WITH_SAVE if SaveGame.exists() else MAIN


func _move(step: int, rows: int) -> void:
	cursor = (cursor + step + rows) % rows
	_erase_armed = false
	Sound.play(&"menu_move", 0.05, -6.0)


## `row` names the row to land on (the one the player came from), or the first one.
func _open(next: StringName, row := "") -> void:
	page = next
	cursor = maxi(0, _rows().find(row))
	_erase_armed = false
	Sound.play(&"menu_move", 0.0, -4.0)


func _choose() -> void:
	var row: String = _rows()[cursor]
	if page == &"main":
		match row:
			"Jouer", "Continuer":
				_play(not SaveGame.exists())
			"Nouvelle partie" when not _erase_armed:
				_erase_armed = true
				Sound.play(&"menu_move", 0.0, -4.0)
			"Nouvelle partie":
				SaveGame.erase()
				_play(true)
			"Paramètres":
				_open(&"settings")
			"Crédits":
				_open(&"credits")
			"Quitter":
				get_tree().quit()
		return
	match [page, cursor]:
		[&"settings", 12]:
			_open(&"controls")
		[&"settings", 13]:
			_leave_to(STORY)
		[&"settings", 14]:
			_open(&"main", "Paramètres")
		[&"credits", 0]:
			_open(&"main", "Crédits")
		[&"settings", _]:
			_adjust(1)
		[&"controls", var action] when action < Settings.REBINDABLE.size():
			_waiting = true
			Sound.play(&"menu_move", 0.0, -4.0)
		[&"controls", var action] when action == Settings.REBINDABLE.size():
			Settings.reset_bindings()
			Settings.save()
			Sound.play(&"menu_move", 0.0, -4.0)
		[&"controls", _]:
			_open(&"settings", "Commandes")


func _adjust(step: int) -> void:
	match cursor:
		0:
			Settings.music_volume = clampi(Settings.music_volume + step, 0, Settings.VOLUME_STEPS)
		1:
			Settings.sfx_volume = clampi(Settings.sfx_volume + step, 0, Settings.VOLUME_STEPS)
		2:
			Settings.accent = (Settings.accent + step + Settings.ACCENTS.size()) % Settings.ACCENTS.size()
		3:
			var choices := Settings.max_scale() + 1  # 0 is "Auto"
			Settings.window_scale = (Settings.window_scale + step + choices) % choices
		4:
			Settings.pixel_perfect = not Settings.pixel_perfect
		5:
			Settings.fullscreen = not Settings.fullscreen
		6:
			Settings.boss_health_bar = not Settings.boss_health_bar
		7:
			Settings.brightness = clampi(Settings.brightness + step, 0, Settings.BRIGHTNESS.size() - 1)
		8:
			Settings.language = (Settings.language + step + Lang.LANGUAGES.size()) % Lang.LANGUAGES.size()
		9:
			Settings.game_speed = clampi(Settings.game_speed - step, 0, Settings.GAME_SPEEDS.size() - 1)
		10:
			Settings.aim_assist = not Settings.aim_assist
		11:
			Settings.dialogue_size = clampi(Settings.dialogue_size + step, 0, Settings.DIALOGUE_SIZES.size() - 1)
		_:
			return
	Settings.save()
	Sound.play(&"menu_move", 0.0, -4.0)


## Rings the bell, fades out, then the game; a new game is told the story first.
func _play(new_game: bool) -> void:
	_leaving = true
	Sound.play(&"bell", 0.0)
	Sound.music(&"")
	play_requested.emit()
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, FADE)
	fade.tween_callback(func() -> void:
		if get_tree().current_scene == self:
			Story.next_scene = GAME
			get_tree().change_scene_to_file(STORY if new_game else GAME))


func _leave_to(scene: String) -> void:
	_leaving = true
	Sound.music(&"")
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, FADE)
	fade.tween_callback(func() -> void:
		if get_tree().current_scene == self:
			get_tree().change_scene_to_file(scene))


func _draw_menu() -> void:
	var font := get_theme_default_font()
	var accent := Settings.accent_color()
	_draw_moonlight()
	_draw_fog()
	_draw_ledge()
	_draw_frame()
	if page == &"main":
		_draw_ornament(Vector2(240, 108), accent)
		_draw_arch_panel(Rect2(158, LAYOUTS[page][0] - 20, 164, _rows().size() * LAYOUTS[page][1] + 14))
	if page != &"controls":
		var keys := "%s : choisir   ·   %s : retour" % [ControllerGlyphs.label(&"jump", InputDevice.family), ControllerGlyphs.label(&"dash", InputDevice.family)]
		_menu.draw_string(font, Vector2(0, 254), Lang.t(keys), HORIZONTAL_ALIGNMENT_CENTER, 480, 9, Color(DIM, 0.8))
	if page == &"credits":
		for i in CREDITS.size():
			_menu.draw_string(font, Vector2(0, 118 + i * 13), Lang.t(CREDITS[i]), HORIZONTAL_ALIGNMENT_CENTER, 480, 11, INK)
	if page == &"controls":
		_menu.draw_string(font, Vector2(0, 24), Lang.t("Commandes"), HORIZONTAL_ALIGNMENT_CENTER, 480, 22, accent * 1.3)
		var hint := "Appuie sur la touche ou le bouton voulu…" if _waiting else "Choisis une action, puis appuie sur sa nouvelle touche."
		_menu.draw_string(font, Vector2(0, 258), Lang.t(hint), HORIZONTAL_ALIGNMENT_CENTER, 480, 11, INK if _waiting else DIM)
	var rows := _rows()
	var top: float = LAYOUTS[page][0]
	var row_height: float = LAYOUTS[page][1]
	var font_size: int = LAYOUTS[page][2]
	for i in rows.size():
		var selected := i == cursor
		var text := Lang.t(rows[i]) + Lang.t(_value(i))
		var y := top + i * row_height
		var color := Color("#f3e2b8").lerp(accent, 0.25) * 1.15 if selected else DIM
		if selected:  # warm light behind the chosen row, fading out at both ends
			var band := Rect2(162, y - font_size + 1, 156, minf(font_size + 6, row_height - 1))
			for k in 12:
				var strip := Rect2(band.position.x + band.size.x * k / 12.0, band.position.y, band.size.x / 12.0 + 0.5, band.size.y)
				_menu.draw_rect(strip, Color(0.55, 0.25, 0.08, 0.32 * sin(PI * (k + 0.5) / 12.0)))
			for edge in [band.position.y, band.end.y]:
				_menu.draw_line(Vector2(band.position.x + 18, edge), Vector2(band.end.x - 18, edge), Color(BRONZE, 0.55), 0.5)
		_menu.draw_string_outline(font, Vector2(0, y), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, 480, font_size, 4, Color.BLACK)
		_menu.draw_string(font, Vector2(0, y), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, 480, font_size, color)
		if selected:
			var half := font.get_string_size(Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0 + 12.0
			var sway := 2.0 * sin(_time * 4.0)
			for side in [-1.0, 1.0]:
				_draw_candle(Vector2(240.0 + side * (half + 2.0 + sway * 0.5), y + 1.0))


## A small votive candle: wax, a wick, a flame that flickers.
func _draw_candle(foot: Vector2) -> void:
	_menu.draw_rect(Rect2(foot + Vector2(-1.5, -6), Vector2(3, 6)), Color("#e8d8b0"))
	_menu.draw_rect(Rect2(foot + Vector2(-1.5, -6), Vector2(1, 6)), Color("#fff4dc"))
	var flicker := 0.8 + 0.2 * sin(_time * 17.0 + foot.x)
	var tip := foot + Vector2(0.4 * sin(_time * 9.0 + foot.x), -10.5 - flicker)
	_menu.draw_circle(foot + Vector2(0, -8), 4.0 * flicker, Color(1.0, 0.6, 0.2, 0.18))
	_menu.draw_colored_polygon(PackedVector2Array([tip, foot + Vector2(1.4, -7.5), foot + Vector2(0, -6.6), foot + Vector2(-1.4, -7.5)]), Color(2.2, 1.4, 0.5))
	_menu.draw_circle(foot + Vector2(0, -7.6), 0.7, Color(2.4, 2.2, 1.6))


## A window for the menu to sit in: a low pointed arch on two jambs (the bell ornament hangs at
## its crown), a double bronze came, dark glass.
func _draw_arch_panel(panel: Rect2) -> void:
	var outline := _lancet(panel)
	_menu.draw_colored_polygon(outline, Color(0.02, 0.015, 0.03, 0.72))
	_menu.draw_polyline(outline + PackedVector2Array([outline[0]]), Color(BRONZE, 0.7), 1.0)
	var inner := _lancet(panel.grow(-3.0))
	_menu.draw_polyline(inner + PackedVector2Array([inner[0]]), Color(BRONZE, 0.3), 0.5)
	for corner in [panel.end, Vector2(panel.position.x, panel.end.y)]:
		_menu.draw_colored_polygon(Hud.diamond(corner, 3.0), Color(0.03, 0.02, 0.03))
		_menu.draw_colored_polygon(Hud.diamond(corner, 2.0), BRONZE)


## The outline of a low pointed arch standing on `rect`'s sides, its point a tenth of its width above.
func _lancet(rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(rect.position.x, rect.end.y), rect.position])
	var rise := rect.size.x * 0.1
	for k in range(1, 12):
		var t := k / 12.0
		var x := lerpf(rect.position.x, rect.end.x, t)
		var from_side := minf(t, 1.0 - t) * 2.0
		points.append(Vector2(x, rect.position.y - rise * sqrt(from_side * (2.0 - from_side))))
	points.append(Vector2(rect.end.x, rect.position.y))
	points.append(rect.end)
	return points


## Low mist drifting along the foot of the screen.
func _draw_fog() -> void:
	for i in 9:
		var x := fmod(i * 71.0 + _time * (4.0 + i % 3), 600.0) - 60.0
		var y := 246.0 + (i % 3) * 8.0
		for k in 4:
			_menu.draw_circle(Vector2(x + k * 14.0, y + sin(_time * 0.5 + i + k) * 2.0), 16.0 - k * 2.0, Color(0.6, 0.65, 0.8, 0.014))


## Behind the name, the face of the town clock: twelve hours in roman figures, and a thirteenth
## mark beside the twelfth, the one that does not exist, glowing red.
func _draw_dial() -> void:
	var centre := Vector2(240, 60)
	var radius := 74.0
	var dim := Color(BRONZE, 0.16)
	_dial.draw_arc(centre, radius, 0.0, TAU, 96, dim, 1.0)
	_dial.draw_arc(centre, radius - 4.0, 0.0, TAU, 96, Color(BRONZE, 0.09), 0.5)
	var numerals := ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for hour in 12:
		var angle := -PI / 2.0 + hour * TAU / 12.0
		var tick := centre + Vector2.from_angle(angle) * (radius - 2.0)
		_dial.draw_line(tick, centre + Vector2.from_angle(angle) * (radius + 3.0), Color(BRONZE, 0.3), 1.0)
		var at := centre + Vector2.from_angle(angle) * (radius - 12.0)
		_dial.draw_string(get_theme_default_font(), at + Vector2(-12, 3), Lang.t(numerals[hour]), HORIZONTAL_ALIGNMENT_CENTER, 24, 8, Color(BRONZE, 0.14))
	var thirteenth := -PI / 2.0 - TAU / 48.0
	var pulse := 0.5 + 0.5 * sin(_time * 1.8)
	var mark := centre + Vector2.from_angle(thirteenth) * (radius + 0.5)
	_dial.draw_line(centre + Vector2.from_angle(thirteenth) * (radius - 3.0), centre + Vector2.from_angle(thirteenth) * (radius + 5.0), Color(2.0, 0.4, 0.25, 0.5 + 0.4 * pulse), 1.5)
	_dial.draw_circle(mark, 3.0 + pulse * 2.0, Color(1.0, 0.2, 0.1, 0.12 + 0.1 * pulse))


## The broken parapet Ysolde stands on, lit along its top by the moon.
func _draw_ledge() -> void:
	var top := Rect2(364, 236, 88, 6)
	_menu.draw_rect(top.grow(1.0), Color(0.02, 0.015, 0.03))
	_menu.draw_rect(top, Color(0.2, 0.2, 0.27))
	_menu.draw_line(top.position, Vector2(top.end.x, top.position.y), Color(0.6, 0.66, 0.85, 0.8), 1.0)
	_menu.draw_rect(Rect2(372, 242, 72, 28), Color(0.06, 0.06, 0.09))
	for i in 3:
		_menu.draw_line(Vector2(372, 250 + i * 8), Vector2(444, 250 + i * 8), Color(0.02, 0.015, 0.03), 1.0)


## Pale shafts of moonlight slanting through the high windows, slowly breathing.
func _draw_moonlight() -> void:
	for i in 3:
		var x := 70.0 + i * 140.0
		var strength := 0.05 + 0.025 * sin(_time * 0.6 + i * 2.0)
		_menu.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 26, 0), Vector2(x + 96, 270), Vector2(x + 40, 270)]), Color(0.7, 0.8, 1.0, strength))


## A thin double bronze frame round the screen, diamonds at the corners.
func _draw_frame() -> void:
	for inset in [7.0, 10.0]:
		_menu.draw_rect(Rect2(inset, inset, 480 - inset * 2, 270 - inset * 2), Color(BRONZE, 0.35 if inset > 8.0 else 0.6), false, 1.0)
	for corner in [Vector2(8.5, 8.5), Vector2(471.5, 8.5), Vector2(8.5, 261.5), Vector2(471.5, 261.5)]:
		_menu.draw_colored_polygon(Hud.diamond(corner, 4.0), Color(0.03, 0.02, 0.03))
		_menu.draw_colored_polygon(Hud.diamond(corner, 3.0), BRONZE)


## Under the subtitle: two rules ending in curls, and the bell between them, swinging a little.
func _draw_ornament(at: Vector2, accent: Color) -> void:
	for side in [-1.0, 1.0]:
		_menu.draw_line(at + Vector2(side * 12, 0), at + Vector2(side * 70, 0), Color(BRONZE, 0.8), 1.0)
		_menu.draw_arc(at + Vector2(side * 73, -2), 3.0, 0.0, TAU * 0.8, 8, Color(BRONZE, 0.8), 1.0)
		_menu.draw_colored_polygon(Hud.diamond(at + Vector2(side * 40, 0), 1.5), BRONZE)
	var swing := 0.15 * sin(_time * 1.4)
	var bell := PackedVector2Array()
	for point in [Vector2(-2, -6), Vector2(2, -6), Vector2(4, -3), Vector2(5, 2), Vector2(7, 4), Vector2(-7, 4), Vector2(-5, 2), Vector2(-4, -3)]:
		bell.append(at + point.rotated(swing))
	_menu.draw_colored_polygon(bell, Color(0.03, 0.02, 0.03))
	_menu.draw_polyline(bell + PackedVector2Array([bell[0]]), BRONZE.lerp(accent, 0.2).lightened(0.25), 1.0)
	_menu.draw_circle(at + Vector2(0, 6).rotated(swing), 1.5, BRONZE.lightened(0.4))


func _value(row: int) -> String:
	if page == &"main":
		return " : effacer la sauvegarde ?" if _erase_armed and row == cursor else ""
	if page == &"controls":
		if row >= Settings.REBINDABLE.size():
			return ""
		if _waiting and row == cursor:
			return "   …"
		return "   " + ControllerGlyphs.label(Settings.REBINDABLE[row][0], InputDevice.family)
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
			var scale := Settings.scale_in_use()
			var size := "%d×%d" % [Settings.BASE_SIZE.x * scale, Settings.BASE_SIZE.y * scale]
			return "   < %s >" % ("Auto (%s)" % size if Settings.window_scale == 0 else size)
		4:
			return "   < %s >" % ("Pixels nets" if Settings.pixel_perfect else "Plein cadre")
		5:
			return "   %s" % ("Oui" if Settings.fullscreen else "Non")
		6:
			return "   %s" % ("Barre visible" if Settings.boss_health_bar else "Cachée")
		7:
			return "   < %s >" % ("|".repeat(Settings.brightness + 1) + ".".repeat(Settings.BRIGHTNESS.size() - 1 - Settings.brightness))
		8:
			return "   < %s >" % Lang.LANGUAGES[Settings.language].name
		9:
			return "   < %d %% >" % roundi(Settings.GAME_SPEEDS[Settings.game_speed] * 100.0)
		10:
			return "   %s" % ("Oui" if Settings.aim_assist else "Non")
		11:
			return "   < %s >" % ["Normale", "Grande", "Très grande"][Settings.dialogue_size]
	return ""


func _gauge(volume: int) -> String:
	return "|".repeat(volume) + ".".repeat(Settings.VOLUME_STEPS - volume)

