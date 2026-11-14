class_name RoomExit
extends Area2D

signal entered(target_room: String, target_spawn: StringName)

@export_file("*.tscn") var target_room: String
@export var target_spawn: StringName = &"start"


func _ready() -> void:
	body_entered.connect(func(_body: Node2D) -> void: entered.emit(target_room, target_spawn))
