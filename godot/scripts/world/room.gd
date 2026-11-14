class_name Room
extends Node2D

const TILE := 16
const TILES_TEXTURE := preload("res://assets/sprites/tiles.png")
const WORLD_LAYER := 1
const HAZARD_LAYER := 1 << 5
const ATLAS := {RoomLayout.SOLID: 0, RoomLayout.ONE_WAY: 1, RoomLayout.HAZARD: 2}
## Back to front, with how far each layer follows the camera horizontally.
const BACKDROP := [
	[preload("res://assets/sprites/bg_reliquary_far.png"), 0.15],
	[preload("res://assets/sprites/bg_reliquary_mid.png"), 0.35],
	[preload("res://assets/sprites/bg_reliquary_near.png"), 0.6],
]
const BACKDROP_Z := -10

@export_multiline var layout := ""
@export var room_id: StringName

var bounds := Rect2i()
var _layout: RoomLayout
var _spawns := {}


func _ready() -> void:
	_layout = RoomLayout.parse(layout)
	bounds = Rect2i(0, 0, _layout.width * TILE, _layout.height * TILE)
	_build_backdrop()
	_build_tiles()
	for marker in find_children("*", "Marker2D", false):
		if marker.is_in_group(&"spawn"):
			_spawns[marker.name] = marker.global_position


func spawn_position(spawn_name: StringName) -> Vector2:
	if not _spawns.has(spawn_name):
		push_error("Room %s has no spawn \"%s\". Add a Marker2D in group spawn with that name." % [room_id, spawn_name])
		return Vector2.ZERO
	return _spawns[spawn_name]


## Global rects of the solid cells touching `area`; one-way tiles are not walls.
func solid_rects(area: Rect2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var first := ((area.position - global_position) / TILE).floor()
	var last := ((area.end - global_position) / TILE).floor()
	for y in range(int(first.y), int(last.y) + 1):
		for x in range(int(first.x), int(last.x) + 1):
			if _layout.cell(x, y) == RoomLayout.SOLID:
				rects.append(Rect2(global_position + Vector2(x, y) * TILE, Vector2(TILE, TILE)))
	return rects


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var inset := Vector2(0.01, 0.01)
	var top_left := ((player.global_position - global_position - Player.BODY_SIZE / 2.0 + inset) / TILE).floor()
	var bottom_right := ((player.global_position - global_position + Player.BODY_SIZE / 2.0 - inset) / TILE).floor()
	for y in range(int(top_left.y), int(bottom_right.y) + 1):
		for x in range(int(top_left.x), int(bottom_right.x) + 1):
			if _layout.cell(x, y) == RoomLayout.HAZARD:
				player.hurt(1, global_position.x + (x + 0.5) * TILE)
				return


func _build_backdrop() -> void:
	for i in BACKDROP.size():
		var texture: Texture2D = BACKDROP[i][0]
		var parallax := Parallax2D.new()
		parallax.name = "Backdrop%d" % i
		# Vertically the layers are pinned to the screen, so they cover rooms of any height.
		parallax.scroll_scale = Vector2(BACKDROP[i][1], 0.0)
		parallax.repeat_size = Vector2(texture.get_width(), 0)
		parallax.z_index = BACKDROP_Z + i
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.light_mask = 0  # lamps light the room, not the distant nave behind it
		parallax.add_child(sprite)
		add_child(parallax)


func _build_tiles() -> void:
	var tiles := _make_layer(&"Tiles", WORLD_LAYER, [RoomLayout.SOLID, RoomLayout.ONE_WAY])
	var hazards := _make_layer(&"Hazards", HAZARD_LAYER, [RoomLayout.HAZARD])
	for y in _layout.height:
		for x in _layout.width:
			var kind := _layout.cell(x, y)
			if kind == RoomLayout.EMPTY:
				continue
			var target := hazards if kind == RoomLayout.HAZARD else tiles
			target.set_cell(Vector2i(x, y), 0, Vector2i(ATLAS[kind], 0))


## Hazards live in their own layer so only they carry the hazard physics bit.
func _make_layer(layer_name: StringName, collision_layer: int, kinds: Array) -> TileMapLayer:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, collision_layer)
	tile_set.set_physics_layer_collision_mask(0, 0)
	var source := TileSetAtlasSource.new()
	source.texture = TILES_TEXTURE
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source)  # before create_tile so tiles get the physics layer
	var half := TILE / 2.0
	for kind in kinds:
		var index: int = ATLAS[kind]
		source.create_tile(Vector2i(index, 0))
		var data := source.get_tile_data(Vector2i(index, 0), 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]))
		data.set_collision_polygon_one_way(0, 0, kind == RoomLayout.ONE_WAY)
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	add_child(layer)
	return layer
