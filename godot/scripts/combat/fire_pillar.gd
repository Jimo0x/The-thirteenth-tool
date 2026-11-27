class_name FirePillar
extends Node2D
## A column of fire: a glowing mark on the floor for `warning` seconds, then a pillar that burns
## anything standing in it for a moment.

const WIDTH := 22.0
const HEIGHT := 120.0
const BURN_TIME := 0.6
const DAMAGE := 18
const STRIP := preload("res://assets/gothicvania/hell_beast/burn.png")
const STRIP_FRAMES := 6
const COLOR := Color(2.4, 1.0, 0.3)

var warning := 0.8
var tint := COLOR
var _age := 0.0
var _hit := false
var _pillar: Sprite2D
var _glow: PointLight2D


## `feet` is the point on the floor where it rises.
static func raise(parent: Node, feet: Vector2, warn_for: float, color := COLOR) -> FirePillar:
	var pillar := FirePillar.new()
	pillar.warning = warn_for
	pillar.tint = color
	pillar.z_index = 4
	parent.add_child(pillar)
	pillar.global_position = feet
	return pillar


func _ready() -> void:
	_glow = PointLight2D.new()
	_glow.texture = Ambience.light_texture()
	_glow.color = (tint / 2.4).clamp()
	_glow.texture_scale = 0.4
	_glow.energy = 0.0
	_glow.position = Vector2(0, -20)
	add_child(_glow)
	_pillar = Sprite2D.new()
	_pillar.texture = STRIP
	_pillar.hframes = STRIP_FRAMES
	_pillar.frame = 4
	_pillar.centered = false
	_pillar.offset = Vector2(-STRIP.get_width() / STRIP_FRAMES / 2.0, -STRIP.get_height())
	_pillar.material = Combat.additive()
	# The strip is drawn in fire; another colour is reached channel by channel from it.
	_pillar.modulate = Color(tint.r / COLOR.r, tint.g / COLOR.g, tint.b / COLOR.b)
	_pillar.visible = false
	add_child(_pillar)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < warning:
		_glow.energy = 0.4 + 1.2 * _age / warning
		queue_redraw()
		return
	if _age >= warning + BURN_TIME:
		queue_free()
		return
	if not _pillar.visible:
		_pillar.visible = true
		_glow.energy = 2.0
		_glow.texture_scale = 0.8
		GameFeel.shake(3.0, 0.2)
		Sound.play(&"fire", 0.15, -3.0)
		queue_redraw()
	_pillar.frame = 4 + int(_age * 12.0) % 2
	if _hit:
		return
	for target in Combat.overlapping(self, Rect2(global_position - Vector2(WIDTH / 2.0, HEIGHT), Vector2(WIDTH, HEIGHT)), Combat.PLAYER):
		if target is Player:
			_hit = true
			target.hurt(DAMAGE, global_position.x, self)


func _draw() -> void:
	if _age >= warning:
		return
	var pulse := 0.5 + 0.5 * sin(_age * 30.0)
	draw_rect(Rect2(-WIDTH / 2.0, -2, WIDTH, 2), Color(tint, 0.5 + 0.5 * pulse))
	draw_rect(Rect2(-WIDTH / 2.0, -HEIGHT * _age / warning * 0.15, WIDTH, 1), Color(tint, 0.3))
