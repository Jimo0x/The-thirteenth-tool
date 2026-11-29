class_name BreakableWall
extends Area2D
## A false wall: tiled and solid like the stone around it, but a few blows crack it open, for good.
## The secret ways off the beaten path. A hairline crack is the only hint.
## A cracked slab (`heavy`) lies flat in a floor and blows only chip it: it gives way under the
## Bailli's iron ball (Player._land_heavy).

signal broken(cells: Array[Vector2i])

const HITS := 3
const CRACK := Color(0.05, 0.03, 0.03, 0.8)
## Pale dust in the cracks: a slab is meant to be seen and tried.
const SLAB_CRACK := Color(0.95, 0.8, 0.55, 0.7)

## "wall:room_id:x:y" of its top cell, kept in Arsenal.found once broken.
var id := ""
## Its cells in the room's grid, top to bottom.
var cells: Array[Vector2i] = []
var heavy := false
var _hits := 0


func _ready() -> void:
	collision_layer = Combat.ENEMY  # where the weapons look for things to strike
	collision_mask = 0
	z_index = Room.WALL_Z + 1
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = size()
	shape.position = shape.shape.size / 2.0
	add_child(shape)
	position = Vector2(cells[0]) * Room.TILE


## Its stone, from its top-left corner: a column of cells, or a row for a slab.
func size() -> Vector2:
	return Vector2(Room.TILE * cells.size(), Room.TILE) if heavy else Vector2(Room.TILE, Room.TILE * cells.size())


## The Bête's horn goes through a wall in one charge; the iron ball through a slab.
func shatter() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.arsenal.collect(id)
	for cell in cells:
		Dust.spawn(get_parent(), (Vector2(cell) + Vector2(0.5, 1.0)) * Room.TILE, &"land")
	Sound.play(&"slam", 0.0)
	GameFeel.shake(5.0, 0.3)
	broken.emit(cells)
	queue_free()


func take_hit(_damage: int, _from_x: float) -> void:
	if heavy:
		Sound.play(&"hit", 0.1, -10.0)  # a blade only rings on it
		return
	_hits += 1
	queue_redraw()
	var middle := position + size() / 2.0
	ImpactFx.spawn(get_parent(), middle, Color(1.2, 1.1, 1.0), 10.0 + _hits * 4.0)
	GameFeel.shake(1.5 + _hits, 0.12)
	if _hits < HITS:
		Sound.play(&"hit", 0.1, -4.0)
		return
	shatter()


## A crack running down the stone, longer with each blow.
func _draw() -> void:
	if heavy:  # a slab: cracks starring out across it, always there to see
		for i in cells.size():
			var x := i * Room.TILE + 8.0
			draw_polyline(PackedVector2Array([Vector2(x - 6, 3), Vector2(x - 2, 6), Vector2(x + 3, 4), Vector2(x + 7, 8)]), SLAB_CRACK, 1.0)
			draw_line(Vector2(x - 2, 6), Vector2(x - 1, 11), SLAB_CRACK, 1.0)
		return
	var height := Room.TILE * cells.size()
	var points := PackedVector2Array([Vector2(9, 1)])
	var steps := 2 + _hits * 2
	for i in steps:
		points.append(Vector2(9 + (3 if i % 2 == 0 else -3), (i + 1) * height / (steps + 1.0)))
	draw_polyline(points, Color(CRACK, 0.35 + _hits * 0.2), 1.0)
