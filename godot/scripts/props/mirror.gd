class_name Mirror
extends Area2D
## Re-emits the light that reaches it as a cone along its angle. It sits on the enemy
## physics layer with take_hit() so the player's attack hitbox rotates it like it hits an
## enemy; it is not a body, so enemy AI never sees it.

@export var angle_step := PI / 4
## Radians, clockwise from facing right (y points down).
@export var initial_angle := 0.0

var _room: Room

@onready var _angle := initial_angle
@onready var _light: LightSource = $Light
@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	_light.enabled = false
	_face(_angle)
	_room = _find_room()
	if _room == null:
		push_error("Mirror %s is not inside a Room, so it cannot be lit. Place it under the room's root node." % get_path())
		set_physics_process(false)


func take_hit(_damage: int, _from_x: float) -> void:
	_face(_angle + angle_step)


## The sprite turns with the beam so the player sees where it points.
func _face(angle: float) -> void:
	_angle = angle
	_light.direction = Vector2.RIGHT.rotated(_angle)
	_sprite.rotation = _angle


func _physics_process(_delta: float) -> void:
	var shadow_world: ShadowWorld = _room.get_node("ShadowWorld")
	var others: Array[LightSource] = []
	var reach := Rect2(global_position, Vector2.ZERO)
	for light in shadow_world.lights():
		# Mirror chains would latch each other on, so only real lamps light a mirror.
		if not light.get_parent() is Mirror:
			others.append(light)
			reach = reach.expand(light.global_position)
	var occluders := LightExposure.occluders(_room, reach)
	var nearest: LightSource
	for light in others:
		if not LightExposure.is_lit(global_position, [LightExposure.from_node(light)] as Array[Dictionary], occluders):
			continue
		if nearest == null or light.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = light
	# Assigning only on change: every assignment makes the ShadowWorld recompute.
	if nearest != null and _light.z != nearest.z:
		_light.z = nearest.z
	var lit := nearest != null
	if _light.enabled != lit:
		_light.enabled = lit


func _find_room() -> Room:
	var node := get_parent()
	while node != null and not node is Room:
		node = node.get_parent()
	return node
