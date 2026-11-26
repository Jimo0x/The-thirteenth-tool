class_name BowFx
extends Node2D
## The bow in Ysolde's hand, drawn as a curved limb with a string pulled back by `draw_amount`.

const OFFSET := 9.0
const HALF_HEIGHT := 11.0

var color := Color.WHITE
var draw_amount := 0.0


func _ready() -> void:
	z_index = 4
	visible = false


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var top := Vector2(OFFSET - 3, -HALF_HEIGHT)
	var bottom := Vector2(OFFSET - 3, HALF_HEIGHT)
	draw_arc(Vector2(OFFSET - 9, 0), 13.0, -1.0, 1.0, 12, color, 2.0)
	var nock := Vector2(OFFSET - 3 - 8.0 * draw_amount, 0)
	draw_polyline(PackedVector2Array([top, nock, bottom]), Color(color, 0.8), 1.0)
	if draw_amount > 0.0:
		draw_line(nock, nock + Vector2(16, 0), color.lightened(0.2), 1.0)
		if draw_amount >= 1.0:
			draw_circle(nock + Vector2(16, 0), 2.5, Color(color, 0.8))
