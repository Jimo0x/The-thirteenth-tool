class_name ShadowWorld
extends Node2D
## One per room. Projects every caster in reach of every enabled light onto the
## screen and makes the result solid for the player.

const SHADOW_LAYER := 1 << 2
const SHADOW_COLOR := Color.BLACK
## Behind the tiles: shadows fall on the screen, not on the play plane.
const SCREEN_Z_INDEX := -1

var _body: StaticBody2D
var _lights: Array[LightSource] = []
var _casters: Array[ShadowCaster] = []
## [light id, caster id] -> CollisionPolygon2D. Kept across recomputes so a shadow
## keeps its node (and any per-shadow state) while its pair stays valid. Keyed by
## instance id because a freed node cannot be hashed safely.
var _shadows := {}
var _warned := {}
var _dirty := false


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = SHADOW_LAYER
	_body.collision_mask = 0
	add_child(_body)
	for node in get_parent().find_children("*", "", true, false):
		_track_if_room_source(node)
	get_tree().node_added.connect(_track_if_room_source)
	recompute()


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_track_if_room_source)


func _physics_process(_delta: float) -> void:
	if _dirty:
		recompute()


## For lights that are not part of the room, such as a lantern the player carries.
func register_light(light: LightSource) -> void:
	_track(light)


func unregister_light(light: LightSource) -> void:
	_untrack(light)


func recompute() -> void:
	_dirty = false
	var live := {}
	for light in _lights:
		if not light.enabled:
			continue
		for caster in _casters:
			var points := caster.global_polygon()
			if not _in_reach(light, points):
				continue
			var shadow := _project(light, caster, points)
			if shadow.is_empty():
				continue
			var pair := [light.get_instance_id(), caster.get_instance_id()]
			live[pair] = true
			_set_shadow(pair, _body.global_transform.affine_inverse() * shadow)
	for pair in _shadows.keys():
		if not live.has(pair):
			var collision: CollisionPolygon2D = _shadows[pair]
			collision.disabled = true  # queue_free waits for the frame end
			collision.queue_free()
			_shadows.erase(pair)


func shadow_polygons() -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	for collision: CollisionPolygon2D in _shadows.values():
		polygons.append(collision.global_transform * collision.polygon)
	return polygons


func _track_if_room_source(node: Node) -> void:
	if (node is LightSource or node is ShadowCaster) and get_parent().is_ancestor_of(node):
		_track(node)


func _track(source: Node) -> void:
	var sources: Array = _lights if source is LightSource else _casters
	if sources.has(source):
		return
	sources.append(source)
	source.changed.connect(_mark_dirty)
	source.tree_exiting.connect(_untrack.bind(source))
	_dirty = true


func _untrack(source: Node) -> void:
	var sources: Array = _lights if source is LightSource else _casters
	if not sources.has(source):
		return
	sources.erase(source)
	source.changed.disconnect(_mark_dirty)
	source.tree_exiting.disconnect(_untrack.bind(source))
	_dirty = true


func _mark_dirty() -> void:
	_dirty = true


func _project(light: LightSource, caster: ShadowCaster, points: PackedVector2Array) -> PackedVector2Array:
	if not _has_area(points):
		_warn_once([caster.get_instance_id()], "ShadowCaster %s polygon has no area (fewer than 3 points or collinear); it casts no shadow." % caster.get_path())
		return PackedVector2Array()
	var shadow := ShadowProjection.project(points, light.global_position, light.z, caster.z)
	if shadow.is_empty():
		_warn_once([light.get_instance_id(), caster.get_instance_id()], "ShadowCaster %s (z %s) is not between the screen and %s (z %s); it needs 0 < caster z < light z." % [caster.get_path(), caster.z, light.get_path(), light.z])
	return shadow


func _set_shadow(pair: Array, local_polygon: PackedVector2Array) -> void:
	if not _shadows.has(pair):
		var collision := CollisionPolygon2D.new()
		var visual := Polygon2D.new()
		visual.name = "Visual"
		visual.color = SHADOW_COLOR
		visual.z_index = SCREEN_Z_INDEX
		collision.add_child(visual)
		_body.add_child(collision)
		_shadows[pair] = collision
	var collision: CollisionPolygon2D = _shadows[pair]
	if collision.polygon == local_polygon:
		return
	collision.polygon = local_polygon
	collision.get_node(^"Visual").polygon = local_polygon


## Warns once per offending node set: the config is checked every recompute.
func _warn_once(key: Array, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(message)


## Shoelace: Geometry2D.triangulate_polygon still accepts collinear points.
func _has_area(points: PackedVector2Array) -> bool:
	var doubled_area := 0.0
	for i in points.size():
		doubled_area += points[i].cross(points[(i + 1) % points.size()])
	return absf(doubled_area) > 0.001


func _in_reach(light: LightSource, points: PackedVector2Array) -> bool:
	for p in points:
		if p.distance_to(light.global_position) <= light.radius:
			return true
	return false
