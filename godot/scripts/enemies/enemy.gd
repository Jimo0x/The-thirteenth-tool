class_name Enemy
extends CharacterBody2D
## A Redite: takes hits with a white flash and a shove, hurts the player on contact, and bursts
## into sparks at zero hp.

const FLASH_TIME := 0.1
const HIT_SHOVE := 90.0
const SHOVE_DECAY := 600.0
const FLASH_SHADER := "shader_type canvas_item;\nuniform float flash = 0.0;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(mix(c.rgb, vec3(1.6), flash), c.a);\n}\n"
const DEATH_SPARK := preload("res://assets/gothicvania/fx/spark.png")

static var _flash_shader: Shader

@export var max_hp := 30
@export var contact_damage := 12

var health := Health.new()
var _shove := 0.0
var _flash_left := 0.0
var _dead := false

@onready var _contact: Area2D = $Contact
@onready var _sprite: AnimatedSprite2D = $Sprite


func _init() -> void:
	collision_layer = 8
	collision_mask = 1
	add_to_group(&"enemy")


func _ready() -> void:
	var glow := get_node_or_null(^"Glow") as PointLight2D
	if glow != null:
		glow.texture = Ambience.light_texture()
	health.max_hp = max_hp
	health.hp = max_hp
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	_sprite.material = ShaderMaterial.new()
	_sprite.material.shader = _flash_shader


func take_hit(damage: int, from_x: float) -> void:
	if _dead:
		return
	# Not Health.damage(): its invulnerability frames would swallow a combo.
	health.hp = maxi(0, health.hp - damage)
	_flash_left = FLASH_TIME
	_shove = signf(global_position.x - from_x) * HIT_SHOVE
	_on_hit()
	if health.is_dead():
		_die()


func is_dead() -> bool:
	return _dead


func _physics_process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	_sprite.material.set_shader_parameter(&"flash", 1.0 if _flash_left > 0.0 else 0.0)
	_shove = move_toward(_shove, 0.0, SHOVE_DECAY * delta)
	_think(delta)
	velocity.x = _walk_velocity() + _shove
	velocity.y += Tuning.PHYS.gravity * delta
	move_and_slide()
	_hurt_overlapping_player()


## Per-frame decisions of a subclass.
func _think(_delta: float) -> void:
	pass


## Horizontal velocity the subclass wants this frame.
func _walk_velocity() -> float:
	return 0.0


func _on_hit() -> void:
	pass


func _die() -> void:
	_dead = true
	var burst := Sprite2D.new()
	burst.texture = DEATH_SPARK
	burst.hframes = 7
	burst.scale = Vector2(2, 2)
	burst.modulate = Color(1.6, 1.3, 1.0)
	burst.global_position = global_position
	get_parent().add_child(burst)
	var tween := burst.create_tween()
	tween.tween_property(burst, "frame", 6, 0.3)
	tween.tween_callback(burst.queue_free)
	queue_free()


func _hurt_overlapping_player() -> void:
	for body in _contact.get_overlapping_bodies():
		if body is Player:
			body.hurt(contact_damage, global_position.x)
