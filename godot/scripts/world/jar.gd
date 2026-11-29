class_name Jar
extends Area2D
## A clay jar standing about: one blow breaks it into shards and a few pieces of bell bronze.
## Broken for good, so the bronze is found once and not farmed.

const LOOK := preload("res://assets/loot/jar.png")
const BRONZE := 3
const SHARD := Color(0.8, 0.45, 0.3)

## "jar:room_id:x:y", set by Room, kept in Arsenal.found once broken.
var id := ""


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and id in player.arsenal.found:
		queue_free()
		return
	collision_layer = Combat.ENEMY
	collision_mask = 0
	var lift := Room.TILE / 2.0 - LOOK.get_height() / 2.0
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(LOOK.get_size())
	shape.position.y = lift
	add_child(shape)
	var sprite := Sprite2D.new()
	sprite.texture = LOOK
	sprite.offset.y = lift
	add_child(sprite)


func take_hit(_damage: int, _from_x: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.arsenal.collect(id)
	ImpactFx.spawn(get_parent(), global_position, SHARD, 14.0)
	Dust.spawn(get_parent(), global_position + Vector2(0, Room.TILE / 2.0), &"land")
	BronzeCoin.scatter(get_parent(), global_position, BRONZE)
	Sound.play(&"hit", 0.2, -4.0)
	queue_free()
