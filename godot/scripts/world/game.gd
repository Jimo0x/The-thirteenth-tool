class_name Game
extends Node

const START_ROOM := "res://scenes/rooms/douves_01.tscn"

var room: Room

@onready var player: Player = $Player


func _ready() -> void:
	player.death_finished.connect(_respawn)
	load_room(START_ROOM, &"start")


## Until the hub exists, dying replays the room from its scene: enemies are back as
## they were.
func _respawn() -> void:
	load_room(room.scene_file_path, &"start")
	player.respawn_at(room.spawn_position(&"start"))


func load_room(path: String, spawn: StringName) -> void:
	if room != null:
		remove_child(room)
		room.queue_free()
	room = load(path).instantiate()
	player.room = room
	add_child(room)
	move_child(room, 0)
	player.global_position = room.spawn_position(spawn)
	player.set_camera_limits(room.bounds)
	Sound.music(room.music)
	player.snap_camera()
	for exit in room.find_children("*", "RoomExit"):
		exit.entered.connect(load_room, CONNECT_DEFERRED)
		exit.ignore_until_left()
