class_name Torch
extends Node2D
## A wall torch: a flickering warm light, a flame and rising embers. Its energy goes above 1 so
## the glow pass blooms it.

const COLOR := Color(1.0, 0.62, 0.3)
const ENERGY := 1.3
const FLICKER := 0.18
const RADIUS_SCALE := 0.75

var _light := PointLight2D.new()
var _time := randf() * TAU


func _ready() -> void:
	_light.texture = Ambience.light_texture()
	_light.texture_scale = RADIUS_SCALE
	_light.color = COLOR
	_light.energy = ENERGY
	_light.shadow_enabled = false
	add_child(_light)
	add_child(_flame())
	add_child(_embers())


func _process(delta: float) -> void:
	_time += delta
	_light.energy = ENERGY + FLICKER * (sin(_time * 11.0) * 0.6 + sin(_time * 23.0) * 0.4)


func _flame() -> CPUParticles2D:
	var flame := CPUParticles2D.new()
	flame.amount = 14
	flame.lifetime = 0.45
	flame.direction = Vector2.UP
	flame.spread = 12.0
	flame.gravity = Vector2(0, -40)
	flame.initial_velocity_min = 6.0
	flame.initial_velocity_max = 14.0
	flame.scale_amount_min = 0.5
	flame.scale_amount_max = 0.9
	flame.texture = Ambience.soft_dot()
	flame.color_ramp = Gradient.new()
	flame.color_ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	flame.color_ramp.colors = PackedColorArray([Color(2.0, 1.7, 1.0), Color(1.6, 0.6, 0.15), Color(0.6, 0.1, 0.05, 0.0)])
	return flame


func _embers() -> CPUParticles2D:
	var embers := CPUParticles2D.new()
	embers.amount = 6
	embers.lifetime = 1.6
	embers.direction = Vector2.UP
	embers.spread = 35.0
	embers.gravity = Vector2(0, -15)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 25.0
	embers.color = Color(1.8, 0.8, 0.3)
	embers.color_ramp = Gradient.new()
	embers.color_ramp.set_color(0, Color.WHITE)
	embers.color_ramp.set_color(1, Color(1, 1, 1, 0))
	return embers
