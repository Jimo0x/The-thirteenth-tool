class_name BladeFx
extends Node2D
## The blade in Ysolde's hand while it swings (BladeMoves says where it points and how far it is
## thrust). The longsword: a wheel pommel, a grip wound in red leather, a crossguard whose arms
## curl down, a long fullered blade with a rune in the level's colour. The short sword: a broad
## leaf-shaped blade on a short bronze hilt. The spear: an ash shaft, a bronze collar with a red
## tassel and a long leaf head. The swords go back to their sheath between blows; the spear rides
## across her back, under the cape.

const OUTLINE := Color("#08070b")
const STEEL := Color("#b9c0cf")
const STEEL_DARK := Color("#5d6478")
const EDGE := Color("#f4f6fb")
const BRONZE := Color("#c08a3e")
const LEATHER := Color("#7a1e24")
const ASH := Color("#7a5634")
const TASSEL := Color("#c8283a")
const GRIP := Vector2(2, -6)
## On her back, head up and leaning behind her.
const BACK := Vector2(-3, -3)
const BACK_ANGLE := -PI / 2.0 - 0.45

var player: Player


static func attach(to: Player) -> void:
	var blade := BladeFx.new()
	blade.player = to
	to.add_child(blade)


func _process(_delta: float) -> void:
	var id := player.arsenal.weapon()
	var moves := player.moveset() as BladeMoves
	var swinging := moves != null and moves.busy()
	visible = moves != null and (swinging or id == &"spear") and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	var facing := player.motor.facing
	scale = Vector2(facing, 1.0) * float(Weapons.level_data(id, player.arsenal.level(id)).scale)
	if swinging:
		z_index = 3
		position = Vector2(GRIP.x * facing, GRIP.y)
		rotation = moves.blade_angle() * facing
	else:
		z_index = -1  # behind her sprite: only the head and the butt show past the cape
		position = Vector2(BACK.x * facing, BACK.y)
		rotation = BACK_ANGLE * facing
	queue_redraw()


func _draw() -> void:
	var id := player.arsenal.weapon()
	var moves := player.moveset() as BladeMoves
	if moves == null:  # a redraw queued just before she drew another weapon
		return
	var reach := moves.blade_reach() if moves.busy() else 0.0
	var tint: Color = Weapons.level_data(id, player.arsenal.level(id)).color
	draw_set_transform(Vector2(reach, 0))
	match id:
		&"sword":
			_draw_longsword(tint)
		&"short_sword":
			_draw_short_sword(tint)
		&"spear":
			_draw_spear(tint)
	draw_set_transform(Vector2.ZERO)
	if reach > 2.0:  # the thrust leaves a streak behind the point
		var tip: float = {&"sword": 27.0, &"short_sword": 15.0, &"spear": 34.0}[id] + reach
		draw_line(Vector2(tip - reach * 2.5, 0), Vector2(tip, 0), Color(tint, 0.35), 4.0)
		draw_line(Vector2(tip - reach * 1.5, 0), Vector2(tip, 0), Color(tint, 0.8), 1.5)


func _draw_longsword(tint: Color) -> void:
	var blade := PackedVector2Array([Vector2(2, -1.8), Vector2(23, -1.6), Vector2(27, 0), Vector2(23, 1.6), Vector2(2, 1.8)])
	_outlined(blade, STEEL)
	draw_line(Vector2(3, 0), Vector2(20, 0), STEEL_DARK, 1.0)  # the fuller
	draw_line(Vector2(2, -1.2), Vector2(23, -1.0), EDGE, 1.0)
	draw_rect(Rect2(6, -0.5, 2, 1), Color(tint, 1.0))  # the rune
	_outlined(PackedVector2Array([Vector2(-6, -1.4), Vector2(0, -1.4), Vector2(0, 1.4), Vector2(-6, 1.4)]), LEATHER)
	for x in [-4.5, -2.5]:
		draw_line(Vector2(x, -1.4), Vector2(x + 1, 1.4), LEATHER.darkened(0.4), 1.0)
	# The crossguard, its arms curling towards the blade.
	_outlined(PackedVector2Array([Vector2(0, -6), Vector2(2, -6.5), Vector2(2, 6.5), Vector2(0, 6), Vector2(-1, 4), Vector2(-1, -4)]), BRONZE)
	draw_circle(Vector2(-7, 0), 2.4, OUTLINE)
	draw_circle(Vector2(-7, 0), 1.6, BRONZE)
	draw_circle(Vector2(-7, 0), 0.6, Color(tint, 1.0))


func _draw_short_sword(tint: Color) -> void:
	var blade := PackedVector2Array([Vector2(1, -1.6), Vector2(7, -2.6), Vector2(12, -1.8), Vector2(15, 0), Vector2(12, 1.8), Vector2(7, 2.6), Vector2(1, 1.6)])
	_outlined(blade, STEEL)
	draw_polyline(PackedVector2Array([Vector2(1, -1.2), Vector2(7, -2.1), Vector2(12, -1.4), Vector2(15, 0)]), EDGE, 1.0)
	draw_line(Vector2(2, 0), Vector2(11, 0), Color(tint, 1.0), 1.0)
	_outlined(PackedVector2Array([Vector2(-4, -1.2), Vector2(0, -1.2), Vector2(0, 1.2), Vector2(-4, 1.2)]), BRONZE.darkened(0.3))
	_outlined(PackedVector2Array([Vector2(0, -3.5), Vector2(1.5, -3.5), Vector2(1.5, 3.5), Vector2(0, 3.5)]), BRONZE)
	draw_circle(Vector2(-5, 0), 1.6, OUTLINE)
	draw_circle(Vector2(-5, 0), 1.0, BRONZE)


func _draw_spear(tint: Color) -> void:
	draw_line(Vector2(-18, 0), Vector2(23, 0), OUTLINE, 3.5)
	draw_line(Vector2(-18, 0), Vector2(23, 0), ASH, 1.8)
	draw_line(Vector2(-18, -0.5), Vector2(23, -0.5), ASH.lightened(0.3), 0.8)
	draw_line(Vector2(-19, 0), Vector2(-16, 0), BRONZE, 2.2)  # the butt cap
	var head := PackedVector2Array([Vector2(23, -1.2), Vector2(27, -3), Vector2(31, -2.2), Vector2(35, 0), Vector2(31, 2.2), Vector2(27, 3), Vector2(23, 1.2)])
	_outlined(head, STEEL)
	draw_line(Vector2(24, 0), Vector2(33, 0), STEEL_DARK, 1.0)
	draw_polyline(PackedVector2Array([Vector2(23, -0.8), Vector2(27, -2.5), Vector2(31, -1.8), Vector2(35, 0)]), EDGE, 1.0)
	draw_rect(Rect2(21, -1.8, 2.5, 3.6), BRONZE)
	draw_rect(Rect2(21.8, -0.6, 1, 1.2), Color(tint, 1.0))
	# The tassel hangs from the collar, swinging back as the head moves.
	var sway := 2.0 * sin(Time.get_ticks_msec() / 160.0)
	draw_polyline(PackedVector2Array([Vector2(21.5, 1.5), Vector2(19 + sway, 5), Vector2(17 + sway, 8)]), TASSEL, 1.5)
	draw_polyline(PackedVector2Array([Vector2(22, 1.5), Vector2(21 + sway, 6), Vector2(20 + sway * 1.5, 8.5)]), TASSEL.darkened(0.3), 1.0)


func _outlined(shape: PackedVector2Array, fill: Color) -> void:
	draw_polyline(shape + PackedVector2Array([shape[0]]), OUTLINE, 1.6)
	draw_colored_polygon(shape, fill)
