class_name GraveHand
extends Node2D
## The Cocher's dead answer him: the earth cracks and glows for `warning` seconds, then a bony hand
## bursts up out of it, grasps at whatever stands there, and sinks back.

const DAMAGE := 14
const REACH := Rect2(-10, -34, 20, 34)
const RISE := 0.12
const HOLD := 0.45
const SINK := 0.25
const BONE := Color("#d9c48e")
const BONE_SHADE := Color("#8a7346")
const JOINT := Color("#4a3a22")
const SLEEVE := Color("#2b2430")
const OUTLINE := Color("#08070b")
const EARTH := Color("#3a2e26")

var warning := 0.7
var tint := Color(0.5, 1.6, 2.6)
var _age := 0.0
var _hit := false
var _glow: PointLight2D


## `feet` is the point on the floor it bursts from.
static func rise(parent: Node, feet: Vector2, warn_for: float, color: Color) -> GraveHand:
	var hand := GraveHand.new()
	hand.warning = warn_for
	hand.tint = color
	hand.z_index = 4
	parent.add_child(hand)
	hand.global_position = feet
	return hand


func _ready() -> void:
	_glow = PointLight2D.new()
	_glow.texture = Ambience.light_texture()
	_glow.color = (tint / 2.6).clamp()
	_glow.texture_scale = 0.3
	_glow.energy = 0.0
	_glow.position = Vector2(0, -6)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	var was_under := _age < warning
	_age += delta
	queue_redraw()
	if _age < warning:
		_glow.energy = 1.2 * _age / warning
		return
	_glow.energy = maxf(0.0, _glow.energy - delta * 4.0)  # the glow was the grave's, not the bone's
	if was_under:
		ImpactFx.spawn(get_parent(), global_position, EARTH.lightened(0.4), 16.0)
		Dust.spawn(get_parent(), global_position, &"land")
		Sound.play(&"punch", 0.2, -4.0)
	if _age >= warning + RISE + HOLD + SINK:
		queue_free()
		return
	if _hit or _age > warning + RISE + HOLD:
		return
	for target in Combat.overlapping(self, Rect2(global_position + REACH.position * Vector2(1, _height()), REACH.size * Vector2(1, _height())), Combat.PLAYER):
		if target is Player:
			_hit = true
			target.hurt(DAMAGE, global_position.x, self)


## 0 under the earth, 1 fully out.
func _height() -> float:
	var out := _age - warning
	if out < 0.0:
		return 0.0
	if out < RISE:
		return out / RISE
	if out < RISE + HOLD:
		return 1.0
	return clampf(1.0 - (out - RISE - HOLD) / SINK, 0.0, 1.0)


func _draw() -> void:
	# The cracked, glowing grave it comes out of.
	var pulse := 0.5 + 0.5 * sin(_age * 24.0)
	draw_rect(Rect2(-12, -1, 24, 3), EARTH)
	for i in 5:
		var x := -10.0 + i * 5.0
		draw_line(Vector2(x, 1), Vector2(x + 2.0 * sin(i * 1.7), -2), Color(tint, 0.4 + 0.5 * pulse), 1.0)
	var height := _height()
	if height <= 0.0:
		return
	# The hand, clawed fingers spread to grasp, stretching up out of the earth as it rises.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, height))
	# Two forearm bones in the rag of a sleeve.
	var sleeve := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -9), Vector2(-3, -7), Vector2(-1, -11), Vector2(1, -8), Vector2(4, -10), Vector2(5, 0)])
	draw_polyline(sleeve + PackedVector2Array([sleeve[0]]), OUTLINE, 1.6)
	draw_colored_polygon(sleeve, SLEEVE)
	for x in [-1.8, 1.8]:
		draw_line(Vector2(x, -8), Vector2(x * 1.3, -16), OUTLINE, 3.0)
		draw_line(Vector2(x, -8), Vector2(x * 1.3, -16), BONE_SHADE if x < 0.0 else BONE, 1.6)
	draw_circle(Vector2(0, -16.5), 2.0, JOINT)  # the wrist
	var palm := PackedVector2Array([Vector2(-6, -16), Vector2(-7, -23), Vector2(7, -23), Vector2(6, -16)])
	draw_polyline(palm + PackedVector2Array([palm[0]]), OUTLINE, 1.6)
	draw_colored_polygon(palm, BONE)
	for finger in [[-6.0, -0.5], [-2.0, -0.15], [2.0, 0.15], [6.0, 0.5]]:
		var root := Vector2(finger[0], -23)
		var knuckle: Vector2 = root + Vector2.from_angle(-PI / 2.0 + finger[1]) * 6.0
		var tip: Vector2 = knuckle + Vector2.from_angle(-PI / 2.0 + finger[1] * 2.5) * 5.0
		draw_polyline(PackedVector2Array([root, knuckle, tip]), OUTLINE, 3.0)
		draw_polyline(PackedVector2Array([root, knuckle, tip]), BONE, 1.6)
		draw_rect(Rect2(knuckle - Vector2(0.5, 0.5), Vector2(1, 1)), JOINT)
	draw_line(Vector2(-7, -18), Vector2(-11, -24), OUTLINE, 3.0)  # the thumb
	draw_line(Vector2(-7, -18), Vector2(-11, -24), BONE, 1.6)
	draw_set_transform(Vector2.ZERO)
