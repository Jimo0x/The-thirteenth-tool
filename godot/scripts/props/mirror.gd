class_name Mirror
extends Area2D
## Re-emits the light that reaches it as a cone along its angle. It sits on the enemy
## physics layer with take_hit() so the player's attack hitbox rotates it like it hits an
## enemy; it is not a body, so enemy AI never sees it.

@export var angle_step := PI / 4

var _angle := 0.0

@onready var _light: LightSource = $Light


func _ready() -> void:
	_light.enabled = false


func take_hit(_damage: int, _from_x: float) -> void:
	_angle += angle_step
	_light.direction = Vector2.RIGHT.rotated(_angle)


func _physics_process(_delta: float) -> void:
	var room := _room()
	var shadow_world: ShadowWorld = room.get_node("ShadowWorld")
	var others: Array[LightSource] = []
	var reach := Rect2(global_position, Vector2.ZERO)
	for light in shadow_world.lights():
		if light != _light:
			others.append(light)
			reach = reach.expand(light.global_position)
	var occluders := LightExposure.occluders(room, reach)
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


func _room() -> Room:
	var node := get_parent()
	while not node is Room:
		node = node.get_parent()
	return node
