extends CanvasLayer

const FLAME_SIZE := Vector2(10, 14)
const FLAME_GAP := 4.0
const GAUGE_SEGMENT := Vector2(8, 6)
const MARGIN := Vector2(8, 8)
const SLOT_SIZE := Vector2(18, 18)
const PIP_SIZE := Vector2(5, 5)
const FLAME_COLOR := Color.BLACK
const RIM_COLOR := Color(0.85, 0.9, 1.0)
const EMPTY_COLOR := Color(0.85, 0.9, 1.0, 0.2)
const GAUGE_COLOR := Color(0.45, 0.3, 0.75)

@onready var _canvas: Control = $Canvas


func _ready() -> void:
	_canvas.draw.connect(_draw_hud)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	for i in player.health.max_hp:
		var rect := Rect2(MARGIN + Vector2(i * (FLAME_SIZE.x + FLAME_GAP), 0), FLAME_SIZE)
		if i < player.health.hp:
			_canvas.draw_rect(rect, FLAME_COLOR)
			_canvas.draw_rect(rect, RIM_COLOR, false)
		else:
			_canvas.draw_rect(rect, EMPTY_COLOR, false)
	var gauge_top := MARGIN + Vector2(0, FLAME_SIZE.y + FLAME_GAP)
	for i in Tuning.DARKNESS.max:
		var rect := Rect2(gauge_top + Vector2(i * (GAUGE_SEGMENT.x + 2.0), 0), GAUGE_SEGMENT)
		if i < int(player.darkness.value):
			_canvas.draw_rect(rect, GAUGE_COLOR)
		else:
			_canvas.draw_rect(rect, EMPTY_COLOR, false)
	var slot := Rect2(gauge_top + Vector2(0, GAUGE_SEGMENT.y + FLAME_GAP), SLOT_SIZE)
	_canvas.draw_rect(slot, EMPTY_COLOR, false)
	if player.stolen == null:
		return
	_canvas.draw_rect(slot.grow(-4.0), GAUGE_COLOR)
	for i in Tuning.STEAL.charges:
		var pip := Rect2(slot.position + Vector2(SLOT_SIZE.x + FLAME_GAP + i * (PIP_SIZE.x + 2.0), (SLOT_SIZE.y - PIP_SIZE.y) / 2.0), PIP_SIZE)
		if i < player.stolen.charges:
			_canvas.draw_rect(pip, GAUGE_COLOR)
		else:
			_canvas.draw_rect(pip, EMPTY_COLOR, false)
