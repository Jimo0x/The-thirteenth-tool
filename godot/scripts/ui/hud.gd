extends CanvasLayer
## Health as a blood-red bar; the part just lost lingers in pale red, then drains.

const MARGIN := Vector2(10, 10)
const BAR_SIZE := Vector2(110, 7)
const FRAME_COLOR := Color("#e9d9b8")
const BACK_COLOR := Color("#1a0d10")
const HEALTH_COLOR := Color("#c41e2a")
const LOSS_COLOR := Color("#f08a7a")
const LOSS_DRAIN := 0.6

var _shown_loss := 1.0

@onready var _canvas: Control = $Canvas


func _ready() -> void:
	_canvas.draw.connect(_draw_hud)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var ratio := float(player.health.hp) / player.health.max_hp
		_shown_loss = ratio if ratio > _shown_loss else move_toward(_shown_loss, ratio, LOSS_DRAIN * delta)
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var ratio := float(player.health.hp) / player.health.max_hp
	var bar := Rect2(MARGIN, BAR_SIZE)
	_canvas.draw_rect(bar.grow(2.0), FRAME_COLOR)
	_canvas.draw_rect(bar.grow(1.0), BACK_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown_loss, bar.size.y)), LOSS_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), HEALTH_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, 2.0)), HEALTH_COLOR.lightened(0.3))
