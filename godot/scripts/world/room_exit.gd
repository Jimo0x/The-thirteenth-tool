class_name RoomExit
extends Area2D

signal entered(target_room: String, target_spawn: StringName)

@export_file("*.tscn") var target_room: String
@export var target_spawn: StringName = &"start"

var _ignoring := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(func(_body: Node2D) -> void: _ignoring = false)


## For a player arriving on top of this exit: stay silent until they walk out of it.
func ignore_until_left() -> void:
	_ignoring = true
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame  # overlaps are only known after the physics server stepped
	if is_inside_tree() and get_overlapping_bodies().is_empty():
		_ignoring = false


func _on_body_entered(body: Node2D) -> void:
	if _ignoring or sealed():
		return
	if target_room == BossRemains.FINAL_ROOM and body is Player:
		var left := BossRemains.guardians_left(body.arsenal)
		if not left.is_empty():
			_turn_back(body, left)
			return
	entered.emit(target_room, target_spawn)


## The Beffroi's door is chained while a boss of the night still stands: she is sent back.
func _turn_back(player: Player, left: Array[String]) -> void:
	var away := signf(player.global_position.x - global_position.x)
	player.global_position.x += (away if away != 0.0 else -1.0) * 20.0
	player.velocity.x = 0.0
	FloatingText.spawn(get_parent(), player.global_position + Vector2(0, -44), "Le Beffroi est scellé. Debout encore : %s." % ", ".join(left), Color(1.6, 1.3, 0.9), 10)
	Sound.play(&"slam", 0.1, -10.0)


## A boss's gates are down: no way out of the room, whatever slips past the bars, until it falls.
func sealed() -> bool:
	return get_parent().find_children("*", "Gate", false, false).any(func(gate: Gate) -> bool: return not gate.is_open())
