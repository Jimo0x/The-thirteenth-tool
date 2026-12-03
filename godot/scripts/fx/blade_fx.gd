class_name BladeFx
extends Node2D
## The blade in Ysolde's hand while it swings (BladeMoves says where it points and how far it is
## thrust), with a BladeTrail behind its edge. The longsword: a teardrop pommel, a grip wound in
## red leather, quillons swept towards the point round a stone, a long bevelled blade whose runes
## burn in the level's colour while it cuts. The short sword: a broad leaf-shaped blade on a short
## bronze hilt. The spear: an ash shaft wound with bronze cord, a butt spike, a winged collar, a
## long leaf head and a red pennon streaming behind it. The swords go back to their sheath between
## blows; the spear rides across her back, under the cape.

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

## Where each blade's edge starts and ends along it, for its trail.
const ROOTS := {&"sword": 4.0, &"short_sword": 2.0, &"spear": 25.0}
const TIPS := {&"sword": 34.0, &"short_sword": 15.0, &"spear": 39.0}

var player: Player
var trail: BladeTrail


static func attach(to: Player) -> void:
	var blade := BladeFx.new()
	blade.player = to
	blade.trail = BladeTrail.new()
	blade.trail.z_index = 3
	to.add_child(blade)
	to.add_child(blade.trail)


func _process(_delta: float) -> void:
	var id := player.arsenal.weapon()
	var moves := player.moveset() as BladeMoves
	var swinging := moves != null and moves.busy()
	visible = moves != null and (swinging or id == &"spear") and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		trail.sample(self, false, 0.0, 0.0, Color.WHITE)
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
	var reach := moves.blade_reach() if swinging else 0.0
	trail.sample(self, swinging, ROOTS[id] + reach, TIPS[id] + reach, Weapons.level_data(id, player.arsenal.level(id)).color)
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
			_draw_longsword(tint, moves.busy())
		&"short_sword":
			_draw_short_sword(tint)
		&"spear":
			_draw_spear(tint, moves.busy())
	draw_set_transform(Vector2.ZERO)
	if reach > 2.0:  # the thrust leaves a streak behind the point
		var tip: float = TIPS[id] + reach
		draw_line(Vector2(tip - reach * 2.5, 0), Vector2(tip, 0), Color(tint, 0.35), 4.0)
		draw_line(Vector2(tip - reach * 1.5, 0), Vector2(tip, 0), Color(tint, 0.8), 1.5)


func _draw_longsword(tint: Color, swinging: bool) -> void:
	# The blade: a long double edge narrowing to the point, lit along its upper bevel.
	_outlined(PackedVector2Array([Vector2(3.5, -2.0), Vector2(26, -1.7), Vector2(34, 0), Vector2(26, 1.7), Vector2(3.5, 2.0)]), STEEL_DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(3.5, -2.0), Vector2(26, -1.7), Vector2(34, 0), Vector2(3.5, 0)]), STEEL)
	draw_line(Vector2(4, -1.6), Vector2(27, -1.3), EDGE, 1.0)
	draw_line(Vector2(5, 0), Vector2(23, 0), OUTLINE.lerp(STEEL_DARK, 0.4), 1.0)  # the fuller
	# The runes down the fuller, burning in the level's colour while it cuts.
	var rune := Color(tint, 1.0 if swinging else 0.55)
	for x in [7.0, 11.0, 15.0, 19.0]:
		draw_line(Vector2(x, -0.6), Vector2(x + 1.5, 0.6), rune, 1.0)
	# The ricasso and the guard: quillons swept towards the point, a stone in the middle.
	draw_rect(Rect2(1.5, -1.6, 2.0, 3.2), STEEL_DARK)
	for side in [-1.0, 1.0]:
		_outlined(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 1.6 * side), Vector2(2.5, 5.0 * side), Vector2(4.5, 6.2 * side), Vector2(3.0, 4.2 * side), Vector2(1.8, 1.4 * side)]), BRONZE)
	_outlined(PackedVector2Array([Vector2(-0.5, -1.8), Vector2(1.8, -1.8), Vector2(1.8, 1.8), Vector2(-0.5, 1.8)]), BRONZE.darkened(0.15))
	draw_circle(Vector2(0.7, 0), 0.9, Color(tint, 1.0))
	# The grip, bound in red leather, and a teardrop pommel.
	_outlined(PackedVector2Array([Vector2(-6, -1.1), Vector2(-0.5, -1.1), Vector2(-0.5, 1.1), Vector2(-6, 1.1)]), LEATHER)
	for x in [-5.0, -3.5, -2.0]:
		draw_line(Vector2(x, -1.1), Vector2(x + 1.0, 1.1), LEATHER.darkened(0.45), 1.0)
	_outlined(PackedVector2Array([Vector2(-6, -1.6), Vector2(-8, -2.2), Vector2(-9.5, 0), Vector2(-8, 2.2), Vector2(-6, 1.6)]), BRONZE)
	draw_circle(Vector2(-7.8, 0), 0.7, Color(tint, 1.0))


