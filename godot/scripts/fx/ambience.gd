class_name Ambience
extends RefCounted
## Shared looks for lights and particles: soft round textures and the floating dust of a room.

const DUST_COLOR := Color(0.75, 0.85, 0.8, 0.35)
const DUST_PER_SCREEN := 40
const SCREEN_AREA := 480.0 * 270.0

static var _soft: GradientTexture2D
static var _light: GradientTexture2D


## A small soft dot for particles.
static func soft_dot() -> GradientTexture2D:
	if _soft == null:
		_soft = _radial(8, Color.WHITE)
	return _soft


## The falloff of every point light.
static func light_texture() -> GradientTexture2D:
	if _light == null:
		_light = _radial(256, Color.WHITE)
	return _light


static func _radial(size: int, color: Color) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = size
	texture.height = size
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, color)
	texture.gradient.set_color(1, Color(color, 0.0))
	return texture


## Motes drifting through the whole room, thicker in bigger rooms.
static func dust(room_size: Vector2) -> CPUParticles2D:
	var dust := CPUParticles2D.new()
	dust.name = "Dust"
	dust.amount = maxi(8, int(DUST_PER_SCREEN * room_size.x * room_size.y / SCREEN_AREA))
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.position = room_size / 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = room_size / 2.0
	dust.direction = Vector2(1, -0.3)
	dust.spread = 60.0
	dust.gravity = Vector2(0, -2)
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 7.0
	dust.scale_amount_min = 0.15
	dust.scale_amount_max = 0.4
	dust.texture = soft_dot()
	dust.color = DUST_COLOR
	dust.color_ramp = Gradient.new()
	dust.color_ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	dust.color_ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	dust.z_index = 2
	return dust
