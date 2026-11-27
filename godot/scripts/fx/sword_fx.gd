class_name SwordFx
extends Node2D
## The sword in Ysolde's hand, long and bright: a leather grip, a bronze guard, a tapering steel
## blade with a white edge and a fuller glowing in the level's colour. Held low at rest; during a
## swing it sweeps the same arc as the smear (SwordMoves.blade()).

const STEEL := Color("#c9d0de")
const STEEL_DARK := Color("#6d7588")
const EDGE := Color("#ffffff")
const BRONZE := Color("#c08a3e")
const LEATHER := Color("#3a2414")
const OUTLINE := Color("#08070b")
const GRIP_FROM := -3.0
const GUARD_AT := 4.0

var player: Player
var _angle := 0.0
var _length := 0.0


static func attach(to: Player) -> void:
	var sword := SwordFx.new()
	sword.player = to
	sword.z_index = 3
	to.add_child(sword)


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"sword" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	var moves := player.moveset() as SwordMoves
	var blade := moves.blade()
	var facing := player.motor.facing
	var at: Vector2 = blade.at
	position = Vector2(at.x * facing, at.y)
	scale = Vector2(facing, 1.0)
	_angle = blade.angle
	_length = blade.length
	queue_redraw()


func _draw() -> void:
	var tint: Color = Weapons.level_data(&"sword", player.arsenal.level(&"sword")).color
	draw_set_transform(Vector2.ZERO, _angle)
	var tip := GUARD_AT + _length
	var blade := PackedVector2Array([Vector2(GUARD_AT, -2), Vector2(tip - 5, -2), Vector2(tip, 0), Vector2(tip - 5, 2), Vector2(GUARD_AT, 2)])
	draw_polyline(blade + PackedVector2Array([blade[0]]), OUTLINE, 2.0)
	draw_colored_polygon(blade, STEEL)
	draw_rect(Rect2(GUARD_AT, 0.5, _length - 5, 1.5), STEEL_DARK)  # the shaded half
	draw_line(Vector2(GUARD_AT, -1.5), Vector2(tip - 4, -1.5), EDGE, 1.0)  # the edge catching light
	draw_line(Vector2(GUARD_AT + 2, 0), Vector2(tip - 7, 0), tint, 1.0)  # the fuller
	draw_line(Vector2(GRIP_FROM, 0), Vector2(GUARD_AT, 0), OUTLINE, 4.0)
	draw_line(Vector2(GRIP_FROM, 0), Vector2(GUARD_AT, 0), LEATHER, 2.0)
	draw_line(Vector2(GUARD_AT, -5), Vector2(GUARD_AT, 5), OUTLINE, 4.0)
	draw_line(Vector2(GUARD_AT, -4), Vector2(GUARD_AT, 4), BRONZE, 2.0)
	draw_circle(Vector2(GRIP_FROM - 1, 0), 2.0, OUTLINE)
	draw_circle(Vector2(GRIP_FROM - 1, 0), 1.2, BRONZE)  # pommel
	draw_circle(Vector2(GUARD_AT, 0), 1.0, Color(tint, 1.0))  # a stone in the guard
	draw_set_transform(Vector2.ZERO)
