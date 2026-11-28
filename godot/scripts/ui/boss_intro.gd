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
## False when the caller frames the scene itself (a champion's arena): no glide to the foe.
var moves_camera := true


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
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and is_instance_valid(_boss) and moves_camera:
		close.tween_property(player, "camera_focus", _boss.global_position - player.global_position, LOOK_TIME).set_trans(Tween.TRANS_SINE)
	else:
		close.tween_interval(LOOK_TIME)
	close.tween_callback(_roar)
	close.tween_interval(ROAR_TIME)
	close.tween_callback(_next)


func _roar() -> void:
	Sound.play(&"roar", 0.0)
	GameFeel.shake(6.0, ROAR_TIME * 0.7)


func _process(delta: float) -> void:
	_canvas.queue_redraw()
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
	var text: String = lines[line][1]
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
	var speaker: String = lines[line][0]
	var text: String = lines[line][1]
	# At the top: bosses and champions stand on the floor, and the camera cannot go below it.
	var box := Rect2(40, BAR_HEIGHT + 6, view.x - 80, 52)
	_canvas.draw_rect(box, Color(0.03, 0.02, 0.04, 0.88))
	_canvas.draw_rect(box, Color(Settings.accent_color(), 0.6), false, 1.0)
	var color := YSOLDE_COLOR if speaker == YSOLDE else Settings.accent_color() * 1.25
	_canvas.draw_string_outline(font, box.position + Vector2(8, 13), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
	_canvas.draw_string(font, box.position + Vector2(8, 13), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	_canvas.draw_multiline_string(font, box.position + Vector2(8, 28), text.substr(0, int(_shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16, 11, -1, INK)
	if _shown >= text.length():
		var at := box.end - Vector2(10, 8 - 1.5 * sin(Time.get_ticks_msec() / 250.0))
		_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -2), at + Vector2(4, -2), at + Vector2(0, 2)]), INK)


## "— Epithet —" then the name, large, fading in and out along the bottom.
func _draw_card(font: Font, view: Vector2) -> void:
	var alpha := clampf(minf(_card / 0.5, (CARD_TIME - _card) / 0.6), 0.0, 1.0)
	var y := view.y - 48
	var accent := Settings.accent_color()
	_canvas.draw_string_outline(font, Vector2(0, y), epithet, HORIZONTAL_ALIGNMENT_CENTER, view.x, 11, 3, Color(0, 0, 0, alpha))
	_canvas.draw_string(font, Vector2(0, y), epithet, HORIZONTAL_ALIGNMENT_CENTER, view.x, 11, Color(INK, alpha * 0.8))
	_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, y + 26), boss_name, HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, 4, Color(0, 0, 0, alpha))
	_canvas.draw_string(Fonts.TITLE, Vector2(0, y + 26), boss_name, HORIZONTAL_ALIGNMENT_CENTER, view.x, 30, Color(accent * 1.3, alpha))
	var half := Fonts.TITLE.get_string_size(boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x / 2.0 + 14.0
	for side in [-1.0, 1.0]:
		var from := Vector2(view.x / 2.0 + side * half, y + 16)
		_canvas.draw_line(from, from + Vector2(side * 60.0 * alpha, 0), Color(accent, alpha * 0.7), 1.0)
