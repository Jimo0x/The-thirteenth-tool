class_name Enemy
extends CharacterBody2D
## At zero hp an enemy is stunned and sheds a ShadowWisp; it dies when the stun ends or the
## wisp is absorbed, whichever comes first.

const WISP_SCENE := preload("res://scenes/combat/shadow_wisp.tscn")

@export var stolen_power: StringName

var health := Health.new()
var state := &"patrol"
var contact_damage := 1

var _stun_left := 0.0
var _dying := false
var _dead := false

@onready var _contact: Area2D = $Contact


func _init() -> void:
	collision_layer = 8
	collision_mask = 1
	add_to_group(&"enemy")


func take_hit(damage: int, _from_x: float) -> void:
	if _dying:
		return
	# Not Health.damage(): its invulnerability frames would swallow consecutive swings.
	health.hp = maxi(0, health.hp - damage)
	if health.is_dead():
		_dying = true
		_start_stun(Tuning.STEAL.stun_time)
		_shed_wisp()


## A flash stun: the enemy resumes afterwards unless it was already dying.
func stun(seconds: float) -> void:
	if state == &"stunned":
		return
	_start_stun(seconds)


func _physics_process(delta: float) -> void:
	if state == &"stunned":
		_stun_left -= delta
		if _stun_left <= 0.0:
			_end_stun()
	else:
		_hurt_overlapping_player()
	velocity.x = 0.0 if state == &"stunned" else _walk_velocity()
	velocity.y += Tuning.PHYS.gravity * delta
	move_and_slide()


## Horizontal velocity while not stunned.
func _walk_velocity() -> float:
	return 0.0


func _stunned_changed(_stunned: bool) -> void:
	pass


func _start_stun(seconds: float) -> void:
	state = &"stunned"
	_stun_left = seconds
	_stunned_changed(true)


func _end_stun() -> void:
	if _dying:
		_die()
		return
	state = &"patrol"
	_stunned_changed(false)


func _shed_wisp() -> void:
	var wisp: ShadowWisp = WISP_SCENE.instantiate()
	wisp.power = stolen_power
	wisp.position = position
	wisp.absorbed.connect(_die)
	get_parent().add_child(wisp)


func _die() -> void:
	if _dead:
		return
	_dead = true
	queue_free()


func _hurt_overlapping_player() -> void:
	for body in _contact.get_overlapping_bodies():
		if body is Player:
			body.hurt(contact_damage, global_position.x)
