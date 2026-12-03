class_name Combat
extends RefCounted
## Hit queries and shared looks for everything that strikes.

const WORLD := 1
const PLAYER := 2
const ENEMY := 8
const HAZARD := 32

static var _additive: CanvasItemMaterial


## Effects drawn with this add light instead of covering what is behind them.
static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive


## Bodies and areas overlapping a global rectangle on the given layers.
static func overlapping(from: Node2D, rect: Rect2, mask: int) -> Array[Node]:
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = mask
	query.collide_with_areas = true
	var found: Array[Node] = []
	for hit in from.get_world_2d().direct_space_state.intersect_shape(query, 32):
		# A hurtbox is struck for the body that wears it (a champion's, the size it is drawn).
		var target: Node = hit.collider.get_parent() if hit.collider.is_in_group(&"hurtbox") else hit.collider
		if target not in found:
			found.append(target)
	return found


## Damages `target` if it can be hit, then hands it the extra effects it understands.
## Returns true when the target was an enemy.
static func strike(target: Node, damage: int, from_x: float, effects := {}) -> bool:
	if not target.has_method(&"take_hit"):
		return false
	# A boss with its guard up turns the blow aside (see Boss.blocks).
	if target.has_method(&"blocks") and target.blocks(effects, from_x):
		return target.is_in_group(&"enemy")
	target.take_hit(damage, from_x)
	if not effects.is_empty() and target.has_method(&"apply_effects"):
		target.apply_effects(effects)
	return target.is_in_group(&"enemy")


static func is_hazard(target: Node) -> bool:
	if target is TileMapLayer:
		var tile_set: TileSet = target.tile_set
		if tile_set == null:
			return false
		for layer in tile_set.get_physics_layers_count():
			if tile_set.get_physics_layer_collision_layer(layer) & HAZARD:
				return true
		return false
	return target is CollisionObject2D and target.collision_layer & HAZARD != 0
