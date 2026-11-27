class_name BowFx
extends Node2D
## The bow, always in Ysolde's hand while it is the weapon out: lowered at rest, raised and
## drawn while she aims (`draw_amount`, `aim` set by BowMoves). Ash limbs with tips and grip in
## the level's colour, and a pale string.

const OFFSET := 9.0
const HALF_HEIGHT := 11.0
const WOOD := Color("#7a5530")
const WOOD_DARK := Color("#3a2414")
const OUTLINE := Color("#08070b")

var player: Player
var color := Color.WHITE
var draw_amount := 0.0
## Radians; 0 = straight ahead.
var aim := 0.0


static func attach(to: Player) -> BowFx:
	var bow := BowFx.new()
	bow.name = "Bow"
	bow.player = to
	to.add_child(bow)
	return bow


func _ready() -> void:
	z_index = 4


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"bow" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	color = Weapons.level_data(&"bow", player.arsenal.level(&"bow")).color
	var facing := player.motor.facing
	scale.x = facing
	if player.moveset().busy():
		position = Vector2(0, -6)
		rotation = aim * facing
	else:
		position = Vector2(-1 * facing, -1)
		rotation = 0.5 * facing  # lowered
	queue_redraw()


func _draw() -> void:
	var top := Vector2(OFFSET - 3, -HALF_HEIGHT)
	var bottom := Vector2(OFFSET - 3, HALF_HEIGHT)
	var bend := Vector2(OFFSET - 9, 0)
	var nock := Vector2(OFFSET - 3 - 8.0 * draw_amount, 0)
	draw_polyline(PackedVector2Array([top, nock, bottom]), Color(color.clamp(), 0.9), 1.0)
	draw_arc(bend, 13.0, -1.0, 1.0, 14, OUTLINE, 4.0)
	draw_arc(bend, 13.0, -1.0, 1.0, 14, WOOD, 2.0)
	draw_arc(bend, 13.6, -0.6, 0.6, 8, WOOD.lightened(0.3), 1.0)
	for tip_angle in [-1.0, 1.0]:  # tips in the level's colour
		draw_arc(bend, 13.0, tip_angle * 0.75, tip_angle, 4, color, 2.0)
	draw_rect(Rect2(OFFSET + 2.5, -2.5, 2.5, 5), WOOD_DARK)  # leather grip
	draw_rect(Rect2(OFFSET + 2.5, -0.5, 2.5, 1), color)
	if draw_amount > 0.0:
		draw_line(nock, nock + Vector2(17, 0), WOOD.lightened(0.4), 1.0)
		draw_colored_polygon(PackedVector2Array([nock + Vector2(17, -2), nock + Vector2(20, 0), nock + Vector2(17, 2)]), color)
		draw_line(nock, nock + Vector2(3, -2), color, 1.0)  # fletching
		draw_line(nock, nock + Vector2(3, 2), color, 1.0)
		if draw_amount >= 1.0:
			draw_circle(nock + Vector2(19, 0), 3.0, Color(color, 0.6))