func _draw_short_sword(tint: Color) -> void:
	var blade := PackedVector2Array([Vector2(1, -1.6), Vector2(7, -2.6), Vector2(12, -1.8), Vector2(15, 0), Vector2(12, 1.8), Vector2(7, 2.6), Vector2(1, 1.6)])
	_outlined(blade, STEEL)
	draw_polyline(PackedVector2Array([Vector2(1, -1.2), Vector2(7, -2.1), Vector2(12, -1.4), Vector2(15, 0)]), EDGE, 1.0)
	draw_line(Vector2(2, 0), Vector2(11, 0), Color(tint, 1.0), 1.0)
	_outlined(PackedVector2Array([Vector2(-4, -1.2), Vector2(0, -1.2), Vector2(0, 1.2), Vector2(-4, 1.2)]), BRONZE.darkened(0.3))
	_outlined(PackedVector2Array([Vector2(0, -3.5), Vector2(1.5, -3.5), Vector2(1.5, 3.5), Vector2(0, 3.5)]), BRONZE)
	draw_circle(Vector2(-5, 0), 1.6, OUTLINE)
	draw_circle(Vector2(-5, 0), 1.0, BRONZE)


func _draw_spear(tint: Color, swinging: bool) -> void:
	# A pennon at the collar, streaming behind the head and waving faster while it strikes.
	var time := Time.get_ticks_msec() / (70.0 if swinging else 160.0)
	var wave := 1.6 * sin(time)
	var pennon := PackedVector2Array([Vector2(21.5, -1.5), Vector2(15, -3.0 + wave * 0.5), Vector2(8, -1.0 + wave), Vector2(12, 1.0 + wave * 0.6), Vector2(21.5, 1.5)])
	_outlined(pennon, TASSEL)
	draw_polyline(PackedVector2Array([Vector2(20, -0.5), Vector2(14, -1.2 + wave * 0.5), Vector2(10, -0.2 + wave)]), TASSEL.lightened(0.35), 1.0)
	# The shaft: dark ash, a bronze cord wound round it, a spike at the butt.
	draw_line(Vector2(-20, 0), Vector2(24, 0), OUTLINE, 3.5)
	draw_line(Vector2(-20, 0), Vector2(24, 0), ASH, 1.8)
	draw_line(Vector2(-20, -0.5), Vector2(24, -0.5), ASH.lightened(0.3), 0.8)
	for x in range(-14, 20, 6):
		draw_line(Vector2(x, -1.2), Vector2(x + 2, 1.2), BRONZE.darkened(0.2), 1.0)
	_outlined(PackedVector2Array([Vector2(-20, -1.4), Vector2(-24, 0), Vector2(-20, 1.4)]), STEEL_DARK)
	# The collar, the two wings that stop a blade from sliding up the shaft, and the long leaf head.
	_outlined(PackedVector2Array([Vector2(21, -2.0), Vector2(25, -2.0), Vector2(25, 2.0), Vector2(21, 2.0)]), BRONZE)
	draw_rect(Rect2(22.2, -0.7, 1.4, 1.4), Color(tint, 1.0))
	for side in [-1.0, 1.0]:
		_outlined(PackedVector2Array([Vector2(25, 0.8 * side), Vector2(26.5, 4.8 * side), Vector2(25.5, 5.4 * side), Vector2(24, 2.0 * side)]), STEEL)
	var head := PackedVector2Array([Vector2(25, -1.3), Vector2(29, -3.2), Vector2(34, -2.4), Vector2(39, 0), Vector2(34, 2.4), Vector2(29, 3.2), Vector2(25, 1.3)])
	_outlined(head, STEEL_DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(25, -1.3), Vector2(29, -3.2), Vector2(34, -2.4), Vector2(39, 0), Vector2(25, 0)]), STEEL)
	draw_line(Vector2(26, 0), Vector2(36, 0), Color(tint, 1.0 if swinging else 0.6), 1.0)
	draw_polyline(PackedVector2Array([Vector2(25.5, -1.0), Vector2(29, -2.7), Vector2(34, -2.0), Vector2(39, 0)]), EDGE, 1.0)


func _outlined(shape: PackedVector2Array, fill: Color) -> void:
	draw_polyline(shape + PackedVector2Array([shape[0]]), OUTLINE, 1.6)
	draw_colored_polygon(shape, fill)
