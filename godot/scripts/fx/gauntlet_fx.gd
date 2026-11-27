class_name GauntletFx
extends Node2D
## The Gantelets on Ysolde's hands: heavy plated fists over a riveted cuff, three spikes on the
## knuckles, a rune glowing in the level's colour. Drawn over the hero strips (which hold no
## gauntlet). Guard up at rest; each jab is pulled back, snapped out with a twist and speed
## lines, the knockout charges a ring of light first. Both fists rise on the uppercut and dive
## on the slam.

const IRON := Color("#4e5466")
const STEEL := Color("#dfe3ec")
const DARK := Color("#262833")
const LEATHER := Color("#4a3024")
const BRONZE := Color("#c08a3e")
const OUTLINE := Color("#08070b")
const FRONT_HAND := Vector2(8, -4)
const BACK_HAND := Vector2(-2, -2)
const REACH := 15.0
const BODY := [Vector2(-4, -4), Vector2(-2, -6), Vector2(5, -6), Vector2(8, -3), Vector2(8, 3), Vector2(5, 6), Vector2(-2, 6), Vector2(-4, 4)]
const CUFF := [Vector2(-12, -4), Vector2(-4, -5), Vector2(-4, 5), Vector2(-12, 4)]
const SPIKES := [
	[Vector2(8, -5), Vector2(13, -4), Vector2(8, -2)],
	[Vector2(8, -1.5), Vector2(14, 0), Vector2(8, 1.5)],
	[Vector2(8, 2), Vector2(13, 4), Vector2(8, 5)],
	[Vector2(-1, -6), Vector2(1, -10), Vector2(3, -6)],
]

var player: Player
var front := true
var _time := 0.0


static func attach(to: Player) -> void:
	for is_front in [true, false]:
		var fist := GauntletFx.new()
		fist.player = to
		fist.front = is_front
		fist.z_index = 2 if is_front else -1
		to.add_child(fist)


func _process(delta: float) -> void:
	_time += delta
	visible = player.arsenal.weapon() == &"gauntlets" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	var moves := player.moveset() as GauntletMoves
	var animation := moves.animation()
	var extent := moves.punch_extent()
	var hand := FRONT_HAND if front else BACK_HAND
	var thrown := (animation == &"fist_1") == front or animation == &"fist_uppercut" or animation == &"fist_slam"
	var offset := Vector2(0, sin(_time * 3.0 + (0.0 if front else 1.5)) * 0.8)  # guard up, breathing
	var twist := 0.0
	match animation:
		&"fist_uppercut":
			offset = Vector2(4, -18) * extent if front else Vector2(6, -8) * extent
			twist = -PI / 2.0 * extent
		&"fist_slam":
			offset = Vector2(6 if front else 10, 12)
			twist = PI / 2.0
		&"":
			pass  # at rest
		_:
			if thrown:
				offset = Vector2(REACH * (1.3 if moves.heavy() else 1.0) + (6.0 if not front else 0.0), (-2.0 if front else 1.0)) * extent
				twist = 0.35 * maxf(extent, 0.0) * (1.0 if front else -1.0)
	var facing := player.motor.facing
	position = Vector2((hand.x + offset.x) * facing, hand.y + offset.y)
	var size: float = Weapons.level_data(&"gauntlets", player.arsenal.level(&"gauntlets")).scale * 1.1
	scale = Vector2(facing, 1.0) * size
	rotation = twist * facing
	queue_redraw()


func _draw() -> void:
	var moves := player.moveset() as GauntletMoves
	if moves == null:  # a redraw queued just before the weapon changed
		return
	var tint: Color = Weapons.level_data(&"gauntlets", player.arsenal.level(&"gauntlets")).color
	var extent := moves.punch_extent()
	var striking := moves.animation() != &"" and ((moves.animation() == &"fist_1") == front or moves.animation() in [&"fist_uppercut", &"fist_slam"])
	var shade := 1.0 if front else 0.6
	var iron := IRON.lerp(Color(tint.r, tint.g, tint.b).clamp(), 0.15) * shade
	iron.a = 1.0
	var bronze := BRONZE * shade
	bronze.a = 1.0
	# Speed lines trail the fist as it snaps out.
	if striking and extent > 0.5:
		for y in [-4.0, 0.0, 4.0]:
			draw_line(Vector2(-14 - 14 * extent, y), Vector2(-6, y), Color(tint, 0.45 * extent), 1.0)
	# The knockout winds up: a ring of light tightens round the fist.
	if striking and moves.heavy() and extent < 0.0:
		draw_arc(Vector2(2, 0), 14.0 + 10.0 * extent, 0.0, TAU, 20, Color(tint, 0.9), 1.5)
	_draw_shape(PackedVector2Array(CUFF), LEATHER * shade, 2.0)
	for x in [-11.0, -5.5]:  # bronze bands round the cuff
		draw_line(Vector2(x, -4.5), Vector2(x, 4.5), bronze, 1.5)
	draw_rect(Rect2(-9.5, -1.5, 3, 3), Color(tint, 1.0))  # the rune, in the level's colour
	for points in SPIKES:
		_draw_shape(PackedVector2Array(points), STEEL * shade, 1.5)
		draw_line(points[1], points[1].lerp(points[0], 0.4), tint, 1.0)  # bright tip
	_draw_shape(PackedVector2Array(BODY), iron, 2.0)
	# Three bands of light on the plate: lit from above, deep shade beneath.
	draw_rect(Rect2(-3, -5, 8, 2), iron.lightened(0.45))
	draw_rect(Rect2(-3, -3, 8, 1), iron.lightened(0.2))
	draw_rect(Rect2(-3, 3, 8, 2), iron.darkened(0.4))
	draw_line(Vector2(1, -4), Vector2(1, 4), DARK, 1.0)  # plate seam
	draw_rect(Rect2(5, -5, 3, 10), bronze)  # knuckle guard
	for y in [-2.5, 0.5, 3.5]:  # curled fingers under the guard
		draw_line(Vector2(5, y), Vector2(8, y), bronze.darkened(0.5), 1.0)
	draw_line(Vector2(8, -4), Vector2(8, 4), tint if striking else Color(tint, 0.7), 1.0)
	draw_circle(Vector2(-1.5, 1.5), 0.8, bronze.lightened(0.3))  # rivets
	draw_circle(Vector2(3, 1.5), 0.8, bronze.lightened(0.3))


## A filled polygon with a dark rim so it reads at 1x against any wall.
func _draw_shape(points: PackedVector2Array, color: Color, rim: float) -> void:
	draw_polyline(points + PackedVector2Array([points[0]]), OUTLINE, rim)
	draw_colored_polygon(points, color)
