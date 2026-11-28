class_name AxeFx
extends Node2D
## The axe in Ysolde's hands: an ash haft bound in bronze, crowned by a double head — two
## crescent blades of dark iron, one either side of a bronze socket, each with a bright edge — a
## spike at the tip and a rune in the level's colour. Between blows it hangs across her back,
## head up behind her shoulder; it swings round her grip as AxeMoves says (blade_angle) and
## points down on the slam.

const HAFT := Color("#6b4a2a")
const HAFT_DARK := Color("#3a2414")
const BRONZE := Color("#c08a3e")
const IRON := Color("#4e5466")
const EDGE := Color("#eef1f6")
const OUTLINE := Color("#08070b")
const GRIP := Vector2(2, -6)
const BACK := Vector2(-4, -2)
const BACK_ANGLE := -PI / 2.0 - 0.5
const HAFT_FROM := -6.0
const HAFT_TO := 22.0
## One blade of the head, along the haft (x) and out from it (y < 0); the other is its mirror.
const BLADE := [Vector2(15.5, -1.5), Vector2(13.5, -7), Vector2(12, -12), Vector2(15, -14), Vector2(18, -14.5), Vector2(21, -14), Vector2(24, -12), Vector2(22.5, -7), Vector2(20.5, -1.5)]
## The outer curve of BLADE: its edge.
const EDGE_FROM := 2
const EDGE_TO := 6
const SOCKET := Rect2(15, -2.5, 6, 5)
const SPIKE := [Vector2(21, -1.2), Vector2(26, 0), Vector2(21, 1.2)]

var player: Player


static func attach(to: Player) -> void:
	var axe := AxeFx.new()
	axe.player = to
	axe.z_index = 2
	to.add_child(axe)


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"axe" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		return
	var moves := player.moveset() as AxeMoves
	var facing := player.motor.facing
	scale = Vector2(facing, 1.0) * Weapons.level_data(&"axe", player.arsenal.level(&"axe")).scale
	if moves.busy():
		z_index = 2
		position = Vector2(GRIP.x * facing, GRIP.y)
		rotation = moves.blade_angle() * facing
	else:
		z_index = -1  # behind her sprite, slung over the cape
		position = Vector2(BACK.x * facing, BACK.y)
		rotation = BACK_ANGLE * facing
	queue_redraw()


func _draw() -> void:
	var tint: Color = Weapons.level_data(&"axe", player.arsenal.level(&"axe")).color
	var iron := IRON.lerp(Color(tint.r, tint.g, tint.b).clamp(), 0.15)
	iron.a = 1.0
	draw_line(Vector2(HAFT_FROM, 0), Vector2(HAFT_TO, 0), OUTLINE, 4.0)
	draw_line(Vector2(HAFT_FROM, 0), Vector2(HAFT_TO, 0), HAFT, 2.0)
	draw_line(Vector2(HAFT_FROM, -0.5), Vector2(HAFT_TO, -0.5), HAFT.lightened(0.25), 1.0)
	for x in [-3.0, 6.0, 12.0]:  # bronze bindings
		draw_line(Vector2(x, -1.5), Vector2(x, 1.5), BRONZE, 2.0)
	draw_circle(Vector2(HAFT_FROM, 0), 1.8, BRONZE)  # pommel
	draw_colored_polygon(PackedVector2Array(SPIKE), iron.lightened(0.2))
	for side in [1.0, -1.0]:
		var flip := Transform2D.IDENTITY.scaled(Vector2(1.0, side))
		var blade := flip * PackedVector2Array(BLADE)
		draw_polyline(blade + PackedVector2Array([blade[0]]), OUTLINE, 2.0)
		draw_colored_polygon(blade, iron)
		draw_colored_polygon(flip * PackedVector2Array([Vector2(16, -3), Vector2(15, -9), Vector2(18, -11), Vector2(19, -4)]), iron.lightened(0.3))
		draw_polyline(blade.slice(EDGE_FROM, EDGE_TO + 1), EDGE, 1.0)
	draw_rect(SOCKET.grow(0.8), OUTLINE)
	draw_rect(SOCKET, BRONZE.darkened(0.2))
	draw_rect(Rect2(17, -1, 2, 2), Color(tint, 1.0))  # the rune
