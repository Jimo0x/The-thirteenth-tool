class_name Afterimage
extends Sprite2D
## A pale copy of the player's current frame, left behind by a dash; fades and frees itself.

const LIFETIME := 0.25
const TINT := Color("#bfefff", 0.5)
# Modulate cannot lighten a black silhouette, so a shader paints it in the tint instead.
const SHADER := "shader_type canvas_item;\nuniform vec4 tint : source_color;\nvoid fragment() {\n\tCOLOR = vec4(tint.rgb, tint.a * COLOR.a);\n}\n"

static var _material: ShaderMaterial

var _age := 0.0


static func spawn(parent: Node, sprite: AnimatedSprite2D) -> Afterimage:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = SHADER
		_material.set_shader_parameter(&"tint", TINT)
	var image := Afterimage.new()
	image.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	image.centered = sprite.centered
	image.offset = sprite.offset
	image.flip_h = sprite.flip_h
	image.material = _material
	image.z_index = -1  # behind the player who left it
	parent.add_child(image)
	image.global_transform = sprite.global_transform
	return image


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	modulate.a = 1.0 - _age / LIFETIME
