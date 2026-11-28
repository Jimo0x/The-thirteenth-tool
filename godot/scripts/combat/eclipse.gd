class_name Eclipse
extends Node2D
## The Prieur puts out the light: night closes in on Ysolde until only a small circle round her is
## left, holds for `lasts` seconds, then lifts.

const HOLE := 60.0
const REACH := 900.0
const FALL := 0.6

var lasts := 5.0
var _age := 0.0
var _player: Player


static func cast(parent: Node, on: Player, duration: float) -> Eclipse:
	var eclipse := Eclipse.new()
	eclipse.lasts = duration
	eclipse._player = on
	eclipse.z_index = 50
	parent.add_child(eclipse)
	Sound.play(&"slam", 0.0, -6.0)
	return eclipse


func _process(delta: float) -> void:
	_age += delta
	if _age >= lasts or not is_instance_valid(_player):
		queue_free()
		return
	global_position = _player.global_position
	queue_redraw()


func _draw() -> void:
	var dark := clampf(minf(_age / FALL, (lasts - _age) / FALL), 0.0, 1.0)
	var hole := lerpf(REACH, HOLE, dark)
	# A wide ring of night; its inner edge in soft steps so the circle of light breathes.
	draw_arc(Vector2.ZERO, (hole + REACH) / 2.0 + 20.0, 0.0, TAU, 48, Color(0.01, 0.0, 0.03, 0.94 * dark), REACH - hole + 40.0)
	for i in 4:
		draw_arc(Vector2.ZERO, hole - i * 5.0 + 2.5 * sin(_age * 3.0), 0.0, TAU, 40, Color(0.01, 0.0, 0.03, 0.25 * dark), 5.0)
