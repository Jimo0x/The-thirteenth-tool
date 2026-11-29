class_name ZoneCard
extends CanvasLayer
## The hour struck as Ysolde first enters a zone: the hour in gilt letters, the zone's name, and
## what Aubin's night was at that hour. Fades in, holds, fades out, then frees itself.

const LIFETIME := 5.0
const FADE := 0.9
const GOLD := Color("#f0c987")
const BRONZE := Color("#c9934a")
const INK := Color("#e9d9b8")

var zone: Dictionary
var _time := 0.0
var _canvas := Control.new()


## A zone left before its card faded takes its card with it; a boss's fall card gives way too.
static func strike(parent: Node, zone_data: Dictionary) -> ZoneCard:
	for earlier in parent.get_children().filter(func(node: Node) -> bool: return node is ZoneCard or node is BossFall):
		earlier.queue_free()
	var card := ZoneCard.new()
	card.zone = zone_data
	parent.add_child(card)
	return card


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_card)
	add_child(_canvas)
	Sound.play(&"bell", 0.0, -8.0)


func _process(delta: float) -> void:
	# Paused (the Livre, the pause menu) or under a boss's words, it waits out of sight.
	visible = not get_tree().paused and get_tree().get_first_node_in_group(&"boss_intro") == null
	if not visible:
		return
	_time += delta
	if _time >= LIFETIME:
		queue_free()
		return
	_canvas.queue_redraw()


func _draw_card() -> void:
	var alpha := minf(1.0, minf(_time / FADE, (LIFETIME - _time) / FADE))
	var width := _canvas.size.x
	var y := 62.0
	for k in 10:  # a dark band behind the words, fading out at both ends
		var strip := Rect2(width * k / 10.0, y - 26.0, width / 10.0 + 0.5, 52.0)
		_canvas.draw_rect(strip, Color(0, 0, 0, 0.5 * alpha * sin(PI * (k + 0.5) / 10.0)))
	var title_width := Fonts.TITLE.get_string_size(Lang.t(zone.hour), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, y), Lang.t(zone.hour), HORIZONTAL_ALIGNMENT_CENTER, width, 20, 4, Color(0.03, 0.02, 0.03, alpha))
	_canvas.draw_string(Fonts.TITLE, Vector2(0, y), Lang.t(zone.hour), HORIZONTAL_ALIGNMENT_CENTER, width, 20, Color(GOLD, alpha))
	for side in [-1.0, 1.0]:
		var from := Vector2(width / 2.0 + side * (title_width / 2.0 + 8.0), y - 6.0)
		_canvas.draw_line(from, from + Vector2(side * 50.0, 0), Color(BRONZE, 0.7 * alpha), 0.5)
		_canvas.draw_colored_polygon(Hud.diamond(from + Vector2(side * 53.0, 0), 1.6), Color(BRONZE, alpha))
	var font := _canvas.get_theme_default_font()
	_canvas.draw_string(font, Vector2(0, y + 12.0), Lang.t(zone.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(BRONZE, alpha))
	_canvas.draw_string_outline(font, Vector2(0, y + 24.0), Lang.t(zone.line), HORIZONTAL_ALIGNMENT_CENTER, width, 10, 3, Color(0, 0, 0, alpha))
	_canvas.draw_string(font, Vector2(0, y + 24.0), Lang.t(zone.line), HORIZONTAL_ALIGNMENT_CENTER, width, 10, Color(INK, alpha))
