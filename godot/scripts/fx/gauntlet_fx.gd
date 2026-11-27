class_name GauntletFx
extends Node2D
## The Gantelets on Ysolde's hands: two big iron fists crowned with spikes, drawn over the hero
## strips (which hold no gauntlet). The front fist is thrown on fist_1, the back one on fist_2;
## both rise on the uppercut and dive on the slam.

const METAL := Color("#6b6f7c")
const DARK := Color("#2a2c35")
const OUTLINE := Color("#0b0a0f")
const FRONT_HAND := Vector2(7, -1)
const BACK_HAND := Vector2(-4, 0)
const REACH := 14.0

var player: Player
var front := true


static func attach(to: Player) -> void:
	for is_front in [true, false]:
		var fist := GauntletFx.new()
		fist.player = to
		fist.front = is_front
		fist.z_index = 2 if is_front else -1
		to.add_child(fist)


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"gauntlets" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	var moves := player.moveset() as GauntletMoves
	var animation := moves.animation()
	var extent := moves.punch_extent()
	var hand := FRONT_HAND if front else BACK_HAND
	var thrown := (animation == &"fist_1") == front or animation == &"fist_uppercut" or animation == &"fist_slam"
	var offset := Vector2.ZERO
	match animation:
		&"fist_uppercut":
			offset = Vector2(4, -16) * extent if front else Vector2(6, -6) * extent
		&"fist_slam":
			offset = Vector2(6 if front else 10, 12)
		_:
			if thrown:
				offset = Vector2(REACH + (8.0 if hand == BACK_HAND else 0.0), 0) * extent
	var facing := player.motor.facing
	position = Vector2((hand.x + offset.x) * facing, hand.y + offset.y)
	scale = Vector2(facing, 1.0) * Weapons.level_data(&"gauntlets", player.arsenal.level(&"gauntlets")).scale
	rotation = -PI / 2.0 * facing if animation == &"fist_uppercut" and front else PI / 2.0 * facing if animation == &"fist_slam" else 0.0
	queue_redraw()


func _draw() -> void:
	var tint: Color = Weapons.level_data(&"gauntlets", player.arsenal.level(&"gauntlets")).color
	var metal := METAL.lerp(Color(tint.r, tint.g, tint.b).clamp(), 0.35)
	if not front:
		metal = metal.darkened(0.35)
	var spike := metal.lightened(0.45)
	# Cuff, block of the fist, knuckle plate, then the spikes, each outlined so it reads at 1x.
	var cuff := Rect2(-8, -4, 5, 8)
	var block := Rect2(-3, -5, 10, 10)
	var knuckles := Rect2(6, -5, 3, 10)
	var spikes := [
		[Vector2(9, -5), Vector2(14, -3), Vector2(9, -2)],
		[Vector2(9, -1), Vector2(15, 0.5), Vector2(9, 2)],
		[Vector2(9, 3), Vector2(14, 4.5), Vector2(9, 5)],
		[Vector2(-1, -5), Vector2(1, -10), Vector2(3, -5)],
		[Vector2(3, -5), Vector2(5, -9), Vector2(6, -5)],
	]
	for rect in [cuff, block, knuckles]:
		draw_rect(rect.grow(1.0), OUTLINE)
	for points in spikes:
		draw_colored_polygon(PackedVector2Array(points), OUTLINE)
		var inner := PackedVector2Array()
		var centre: Vector2 = (points[0] + points[1] + points[2]) / 3.0
		for point: Vector2 in points:
			inner.append(point.lerp(centre, 0.3))
		draw_colored_polygon(inner, spike)
	draw_rect(cuff, DARK)
	draw_rect(block, metal)
	draw_rect(knuckles, spike)
	draw_line(Vector2(-3, -4), Vector2(6, -4), metal.lightened(0.3), 1.0)
	draw_line(Vector2(1, -2), Vector2(1, 4), DARK, 1.0)
	draw_line(Vector2(4, -2), Vector2(4, 4), DARK, 1.0)
	draw_rect(Rect2(-7, -1, 3, 2), Color(tint, 1.0))
