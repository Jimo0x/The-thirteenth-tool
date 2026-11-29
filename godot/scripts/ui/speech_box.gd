class_name SpeechBox
extends CanvasLayer
## What a townsperson says, in a box along the bottom of the screen like the boss meetings: drawn
## at full resolution, outside the pixel-art world, so the words stay crisp. One box for the whole
## game, made the first time someone speaks; it writes the line out, then fades.

const LETTERS_PER_SECOND := 48.0
const SHOW_TIME := 6.0
const FADE_TIME := 0.5
const INK := Color("#e9d9b8")

var speaker := ""
var text := ""
var _shown := 0.0
var _left := 0.0
var _canvas := Control.new()


## Shows `line` from `who`, replacing whatever was said before.
static func say(tree: SceneTree, who: String, line: String) -> SpeechBox:
	var box := tree.get_first_node_in_group(&"speech_box") as SpeechBox
	if box == null:
		box = SpeechBox.new()
		tree.root.add_child(box)
	box.speaker = who
	box.text = line
	box._shown = 0.0
	box._left = SHOW_TIME
	return box


func _ready() -> void:
	add_to_group(&"speech_box")
	layer = 4
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_box)
	add_child(_canvas)


func is_showing() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_shown += LETTERS_PER_SECOND * delta
	_left = maxf(0.0, _left - delta)
	_canvas.queue_redraw()


func _draw_box() -> void:
	if _left <= 0.0:
		return
	var alpha := minf(1.0, _left / FADE_TIME)
	var view := _canvas.size
	var font := _canvas.get_theme_default_font()
	var text_size: int = Settings.DIALOGUE_SIZES[Settings.dialogue_size]
	var grow := (text_size - 11) * 3
	var box := Rect2(40, view.y - 74 - grow, view.x - 80, 52 + grow)
	_canvas.draw_rect(box, Color(0.03, 0.02, 0.04, 0.88 * alpha))
	_canvas.draw_rect(box, Color(Settings.accent_color(), 0.6 * alpha), false, 1.0)
	var name_at := box.position + Vector2(8, 13)
	_canvas.draw_string_outline(font, name_at, Lang.t(speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, alpha))
	_canvas.draw_string(font, name_at, Lang.t(speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Settings.accent_color() * 1.25, alpha))
	_canvas.draw_multiline_string(font, box.position + Vector2(8, 28), Lang.t(text).substr(0, int(_shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16, text_size, -1, Color(INK, alpha))
