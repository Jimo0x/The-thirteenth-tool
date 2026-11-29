class_name RoomExit
extends Area2D

signal entered(target_room: String, target_spawn: StringName)

@export_file("*.tscn") var target_room: String
@export var target_spawn: StringName = &"start"
## A boss of BossRemains.PARTS whose power she must have taken to pass: until then the way is
## chained, so each zone is done before the next opens.
@export var requires: StringName

const CHAIN := Color(0.55, 0.5, 0.5)
const SEAL := Color(0.45, 0.08, 0.1)
const NOTICE_WIDTH := 180.0
const NOTICE_TIME := 3.0

var _ignoring := false
var _chained := false
var _notice: Label


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(func(_body: Node2D) -> void: _ignoring = false)
	if requires != &"":
		_show_chains.call_deferred()


## The player may not be in the tree before her room is.
func _show_chains() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_chained = player != null and _refusal(player.arsenal) != ""
	queue_redraw()


## Two chains crossed over the way, a wax seal where they meet.
func _draw() -> void:
	if not _chained:
		return
	var half: Vector2 = ($Shape.shape as RectangleShape2D).size / 2.0
	for corner in [Vector2(-1, -1), Vector2(1, -1)]:
		var from: Vector2 = half * corner
		for i in 9:
			draw_circle(from.lerp(-from, i / 8.0), 2.0, CHAIN, false, 1.0)
	draw_circle(Vector2.ZERO, 4.5, SEAL)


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
	if body is Player:
		var refusal := _refusal(body.arsenal)
		if refusal != "":
			_turn_back(body, refusal)
			return
	entered.emit(target_room, target_spawn)


## Why the way is shut to her, or "" if it is open. The Beffroi's door is chained while a boss of
## the night still stands; a chained exit, while she lacks the power it asks for.
func _refusal(arsenal: Arsenal) -> String:
	if target_room == BossRemains.FINAL_ROOM:
		var left := BossRemains.guardians_left(arsenal)
		return "" if left.is_empty() else "Le Beffroi est scellé. Debout encore : %s." % ", ".join(left)
	if requires == &"":
		return ""
	var part: Dictionary = BossRemains.PARTS[requires]
	if part.ability in arsenal.found:
		return ""
	# Translated before the capital is dropped: the lowered name is no longer a key.
	var origin := Lang.t(part.origin)
	return "Les chaînes tiennent.\nIl te faut : %s, %s." % [Lang.t(part.title), origin[0].to_lower() + origin.substr(1)]


func _turn_back(player: Player, message: String) -> void:
	var away := signf(player.global_position.x - global_position.x)
	player.global_position.x += (away if away != 0.0 else -1.0) * 20.0
	player.velocity.x = 0.0
	_show_notice(player.global_position, message)
	Sound.play(&"slam", 0.1, -10.0)


## Why she was sent back, above her and kept inside the room, long enough to be read.
func _show_notice(at: Vector2, message: String) -> void:
	if is_instance_valid(_notice):
		_notice.queue_free()
	_notice = Label.new()
	_notice.text = message
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.custom_minimum_size.x = NOTICE_WIDTH
	_notice.add_theme_font_size_override(&"font_size", 9)
	_notice.modulate = Color(1.6, 1.3, 0.9)
	_notice.z_index = 20
	var room := get_parent() as Room
	room.add_child(_notice)
	_notice.position = Vector2(clampf(at.x - NOTICE_WIDTH / 2.0, 4.0, room.bounds.size.x - NOTICE_WIDTH - 4.0), at.y - 72.0)
	var fade := _notice.create_tween()
	fade.tween_property(_notice, "modulate:a", 0.0, 0.5).set_delay(NOTICE_TIME)
	fade.tween_callback(_notice.queue_free)


## A boss's gates are down: no way out of the room, whatever slips past the bars, until it falls.
func sealed() -> bool:
	return get_parent().find_children("*", "Gate", false, false).any(func(gate: Gate) -> bool: return not gate.is_open())
