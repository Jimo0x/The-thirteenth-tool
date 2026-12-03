class_name AxeFx
extends Node2D
## The axe in Ysolde's hands, a headsman's axe: a long ash haft with a leather grip and bronze
## bands, one great bearded blade of dark iron on its striking side — its edge bright, a vein
## engraved along it in the level's colour that burns while it falls — a hooked spike behind and
## a point at the top. Between blows it hangs across her back, head up behind her shoulder; it
## swings round her grip as AxeMoves says (blade_angle), leaving a BladeTrail behind its edge, and
## points down on the slam.

const HAFT := Color("#6b4a2a")
const HAFT_DARK := Color("#3a2414")
const LEATHER := Color("#4a2a20")
const BRONZE := Color("#c08a3e")
const IRON := Color("#4e5466")
const EDGE := Color("#eef1f6")
const OUTLINE := Color("#08070b")
const GRIP := Vector2(2, -6)
const BACK := Vector2(-4, -2)
const BACK_ANGLE := -PI / 2.0 - 0.5
const HAFT_FROM := -8.0
const HAFT_TO := 26.0
## The blade, on the side that leads the swing (y > 0): it hangs back towards the grip in a beard.
const BLADE := [Vector2(16, 1.5), Vector2(14, 5), Vector2(11, 10), Vector2(10.5, 13), Vector2(13, 15.5), Vector2(17.5, 16.5), Vector2(22, 15.5), Vector2(25.5, 12), Vector2(25, 7), Vector2(23, 1.5)]
## The outer curve of BLADE: its edge.
const EDGE_FROM := 2
const EDGE_TO := 7
const VEIN := [Vector2(15, 5), Vector2(14, 10), Vector2(17.5, 13), Vector2(22, 12)]
const SPIKE := [Vector2(17, -1.5), Vector2(19.5, -6), Vector2(22, -7.5), Vector2(21, -4), Vector2(21.5, -1.5)]
const POINT := [Vector2(25, -1.2), Vector2(30, 0), Vector2(25, 1.2)]
const SOCKET := Rect2(15, -2.5, 8, 5)
## Where the edge runs along the haft, for the trail.
const EDGE_ROOT := 11.0
const EDGE_TIP := 26.0

var player: Player
var trail: BladeTrail


static func attach(to: Player) -> void:
	var axe := AxeFx.new()
	axe.player = to
	axe.z_index = 2
	axe.trail = BladeTrail.new()
	axe.trail.z_index = 2
	to.add_child(axe)
	to.add_child(axe.trail)


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"axe" and not player.is_dead() and player.motor.state != &"roll"
	if not visible:
		trail.sample(self, false, 0.0, 0.0, Color.WHITE)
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
	trail.sample(self, moves.busy() and moves.falling(), EDGE_ROOT, EDGE_TIP, Weapons.level_data(&"axe", player.arsenal.level(&"axe")).color)
	queue_redraw()


func _draw() -> void:
	var tint: Color = Weapons.level_data(&"axe", player.arsenal.level(&"axe")).color
	var iron := IRON.lerp(Color(tint.r, tint.g, tint.b).clamp(), 0.15)
	iron.a = 1.0
	var moves := player.moveset() as AxeMoves
	var falling := moves != null and moves.busy() and moves.falling()
	draw_line(Vector2(HAFT_FROM, 0), Vector2(HAFT_TO, 0), OUTLINE, 4.0)
	draw_line(Vector2(HAFT_FROM, 0), Vector2(HAFT_TO, 0), HAFT, 2.0)
	draw_line(Vector2(HAFT_FROM, -0.5), Vector2(HAFT_TO, -0.5), HAFT.lightened(0.25), 1.0)
	draw_line(Vector2(HAFT_FROM, 0), Vector2(-1, 0), LEATHER, 2.2)  # the grip
	for x in [-7.0, -5.0, -3.0]:
		draw_line(Vector2(x, -1.2), Vector2(x + 1.2, 1.2), HAFT_DARK, 1.0)
	for x in [1.0, 7.0, 13.0]:  # bronze bands
		draw_line(Vector2(x, -1.6), Vector2(x, 1.6), BRONZE, 2.0)
	draw_circle(Vector2(HAFT_FROM, 0), 2.0, OUTLINE)
	draw_circle(Vector2(HAFT_FROM, 0), 1.3, BRONZE)  # pommel
	_outlined(PackedVector2Array(POINT), iron.lightened(0.2))
	_outlined(PackedVector2Array(SPIKE), iron)
	var blade := PackedVector2Array(BLADE)
	_outlined(blade, iron)
	# Light on the flat near the haft, the bright edge round the outside, the engraved vein.
	draw_colored_polygon(PackedVector2Array([Vector2(16, 2), Vector2(14.5, 5.5), Vector2(15, 9), Vector2(18, 6), Vector2(21, 2)]), iron.lightened(0.3))
	draw_polyline(blade.slice(EDGE_FROM, EDGE_TO + 1), EDGE, 1.2)
	draw_polyline(PackedVector2Array(VEIN), Color(tint, 1.0 if falling else 0.5), 1.0)
	draw_rect(SOCKET.grow(0.8), OUTLINE)
	draw_rect(SOCKET, BRONZE.darkened(0.2))
	draw_circle(SOCKET.get_center(), 1.1, Color(tint, 1.0))  # the stone


func _outlined(shape: PackedVector2Array, fill: Color) -> void:
	draw_polyline(shape + PackedVector2Array([shape[0]]), OUTLINE, 1.8)
	draw_colored_polygon(shape, fill)
