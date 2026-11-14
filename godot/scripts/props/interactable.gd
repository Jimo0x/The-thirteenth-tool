class_name Interactable
extends Area2D
## Something the player can use by pressing up while overlapping it.

signal interacted(by: Player)


func _init() -> void:
	collision_layer = 0
	collision_mask = 2  # the player
	add_to_group(&"interactable")
