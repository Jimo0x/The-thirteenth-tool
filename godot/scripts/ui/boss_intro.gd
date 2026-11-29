class_name BossIntro
extends CanvasLayer
## The meeting with a boss: black bars close in, the camera slides over to the boss, which roars,
## the boss and Ysolde exchange a few lines (only the first time), then the boss's name is struck
## along the bottom of the screen, the camera comes back to her and the fight begins.

signal finished
## A line begins: its speaker's name (YSOLDE or the foe's).
signal line_started(speaker: String)

const BAR_HEIGHT := 34.0
const BARS_TIME := 0.4
const LETTERS_PER_SECOND := 42.0
const CARD_TIME := 2.6
## The camera's glide to the boss, the roar held there, and the glide back.
const LOOK_TIME := 0.6
const ROAR_TIME := 0.9
const LOOK_BACK := 0.4
## Everything before the words or the name card.
const REVEAL_TIME := BARS_TIME + LOOK_TIME + ROAR_TIME
const INK := Color("#e9d9b8")
const YSOLDE := "Ysolde"
const YSOLDE_COLOR := Color("#e0b0a0")

## [speaker, text]; empty for a fight without words.
var lines: Array = []
var boss_name := ""
var epithet := ""
var line := -1
var _shown := 0.0
var _bars := 0.0
var _card := -1.0
var _canvas: Control
var _boss: Node2D
## How fast the camera closes on Ysolde and the foe together (per second).
const FRAMING := 3.0
## Who speaks to Ysolde, until its name is struck.
const UNNAMED := "???"

## False when the caller frames the scene itself: the camera is left alone.
var moves_camera := true
var _player: Player
## The name's colour: a boss's signature, otherwise the menu colour.
var accent: Color


static func play(parent: Node, boss: Boss, with_words: bool) -> BossIntro:
	return present(parent, boss, boss.title(), boss.epithet(), boss.intro_lines() if with_words else [])


## The same meeting for any foe that has a name (a champion in its arena).
static func present(parent: Node, foe: Node2D, foe_name: String, foe_epithet: String, words: Array, glide := true) -> BossIntro:
	var intro := BossIntro.new()
	intro._boss = foe
	intro.moves_camera = glide
	intro.lines = words
	intro.boss_name = foe_name
	intro.epithet = foe_epithet
	intro.accent = (foe as Boss).signature().lightened(0.45) if foe is Boss else Settings.accent_color()
	parent.add_child(intro)
	return intro


func _ready() -> void:
	add_to_group(&"boss_intro")
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_intro)
	add_child(_canvas)
	var close := create_tween()
	close.tween_property(self, "_bars", 1.0, BARS_TIME)
	_player = get_tree().get_first_node_in_group(&"player") as Player
	close.tween_interval(LOOK_TIME)
	close.tween_callback(_roar)
	close.tween_interval(ROAR_TIME)
	close.tween_callback(_next)


## Slides the camera until Ysolde and `foe` stand either side of the screen's middle, so both
## are seen while they speak. Measured on screen, not computed: the room's limits and the
## camera's smoothing both move it.
static func frame_both(player: Player, foe: Node2D, delta: float) -> void:
	var view := player.get_viewport().get_visible_rect().size
	var middle := (player.get_global_transform_with_canvas().origin + foe.get_global_transform_with_canvas().origin) / 2.0
	player.camera_focus += (middle - view / 2.0) * minf(1.0, FRAMING * delta)


## A half-width box in the quarter of the screen where neither Ysolde nor the foe stands, so
## the words never hide them; top right when it cannot tell.
func _free_corner(view: Vector2) -> Rect2:
	var size := Vector2(view.x / 2.0 - 40.0, 64.0)
	var corners := [
		Rect2(Vector2(view.x - 20.0 - size.x, BAR_HEIGHT + 6.0), size),
		Rect2(Vector2(20.0, BAR_HEIGHT + 6.0), size),
		Rect2(Vector2(view.x - 20.0 - size.x, view.y - BAR_HEIGHT - 6.0 - size.y), size),
		Rect2(Vector2(20.0, view.y - BAR_HEIGHT - 6.0 - size.y), size),
	]
	if _player == null or not is_instance_valid(_boss):
		return corners[0]
	var world := _player.get_viewport().get_visible_rect().size
	var taken := [_player.get_global_transform_with_canvas().origin / world, _boss.get_global_transform_with_canvas().origin / world]
	for corner: Rect2 in corners:
		var quarter := Rect2(corner.position / view, corner.size / view).grow(0.04)
		if not taken.any(func(at: Vector2) -> bool: return quarter.has_point(at)):
			return corner
	return corners[0]


