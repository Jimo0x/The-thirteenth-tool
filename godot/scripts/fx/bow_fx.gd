class_name BowFx
extends Node2D
## An elven bow, always in Ysolde's hand while it is the weapon out: pale silver-wood limbs that
## recurve at the tips into curled leaves, an inlay glowing in the level's colour, a grip wound
## round a stone, and a shining string. Lowered at rest; raised and drawn while she aims
## (`draw_amount`, `aim` set by BowMoves).

const OFFSET := 9.0
const SIZE := 1.2
const WOOD := Color("#e6e0cc")
const WOOD_SHADE := Color("#9a927a")
const OUTLINE := Color("#08070b")
## The upper limb from the grip to the curled tip; the lower one mirrors it.
const LIMB := [Vector2(9, -2), Vector2(8, -6), Vector2(5, -10), Vector2(4, -13), Vector2(6, -15), Vector2(8, -15)]
const LEAF := [Vector2(8, -15), Vector2(11, -17), Vector2(13, -16), Vector2(10, -14)]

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
	scale = Vector2(facing, 1.0) * SIZE
	if player.moveset().busy():
		position = Vector2(0, -6)
		rotation = aim * facing
	else:
		position = Vector2(-1 * facing, -1)
		rotation = 0.5 * facing  # lowered
	queue_redraw()


func _draw() -> void:
	var upper := PackedVector2Array(LIMB)
	var lower := PackedVector2Array()
	for point: Vector2 in LIMB:
		lower.append(Vector2(point.x, -point.y))
	var nock := Vector2(4 - 9.0 * draw_amount, 0)
	draw_polyline(PackedVector2Array([upper[-2], nock, lower[-2]]), Color(color, 0.95), 1.0)  # the string
	for limb in [upper, lower]:
		draw_polyline(limb, OUTLINE, 4.0)
	for limb in [upper, lower]:
		draw_polyline(limb, WOOD, 2.0)
		draw_polyline(limb.slice(0, 4), WOOD_SHADE, 1.0)
		draw_line(limb[1], limb[2], color, 1.0)  # the glowing inlay
	for side in [1.0, -1.0]:  # leaves curling off the tips
		var leaf := PackedVector2Array()
		for point: Vector2 in LEAF:
			leaf.append(Vector2(point.x, point.y * side))
		draw_colored_polygon(leaf, OUTLINE)
		var inner := PackedVector2Array()
		var middle := (leaf[0] + leaf[2]) / 2.0
		for point in leaf:
			inner.append(point.lerp(middle, 0.3))
		draw_colored_polygon(inner, color.clamp().lerp(Color("#9ee6a0"), 0.4))
	draw_rect(Rect2(8, -2.5, 3, 5), OUTLINE)  # the grip
	draw_rect(Rect2(8.5, -2, 2, 4), Color("#5a7a4a"))
	draw_circle(Vector2(9.5, 0), 1.0, color)
	if draw_amount > 0.0:
		var tip := nock + Vector2(20, 0)
		draw_line(nock, tip, WOOD, 1.0)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-3, -2), tip + Vector2(1, 0), tip + Vector2(-3, 2), tip + Vector2(-2, 0)]), color)  # leaf-blade head
		draw_colored_polygon(PackedVector2Array([nock, nock + Vector2(4, -2.5), nock + Vector2(3, 0)]), color.clamp())  # fletching
		draw_colored_polygon(PackedVector2Array([nock, nock + Vector2(4, 2.5), nock + Vector2(3, 0)]), color.clamp())
		if draw_amount >= 1.0:
			draw_circle(tip, 3.5, Color(color, 0.5))
