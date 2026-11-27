class_name CoilFx
extends Node2D
## The Lacot coiled at Ysolde's hip while it is the weapon out and not in flight: three loops of
## cord and its bronze hook, in the level's colour.

const OUTLINE := Color("#08070b")
const HOOK := Color("#c08a3e")

var player: Player


static func attach(to: Player) -> void:
	var coil := CoilFx.new()
	coil.player = to
	coil.z_index = 3
	to.add_child(coil)


func _process(_delta: float) -> void:
	visible = player.arsenal.weapon() == &"lacot" and not player.is_dead() and player.motor.state != &"roll" and not player.moveset().busy()
	if visible:
		position = Vector2(-3 * player.motor.facing, 3)
		scale.x = player.motor.facing
		queue_redraw()


func _draw() -> void:
	var tint: Color = Weapons.level_data(&"lacot", player.arsenal.level(&"lacot")).color
	for i in 3:
		var at := Vector2(i * 1.5 - 1.5, i * 0.8)
		draw_arc(at, 4.0 - i * 0.6, 0.0, TAU, 14, OUTLINE, 3.0)
		draw_arc(at, 4.0 - i * 0.6, 0.0, TAU, 14, tint.clamp().darkened(0.15 * i), 1.5)
	draw_line(Vector2(3, 3), Vector2(6, 8), OUTLINE, 3.0)
	draw_line(Vector2(3, 3), Vector2(6, 8), tint.clamp(), 1.5)
	draw_arc(Vector2(7, 9), 2.0, -PI / 2.0, PI, 6, HOOK, 1.5)
