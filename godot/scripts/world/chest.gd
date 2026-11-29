class_name Chest
extends Area2D
## A reliquary chest holding a room's treasure (a Pickup): struck open, its lid flies back and the
## treasure rises out of it for her to take. Empty for good once the treasure is hers.

const SHUT := preload("res://assets/loot/chest_closed.png")
const OPEN := preload("res://assets/loot/chest_open.png")
const RISE := 14.0
## Where the treasure settles, above the floor: at her hand, so she takes it walking by.
const HAND := 20.0

## What it holds: the Pickup's kind and id (see Pickup).
var kind := &"tear"
var id := ""
var _sprite := Sprite2D.new()
var _open := false


func _ready() -> void:
	collision_layer = Combat.ENEMY  # where the weapons look for things to strike
	collision_mask = 0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(SHUT.get_size())
	shape.position.y = Room.TILE / 2.0 - SHUT.get_height() / 2.0
	add_child(shape)
	_sprite.texture = SHUT
	_sprite.offset.y = Room.TILE / 2.0 - SHUT.get_height() / 2.0
	add_child(_sprite)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and id in player.arsenal.found:
		_open = true
		_sprite.texture = OPEN


func take_hit(_damage: int, _from_x: float) -> void:
	if _open:
		return
	_open = true
	_sprite.texture = OPEN
	var top := global_position + Vector2(0, Room.TILE / 2.0 - SHUT.get_height())
	ImpactFx.spawn(get_parent(), top, Pickup.LOOKS[kind].color, 18.0)
	Sound.play(&"slam", 0.1, -8.0)
	Sound.play(&"coin")
	GameFeel.shake(2.0, 0.15)
	var treasure := Pickup.new()
	treasure.kind = kind
	treasure.id = id
	get_parent().add_child(treasure)
	treasure.global_position = top
	var floor_y := global_position.y + Room.TILE / 2.0
	var leap := treasure.create_tween()
	leap.tween_property(treasure, "global_position:y", top.y - RISE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	leap.tween_property(treasure, "global_position:y", floor_y - HAND, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
