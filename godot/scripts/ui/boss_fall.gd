class_name BossFall
extends CanvasLayer
## A boss falls: a white flash, then its name in gilt, struck through in red, its last words under
## it, and what Ysolde takes from it on one line. Fades out and frees itself; like the ZoneCard it
## waits out of sight while the game is paused.

const LIFETIME := 7.0
const FADE := 0.8
const FLASH := 0.35
## When the red stroke starts across the name, and how long it takes.
const STRIKE_AT := 0.6
const STRIKE_TIME := 0.5
const GOLD := Color("#f0c987")
const BRONZE := Color("#c9934a")
const BLOOD := Color("#c0302a")
const INK := Color("#e9d9b8")

var title := ""
var signature := GOLD
var last_words := ""
var rewards: Array[String] = []
var _time := 0.0
var _canvas := Control.new()


## The hour's card, if one is still up, gives way.
static func strike(parent: Node, boss: Boss, gains: Array[String]) -> BossFall:
	for hour in parent.get_children().filter(func(node: Node) -> bool: return node is ZoneCard):
		hour.queue_free()
	var card := BossFall.new()
	card.title = boss.title()
	card.signature = boss.signature().lightened(0.55)
	card.last_words = boss.last_words()
	card.rewards = gains
	parent.add_child(card)
	return card


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"boss_fall")
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_card)
	add_child(_canvas)
	Sound.play(&"bell", 0.0, -2.0)


func _process(delta: float) -> void:
	visible = not get_tree().paused
	if not visible:
		return
	_time += delta
	if _time >= LIFETIME:
		queue_free()
		return
	_canvas.queue_redraw()


func _draw_card() -> void:
	var size := _canvas.size
	if _time < FLASH:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 0.85, 0.8 * (1.0 - _time / FLASH)))
	var alpha := clampf(minf((_time - FLASH) / FADE, (LIFETIME - _time) / FADE), 0.0, 1.0)
	var y := 84.0
	for k in 10:  # a dark band behind the words, fading out at both ends
		var strip := Rect2(size.x * k / 10.0, y - 30.0, size.x / 10.0 + 0.5, 82.0)
		_canvas.draw_rect(strip, Color(0, 0, 0, 0.55 * alpha * sin(PI * (k + 0.5) / 10.0)))
	var font := _canvas.get_theme_default_font()
	_canvas.draw_string(font, Vector2(0, y - 18.0), Lang.t("VAINCU"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(BRONZE, alpha))
	_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, y), Lang.t(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, 4, Color(0.03, 0.02, 0.03, alpha))
	_canvas.draw_string(Fonts.TITLE, Vector2(0, y), Lang.t(title), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(signature, alpha))
	var width := Fonts.TITLE.get_string_size(Lang.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 12.0
	var stroke := clampf((_time - STRIKE_AT) / STRIKE_TIME, 0.0, 1.0)
	if stroke > 0.0:
		var from := Vector2((size.x - width) / 2.0, y - 5.0)
		_canvas.draw_line(from, from + Vector2(width * stroke, -1.5 * stroke), Color(BLOOD, alpha), 1.5)
	if last_words != "":
		var words := "« %s »" % Lang.t(last_words)
		_canvas.draw_multiline_string_outline(font, Vector2(60, y + 16.0), Lang.t(words), HORIZONTAL_ALIGNMENT_CENTER, size.x - 120, 10, -1, 3, Color(0, 0, 0, alpha))
		_canvas.draw_multiline_string(font, Vector2(60, y + 16.0), Lang.t(words), HORIZONTAL_ALIGNMENT_CENTER, size.x - 120, 10, -1, Color(INK, alpha))
	_canvas.draw_string_outline(font, Vector2(0, y + 44.0), Lang.t("  ·  ".join(rewards)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, 3, Color(0, 0, 0, alpha))
	_canvas.draw_string(font, Vector2(0, y + 44.0), Lang.t("  ·  ".join(rewards)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, Color(GOLD, alpha))
