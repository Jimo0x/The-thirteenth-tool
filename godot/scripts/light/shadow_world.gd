class_name ShadowWorld
extends Node2D
## One per room. Projects every caster in reach of every enabled light onto the
## screen and makes the result solid for the player.

const SHADOW_LAYER := 1 << 2
const SHADOW_COLOR := Color.BLACK
## Behind the tiles: shadows fall on the screen, not on the play plane.
const SCREEN_Z_INDEX := -1

var _body: StaticBody2D
## [light, caster] -> CollisionPolygon2D. Kept across recomputes so a shadow
## keeps its node (and any per-shadow state) while its pair stays valid.
var _shadows := {}
var _warned := {}
var _dirty := false


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = SHADOW_LAYER
	_body.collision_mask = 0
	add_child(_body)
	for source in _lights() + _casters():
		source.changed.connect(func() -> void: _dirty = true)
	recompute()


func _physics_process(_delta: float) -> void:
	if _dirty:
		recompute()


func recompute() -> void:
	_dirty = false
	var live := {}
	for light: LightSource in _lights():
		if not light.enabled:
			continue
		for caster: ShadowCaster in _casters():
			var points := caster.global_polygon()
			if not _in_reach(light, points):
				continue
			var shadow := _project(light, caster, points)
			if shadow.is_empty():
				continue
			var pair := [light, caster]
			live[pair] = true
			_set_shadow(pair, _body.global_transform.affine_inverse() * shadow)
	for pair in _shadows.keys():
		if not live.has(pair):
			_shadows[pair].queue_free()
			_shadows.erase(pair)


func shadow_polygons() -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = []
	for collision: CollisionPolygon2D in _shadows.values():
		polygons.append(collision.global_transform * collision.polygon)
	return polygons


func _project(light: LightSource, caster: ShadowCaster, points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		_warn_once([caster], "ShadowCaster %s has fewer than 3 polygon points; it casts no shadow." % caster.get_path())
		return PackedVector2Array()
	var shadow := ShadowProjection.project(points, light.global_position, light.z, caster.z)
	if shadow.is_empty():
		_warn_once([light, caster], "ShadowCaster %s (z %s) is not between the screen and %s (z %s); it needs 0 < caster z < light z." % [caster.get_path(), caster.z, light.get_path(), light.z])
	return shadow


func _set_shadow(pair: Array, local_polygon: PackedVector2Array) -> void:
	if not _shadows.has(pair):
		var collision := CollisionPolygon2D.new()
		var visual := Polygon2D.new()
		visual.color = SHADOW_COLOR
		visual.z_index = SCREEN_Z_INDEX
		collision.add_child(visual)
		_body.add_child(collision)
		_shadows[pair] = collision
	var collision: CollisionPolygon2D = _shadows[pair]
	collision.polygon = local_polygon
	collision.get_child(0).polygon = local_polygon


## Warns once per offending node set: the config is checked every recompute.
func _warn_once(key: Array, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(message)


func _in_reach(light: LightSource, points: PackedVector2Array) -> bool:
	for p in points:
		if p.distance_to(light.global_position) <= light.radius:
			return true
	return false


func _lights() -> Array[Node]:
	return _room_members(&"light")


func _casters() -> Array[Node]:
	return _room_members(&"shadow_caster")


func _room_members(group: StringName) -> Array[Node]:
	var room := get_parent()
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return room.is_ancestor_of(node))