func _roar() -> void:
	Sound.play(&"roar", 0.0)
	GameFeel.shake(6.0, ROAR_TIME * 0.7)


func _process(delta: float) -> void:
	_canvas.queue_redraw()
	if moves_camera and _card < 0.0 and _player != null and is_instance_valid(_boss):
		frame_both(_player, _boss, delta)
	if _card >= 0.0:
		_card += delta
		if _card >= CARD_TIME:
			queue_free()
		return
	if line < 0:
		return
	_shown += LETTERS_PER_SECOND * delta
	if MenuInput.confirm():
		advance()


## Shows the whole line if it is still being written, otherwise the next one.
func advance() -> void:
	if line < 0 or _card >= 0.0:
		return
	var text := Lang.t(lines[line][1])
	if _shown < text.length():
		_shown = text.length()
		return
	Sound.play(&"menu_move", 0.0, -8.0)
	_next()


func _next() -> void:
	line += 1
	_shown = 0.0
	if line < lines.size():
		line_started.emit(lines[line][0])
		return
	# The name card: the fight starts as it appears; the bars open behind it.
	_card = 0.0
	Sound.play(&"bell", 0.0, -4.0)
	create_tween().tween_property(self, "_bars", 0.0, BARS_TIME)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		create_tween().tween_property(player, "camera_focus", Vector2.ZERO, LOOK_BACK).set_trans(Tween.TRANS_SINE)
	finished.emit()


func _draw_intro() -> void:
	var view := _canvas.size
	var bar := BAR_HEIGHT * _bars
	_canvas.draw_rect(Rect2(0, 0, view.x, bar), Color.BLACK)
	_canvas.draw_rect(Rect2(0, view.y - bar, view.x, bar), Color.BLACK)
	var font := _canvas.get_theme_default_font()
	if _card >= 0.0:
		_draw_card(font, view)
		return
	if line < 0 or line >= lines.size():
		return
	# The foe's name is kept for the card struck after the words.
	var speaker: String = lines[line][0] if lines[line][0] == YSOLDE else UNNAMED
	var text := Lang.t(lines[line][1])
	var box := _free_corner(view)
	_canvas.draw_rect(box, Color(0.03, 0.02, 0.04, 0.88))
	_canvas.draw_rect(box, Color(Settings.accent_color(), 0.6), false, 1.0)
	var color := YSOLDE_COLOR if speaker == YSOLDE else Settings.accent_color() * 1.25
	_canvas.draw_string_outline(font, box.position + Vector2(8, 13), Lang.t(speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	_canvas.draw_string(font, box.position + Vector2(8, 13), Lang.t(speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	_canvas.draw_multiline_string(font, box.position + Vector2(8, 28), Lang.t(text).substr(0, int(_shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16, 11, -1, INK)
	if _shown >= text.length():
		var at := box.end - Vector2(10, 8 - 1.5 * sin(Time.get_ticks_msec() / 250.0))
		_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -2), at + Vector2(4, -2), at + Vector2(0, 2)]), INK)


## "— Epithet —" then the name, large, fading in and out along the bottom.
func _draw_card(font: Font, view: Vector2) -> void:
	var alpha := clampf(minf(_card / 0.5, (CARD_TIME - _card) / 0.6), 0.0, 1.0)
	var y := view.y - 48
	_canvas.draw_string_outline(font, Vector2(0, y), Lang.t(epithet), HORIZONTAL_ALIGNMENT_CENTER, view.x, 11, 3, Color(0, 0, 0, alpha))
	_canvas.draw_string(font, Vector2(0, y), Lang.t(epithet), HORIZONTAL_ALIGNMENT_CENTER, view.x, 11, Color(INK, alpha * 0.8))
	_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, y + 26), Lang.t(boss_name), HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, 4, Color(0, 0, 0, alpha))
	_canvas.draw_string(Fonts.TITLE, Vector2(0, y + 26), Lang.t(boss_name), HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, Color(accent * 1.3, alpha))
	var half := Fonts.TITLE.get_string_size(Lang.t(boss_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x / 2.0 + 14.0
	for side in [-1.0, 1.0]:
		var from := Vector2(view.x / 2.0 + side * half, y + 16)
		_canvas.draw_line(from, from + Vector2(side * 60.0 * alpha, 0), Color(accent, alpha * 0.7), 1.0)
