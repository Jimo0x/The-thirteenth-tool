class_name PortableLantern
extends Interactable

const CARRY_OFFSET := Vector2(0, -18)

var _carrier: Player
var _home: Node
var _shadow_world: ShadowWorld

@onready var _light: LightSource = $Light


func _ready() -> void:
	interacted.connect(_on_interacted)


func _on_interacted(by: Player) -> void:
	if _carrier == null:
		_pick_up(by)
	else:
		_put_down()


## A carried lantern stays with its room: leaving frees the room, and the room
## scene brings the lantern back at its spawn.
func _physics_process(_delta: float) -> void:
	if _carrier != null and _carrier.room != _shadow_world.get_parent():
		queue_free()


func _pick_up(by: Player) -> void:
	_carrier = by
	_home = get_parent()
	_shadow_world = by.room.get_node("ShadowWorld")
	reparent(by, false)
	position = CARRY_OFFSET
	# Leaving the room's subtree untracked the light; it is not a room descendant now.
	_shadow_world.register_light(_light)


func _put_down() -> void:
	var feet := _carrier.global_position + Vector2(0, Player.BODY_SIZE.y / 2.0)
	_carrier = null
	reparent(_home, false)
	global_position = feet
