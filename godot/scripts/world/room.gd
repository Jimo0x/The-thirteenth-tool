class_name Room
extends Node2D
## A room drawn as text (see RoomLayout), dressed with a biome's tileset, backdrop, lights and
## particles.

const TILE := 16
const WORLD_LAYER := 1
const HAZARD_LAYER := 1 << 5
const BACKDROP_Z := -10
const DECO_Z := 1
## Solid stone is drawn over Ysolde, the foes and the blows (z 0..6): whatever pokes into a wall
## (a cape, an axe head, the harpoon's head, a slash) disappears behind it instead of over it.
const WALL_Z := 7
const SPIKE_HEIGHT := 12
## Spikes a boss's third form raises against each side of its arena, after a warning.
const SIDE_SPIKES := 2
const SPIKE_WARNING := 0.9
## Layout glyph -> Pickup kind.
const PICKUPS := {"t": &"tear", "x": &"cire", "q": &"tourbillon", "l": &"coeur"}
const ENTITIES := {
	"h": preload("res://scenes/enemies/hound.tscn"),
	"g": preload("res://scenes/enemies/ghost.tscn"),
	"s": preload("res://scenes/enemies/fire_skull.tscn"),
	"B": preload("res://scenes/enemies/hell_beast.tscn"),
	"w": preload("res://scenes/enemies/wolf.tscn"),
	"N": preload("res://scenes/enemies/nightmare.tscn"),
	"z": preload("res://scenes/enemies/skeleton.tscn"),
	"j": preload("res://scenes/enemies/burning_ghoul.tscn"),
	"i": preload("res://scenes/enemies/spider.tscn"),
	"C": preload("res://scenes/enemies/cocher.tscn"),
	"A": preload("res://scenes/enemies/angel.tscn"),
	"M": preload("res://scenes/enemies/chantre.tscn"),
	"P": preload("res://scenes/enemies/prieur.tscn"),
	"Q": preload("res://scenes/enemies/clown.tscn"),
	"J": preload("res://scenes/enemies/bailli.tscn"),
}
const BOSS_GLYPHS := "BNCAPQJ"
const RELIC_WEAPONS := {"a": &"bow", "m": &"axe", "d": &"short_sword", "S": &"spear"}
## The Old Dark Castle tileset (moat, crypt). Tops and fills come in left/right pairs drawn to
## sit side by side; the cell above a top holds the mossy cap that overhangs into the empty cell
## above it.
const CASTLE_TILES := {
	texture = preload("res://assets/gothicvania/castle/tileset.png"),
	top = [[Vector2i(41, 10), Vector2i(42, 10)], [Vector2i(26, 10), Vector2i(27, 10)]],
	fill = [[Vector2i(41, 12), Vector2i(42, 12)], [Vector2i(44, 12), Vector2i(45, 12)], [Vector2i(41, 13), Vector2i(42, 13)], [Vector2i(32, 12), Vector2i(33, 12)]],
	top_left = Vector2i(20, 10),
	top_right = Vector2i(21, 10),
	fill_left = Vector2i(20, 12),
	fill_right = Vector2i(21, 12),
	one_way = [Vector2i(29, 10), Vector2i(30, 10)],
	blank = Vector2i(1, 1),
	## Thin rim on the stone faces that have no mossy cap (sides and undersides).
	rim = Color("#6f8f6a"),
	spike = Color("#d9e2d4"),
	spike_shadow = Color("#6b7c76"),
}
## Cobbled streets over brick walls, balcony planks (built by tools/assets/town_tiles.py).
const TOWN_TILES := {
	texture = preload("res://assets/gothicvania/town/tiles.png"),
	top = [[Vector2i(0, 1), Vector2i(1, 1)]],
	fill = [[Vector2i(4, 2), Vector2i(5, 2)]],
	top_left = Vector2i(0, 1),
	top_right = Vector2i(1, 1),
	fill_left = Vector2i(4, 1),
	fill_right = Vector2i(5, 1),
	one_way = [Vector2i(2, 1), Vector2i(3, 1)],
	blank = Vector2i(3, 2),
	rim = Color("#8a6a5a"),
	spike = Color("#d8cfc4"),
	spike_shadow = Color("#6e6260"),
}
## The château: gold-trimmed stone on top, slabs of veined marble inside (`blocks`: the top-left
## cell of each 2x2 slab).
const HALL_TILES := {
	texture = preload("res://assets/gothicvania/hall/tileset.png"),
	top = [[Vector2i(2, 2), Vector2i(3, 2)]],
	fill = [[Vector2i(2, 3), Vector2i(3, 3)]],
	blocks = [Vector2i(12, 6), Vector2i(15, 6), Vector2i(18, 6), Vector2i(12, 9), Vector2i(18, 9), Vector2i(12, 12), Vector2i(15, 12), Vector2i(18, 12)],
	top_left = Vector2i(5, 2),
	top_right = Vector2i(5, 2),
	fill_left = Vector2i(2, 3),
	fill_right = Vector2i(3, 3),
	one_way = [Vector2i(5, 2), Vector2i(5, 2)],
	blank = Vector2i(2, 5),
	rim = Color("#5a3e14"),
	spike = Color("#e0c890"),
	spike_shadow = Color("#7a6040"),
}
## The church: flagstones cut to stand on (built by tools/assets/church_tiles.py), a balustrade
## rail for planks, cracked slabs in the depths.
const CHURCH_TILES := {
	texture = preload("res://assets/gothicvania/church/tiles.png"),
	top = [[Vector2i(0, 1), Vector2i(1, 1)]],
	fill = [[Vector2i(0, 2), Vector2i(1, 2)]],
	blocks = [Vector2i(0, 3), Vector2i(2, 3)],
	top_left = Vector2i(0, 1),
	top_right = Vector2i(1, 1),
	fill_left = Vector2i(0, 2),
	fill_right = Vector2i(1, 2),
	one_way = [Vector2i(2, 1), Vector2i(3, 1)],
	blank = Vector2i(3, 0),
	rim = Color("#4a3566"),
	spike = Color("#d8c8e8"),
	spike_shadow = Color("#5e4a78"),
}
## The graveyard: grass over earth full of skulls, a broken capital for planks.
const CEMETERY_TILES := {
	texture = preload("res://assets/gothicvania/cemetery/tileset.png"),
	top = [[Vector2i(4, 4), Vector2i(5, 4)], [Vector2i(6, 4), Vector2i(7, 4)]],
	fill = [[Vector2i(4, 5), Vector2i(5, 5)], [Vector2i(6, 5), Vector2i(7, 5)], [Vector2i(11, 6), Vector2i(12, 6)]],
	top_left = Vector2i(11, 4),
	top_right = Vector2i(12, 4),
	fill_left = Vector2i(11, 5),
	fill_right = Vector2i(12, 5),
	one_way = [Vector2i(14, 3), Vector2i(15, 3)],
	blank = Vector2i(0, 0),
	rim = Color("#5a3a4a"),
	spike = Color("#d6c4d0"),
	spike_shadow = Color("#6a4a62"),
}
## The marsh: mud and heaped skulls (built by tools/assets/swamp_tiles.py), root ledges, and black
## water for its hazard instead of spikes.
const SWAMP_TILES := {
	texture = preload("res://assets/gothicvania/swamp/tiles.png"),
	top = [[Vector2i(0, 1), Vector2i(1, 1)], [Vector2i(0, 1), Vector2i(1, 1)], [Vector2i(2, 1), Vector2i(3, 1)]],
	fill = [[Vector2i(0, 2), Vector2i(1, 2)], [Vector2i(2, 2), Vector2i(3, 2)], [Vector2i(0, 3), Vector2i(1, 3)]],
	top_left = Vector2i(0, 1),
	top_right = Vector2i(1, 1),
	fill_left = Vector2i(0, 2),
	fill_right = Vector2i(1, 2),
	one_way = [Vector2i(2, 3), Vector2i(2, 3)],
	blank = Vector2i(3, 0),
	hazard = [Vector2i(0, 4), Vector2i(1, 4)],
	rim = Color("#3a3a1c"),
	spike = Color("#c8d0a0"),
	spike_shadow = Color("#4a5030"),
}
const SWAMP_DIR := "res://assets/gothicvania/swamp/"
const CHURCH_DIR := "res://assets/gothicvania/church/"
const CEMETERY_DIR := "res://assets/gothicvania/cemetery/"
const TOWN_DIR := "res://assets/gothicvania/town/"
## What sets a biome apart: the sky colour, the light, the tint of the stone (brighter than the
## dimmed backdrop so the walkable tiles read at a glance) and the backdrop layers, far to near,
## as [texture, horizontal scroll, bottom edge on screen, tint].
const BIOMES := {
	&"castle": {
		tiles = CASTLE_TILES,
		sky = Color("#0f2027"),
		ambient = Color(0.8, 0.86, 0.92),
		tile_tint = Color(1.45, 1.5, 1.4),
		layers = [[preload("res://assets/gothicvania/castle/background.png"), 0.3, 270.0, Color(0.42, 0.5, 0.55)]],
	},
	&"town": {
		tiles = TOWN_TILES,
		sky = Color("#0c1a1c"),
		ambient = Color(0.78, 0.86, 0.9),
		tile_tint = Color(1.25, 1.3, 1.35),
		layers = [
			[preload(TOWN_DIR + "sky.png"), 0.0, 206.0, Color(1.1, 1.15, 1.2)],
			[preload(TOWN_DIR + "clouds.png"), 0.04, 206.0, Color(1.1, 1.15, 1.2)],
			[preload(TOWN_DIR + "mountains.png"), 0.08, 212.0, Color(1.0, 1.05, 1.1)],
			[preload(TOWN_DIR + "far_buildings.png"), 0.16, 222.0, Color(0.85, 0.9, 0.95)],
			[preload(TOWN_DIR + "town.png"), 0.3, 236.0, Color(0.8, 0.85, 0.9)],
		],
	},
	&"church": {
		tiles = CHURCH_TILES,
		sky = Color("#120c1e"),
		ambient = Color(0.85, 0.82, 1.0),
		tile_tint = Color(1.05, 1.0, 1.1),
		layers = [
			[preload(CHURCH_DIR + "backgrounds.png"), 0.25, 270.0, Color(0.8, 0.76, 0.95)],
			[preload(CHURCH_DIR + "columns.png"), 0.55, 270.0, Color(0.55, 0.52, 0.7)],
		],
	},
	&"cemetery": {
		tiles = CEMETERY_TILES,
		sky = Color("#12051a"),
		ambient = Color(0.92, 0.82, 0.92),
		tile_tint = Color(1.2, 1.2, 1.15),
		layers = [
			[preload(CEMETERY_DIR + "background.png"), 0.0, 240.0, Color(1.0, 1.0, 1.0)],
			[preload(CEMETERY_DIR + "mountains.png"), 0.08, 262.0, Color(0.95, 0.9, 1.0)],
			[preload(CEMETERY_DIR + "graveyard.png"), 0.22, 274.0, Color(0.85, 0.85, 0.95)],
		],
	},
	&"swamp": {
		tiles = SWAMP_TILES,
		sky = Color("#2f2c1e"),
		ambient = Color(0.92, 0.96, 0.88),
		tile_tint = Color(1.15, 1.1, 1.0),
		layers = [
			[preload(SWAMP_DIR + "background.png"), 0.0, 270.0, Color(1.1, 1.15, 1.1)],
			[preload(SWAMP_DIR + "mid-layer-01.png"), 0.1, 270.0, Color(1.05, 1.1, 1.0)],
			[preload(SWAMP_DIR + "mid-layer-02.png"), 0.2, 274.0, Color(1.1, 1.1, 1.05)],
			[preload(SWAMP_DIR + "trees.png"), 0.42, 280.0, Color(0.75, 0.8, 0.72)],
		],
	},
	## Indoors: a house's planks and stone, lamplight, a timbered wall behind.
	&"house": {
		tiles = TOWN_TILES,
		wall = preload("res://assets/interior/wall.png"),
		sky = Color("#1c130d"),
		ambient = Color(1.0, 0.9, 0.78),
		tile_tint = Color(1.15, 1.05, 0.95),
		layers = [],
	},
	&"hall": {
		tiles = HALL_TILES,
		sky = Color("#0d1a1f"),
		ambient = Color(0.95, 0.95, 1.0),
		tile_tint = Color(1.75, 1.65, 1.5),
		layers = [[preload("res://assets/gothicvania/hall/background.png"), 0.35, 300.0, Color(1.0, 1.1, 1.15)]],
	},
}
const DECO_ROW_OFFSET := Vector2i(0, -1)

@export_multiline var layout := ""
@export var room_id: StringName
## The track Sound plays while Ysolde is in the room.
@export var music := &"explore"
## A key of BIOMES.
@export var biome := &"castle"

## Set by Game before the room enters the tree when its boss is already down: the boss stays
## away and the gates are open.
var boss_down := false
## Set by Game: the cells of the enemies Ysolde has killed here since she last rested. Shared
## with Game, so the room adds its own dead to it.
var slain: Array = []
var bounds := Rect2i()
var _tiles: Dictionary
var _layout: RoomLayout
var _spawns := {}
var _raised_spikes: Array[Vector2i] = []
var _spike_teeth: Node2D


func _ready() -> void:
	_tiles = BIOMES[biome].tiles
	_layout = RoomLayout.parse(layout)
	_open_broken_walls()
	bounds = Rect2i(0, 0, _layout.width * TILE, _layout.height * TILE)
	_build_atmosphere()
	_build_tiles()
	_build_rims()
	_build_spikes()
	_place_entities()
	_build_bounds()
	for marker in find_children("*", "Marker2D", false):
		if marker.is_in_group(&"spawn"):
			_spawns[marker.name] = marker.global_position


func has_spawn(spawn_name: StringName) -> bool:
	return _spawns.has(spawn_name)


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


## The sky over a street and any open edge are closed by unseen stone one tile outside the room,
## except where an exit leads on: she can neither jump out of the scenery nor walk off it.
func _build_bounds() -> void:
	var ways_out: Array[Rect2] = []
	for exit in find_children("*", "RoomExit", false, false):
		for shape: CollisionShape2D in exit.find_children("*", "CollisionShape2D", false, false):
			var size: Vector2 = shape.shape.size
			ways_out.append(Rect2(exit.position + shape.position - size / 2.0, size).grow(TILE / 2.0))
	var edge := PackedVector2Array()
	for x in _layout.width:
		edge.append(Vector2(x, -1))
		edge.append(Vector2(x, _layout.height))
	for y in _layout.height:
		edge.append(Vector2(-1, y))
		edge.append(Vector2(_layout.width, y))
	var bounds_body := StaticBody2D.new()
	bounds_body.name = "Bounds"
	bounds_body.collision_layer = WORLD_LAYER
	for cell in edge:
		var inner := Vector2i(clampi(int(cell.x), 0, _layout.width - 1), clampi(int(cell.y), 0, _layout.height - 1))
		var rect := Rect2(cell * TILE, Vector2(TILE, TILE))
		if _layout.is_solid(inner.x, inner.y) or ways_out.any(func(way: Rect2) -> bool: return way.intersects(rect)):
			continue
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = rect.size
		shape.position = rect.get_center()
		bounds_body.add_child(shape)
	add_child(bounds_body)


## Atlas coordinates for the solid cell at (x, y), and the cap to draw above it (or -1, -1).
static func pick_tile(room_layout: RoomLayout, x: int, y: int, tiles: Dictionary = CASTLE_TILES) -> Array[Vector2i]:
	var open_up := not room_layout.is_solid(x, y - 1)
	var open_left := not room_layout.is_solid(x - 1, y)
	var open_right := not room_layout.is_solid(x + 1, y)
	var none := Vector2i(-1, -1)
	if open_up:
		if open_left:
			return [tiles.top_left, tiles.top_left + DECO_ROW_OFFSET]
		if open_right:
			return [tiles.top_right, tiles.top_right + DECO_ROW_OFFSET]
		var top: Vector2i = _pair(tiles.top, x, y)
		return [top, top + DECO_ROW_OFFSET]
	# Under a cap the stone runs one row deeper before the marble starts.
	if tiles.has("blocks") and room_layout.is_solid(x, y - 2):
		var slab: Vector2i = tiles.blocks[posmod(hash(Vector2i(floori(x / 2.0), floori(y / 2.0))), tiles.blocks.size())]
		return [slab + Vector2i(posmod(x, 2), posmod(y, 2)), none]
	if open_left:
		return [tiles.fill_left, none]
	if open_right:
		return [tiles.fill_right, none]
	return [_pair(tiles.fill, x, y), none]


## Pairs are chosen per two columns so their halves stay side by side.
static func _pair(pairs: Array, x: int, y: int) -> Vector2i:
	var pair: Array = pairs[posmod(hash(Vector2i(floori(x / 2.0), y)), pairs.size())]
	return pair[posmod(x, 2)]


## Spikes bite with their teeth, the lower SPIKE_HEIGHT of the cell: a pogo off their tips is safe.
func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var body := Rect2(player.global_position - global_position - Player.BODY_SIZE / 2.0, Player.BODY_SIZE)
	var top_left := (body.position / TILE).floor()
	var bottom_right := (body.end / TILE).floor()
	for y in range(int(top_left.y), int(bottom_right.y) + 1):
		for x in range(int(top_left.x), int(bottom_right.x) + 1):
			if _layout.cell(x, y) != RoomLayout.HAZARD:
				continue
			var teeth := Rect2(x * TILE, (y + 1) * TILE - SPIKE_HEIGHT, TILE, SPIKE_HEIGHT)
			if body.intersects(teeth):
				player.hurt(20, global_position.x + (x + 0.5) * TILE)
				return


func _build_atmosphere() -> void:
	var look: Dictionary = BIOMES[biome]
	var tint := CanvasModulate.new()
	tint.color = look.ambient
	add_child(tint)

	var sky := Parallax2D.new()
	sky.name = "Sky"
	sky.scroll_scale = Vector2.ZERO
	sky.z_index = BACKDROP_Z - 1
	var fill := ColorRect.new()
	fill.color = look.sky
	fill.size = Vector2(get_viewport_rect().size)
	sky.add_child(fill)
	add_child(sky)

	for i in look.layers.size():
		var layer: Array = look.layers[i]
		var texture: Texture2D = layer[0]
		var backdrop := Parallax2D.new()
		backdrop.name = "Backdrop%d" % i
		# Pinned to the screen vertically so it covers rooms of any height. Narrow strips repeat
		# enough times to cross the screen.
		backdrop.scroll_scale = Vector2(layer[1], 0.0)
		backdrop.repeat_size = Vector2(texture.get_width(), 0)
		backdrop.repeat_times = ceili(get_viewport_rect().size.x / texture.get_width()) + 1
		backdrop.z_index = BACKDROP_Z
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.position.y = layer[2] - texture.get_height()
		sprite.self_modulate = layer[3]
		backdrop.add_child(sprite)
		add_child(backdrop)

	if look.has("wall"):
		add_child(_back_wall(look.wall))
	add_child(Ambience.dust(Vector2(bounds.size)))


## The wall behind an interior, its wainscot standing on the floor: the lowest row with room to
## walk in, whatever the depth of stone under it.
## Cut at the room's edges so none of it shows above the ceiling.
func _back_wall(texture: Texture2D) -> Control:
	var floor_row := _layout.height - 1
	while floor_row > 0 and range(_layout.width).all(func(x: int) -> bool: return _layout.is_solid(x, floor_row)):
		floor_row -= 1
	var bottom := (floor_row + 1) * TILE
	var frame := Control.new()
	frame.clip_contents = true
	frame.size = Vector2(bounds.size.x, bottom)
	frame.z_index = BACKDROP_Z
	var wall := TextureRect.new()
	wall.texture = texture
	wall.stretch_mode = TextureRect.STRETCH_TILE
	wall.size = Vector2(bounds.size.x, ceilf(bottom / float(texture.get_height())) * texture.get_height())
	wall.position = Vector2(0, bottom - wall.size.y)
	wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	frame.add_child(wall)
	return frame


func _build_tiles() -> void:
	var tiles := _make_layer(&"Tiles", WORLD_LAYER)
	tiles.self_modulate = BIOMES[biome].tile_tint
	tiles.z_index = WALL_Z
	# Planks get a layer of their own: a biome may reuse a plank's picture for solid stone (the
	# château's corners), and that stone must stay solid from every side.
	var planks := _make_layer(&"Planks", WORLD_LAYER)
	planks.self_modulate = BIOMES[biome].tile_tint
	# Invisible blocks under the drawn spikes, so a down-swing can bounce on them.
	var hazards := _make_layer(&"Hazards", HAZARD_LAYER)
	var deco := _make_layer(&"Deco", 0)
	deco.z_index = DECO_Z
	deco.self_modulate = BIOMES[biome].tile_tint
	for y in _layout.height:
		for x in _layout.width:
			match _layout.cell(x, y):
				RoomLayout.SOLID:
					var picked := pick_tile(_layout, x, y, _tiles)
					tiles.set_cell(Vector2i(x, y), 0, picked[0])
					if picked[1].x >= 0:
						deco.set_cell(Vector2i(x, y - 1), 0, picked[1])
				RoomLayout.HAZARD:
					# Drawn spikes stand on an invisible block; a biome with its own hazard tile shows it.
					var hazard: Vector2i = _tiles.hazard[posmod(x, 2)] if _tiles.has("hazard") else _tiles.blank
					hazards.set_cell(Vector2i(x, y), 0, hazard)
				RoomLayout.ONE_WAY:
					var plank: Vector2i = _tiles.one_way[posmod(x, 2)]
					planks.set_cell(Vector2i(x, y), 0, plank)
					deco.set_cell(Vector2i(x, y - 1), 0, plank + DECO_ROW_OFFSET)


func _build_rims() -> void:
	var rims := Node2D.new()
	rims.name = "Rims"
	rims.z_index = WALL_Z + 1
	rims.draw.connect(func() -> void:
		for y in _layout.height:
			for x in _layout.width:
				if _layout.cell(x, y) != RoomLayout.SOLID:
					continue
				var cell := Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE))
				if not _layout.is_solid(x - 1, y):
					rims.draw_rect(Rect2(cell.position, Vector2(1, TILE)), _tiles.rim)
				if not _layout.is_solid(x + 1, y):
					rims.draw_rect(Rect2(cell.position + Vector2(TILE - 1, 0), Vector2(1, TILE)), _tiles.rim)
				if not _layout.is_solid(x, y + 1):
					rims.draw_rect(Rect2(cell.position + Vector2(0, TILE - 1), Vector2(TILE, 1)), _tiles.rim))
	add_child(rims)


## Spikes are drawn, not tiled: the castle tileset has none. One row of teeth per hazard cell,
## unless the biome tiles its hazard (the marsh's black water).
func _build_spikes() -> void:
	if _tiles.has("hazard"):
		return
	for y in _layout.height:
		for x in _layout.width:
			if _layout.cell(x, y) == RoomLayout.HAZARD:
				_draw_spike(x, y, self)


func _draw_spike(x: int, y: int, parent: Node) -> void:
	var base := Vector2(x, y + 1) * TILE
	for i in 4:
		var tooth := Polygon2D.new()
		tooth.polygon = PackedVector2Array([base + Vector2(i * 4, 0), base + Vector2(i * 4 + 2, -SPIKE_HEIGHT), base + Vector2(i * 4 + 4, 0)])
		tooth.color = _tiles.spike if i % 2 == 0 else _tiles.spike_shadow
		tooth.z_index = DECO_Z + 1  # in front of the caps of the stone they stand on
		parent.add_child(tooth)


## A boss rising in a new form reshapes its arena. Phase II: every plank moves a quarter of the
## room along, at the same height, so it is as easy to reach from the floor. Phase III: after a
## warning, spikes rise from the floor against both sides of the arena, until the boss falls.
func reshape(phase: int, boss: Boss) -> void:
	if phase == 2:
		_shift_planks(maxi(_layout.width / 4, 3))
	elif phase == 3:
		_raise_side_spikes(boss)


func _shift_planks(shift: int) -> void:
	var planks := get_node(^"Planks") as TileMapLayer
	var deco := get_node(^"Deco") as TileMapLayer
	var moved: Array[Vector2i] = []
	for y in _layout.height:
		for x in _layout.width:
			if _layout.cell(x, y) == RoomLayout.ONE_WAY:
				moved.append(Vector2i(x, y))
	for cell in moved:
		_layout.set_cell(cell.x, cell.y, RoomLayout.EMPTY)
		planks.erase_cell(cell)
		deco.erase_cell(cell + Vector2i.UP)
	for cell in moved:
		var to := Vector2i(1 + posmod(cell.x - 1 + shift, _layout.width - 2), cell.y)
		if _layout.cell(to.x, to.y) != RoomLayout.EMPTY:
			to = cell
		_layout.set_cell(to.x, to.y, RoomLayout.ONE_WAY)
		var plank: Vector2i = _tiles.one_way[posmod(to.x, 2)]
		planks.set_cell(to, 0, plank)
		deco.set_cell(to + Vector2i.UP, 0, plank + DECO_ROW_OFFSET)
		ImpactFx.spawn(self, global_position + (Vector2(to) + Vector2(0.5, 0.5)) * TILE, Color(1.4, 1.2, 0.9), 10.0)
	GameFeel.shake(4.0, 0.4)
	Sound.play(&"slam", 0.1, -6.0)


## The floor under the boss, walked out to the walls (or gates) either side: SIDE_SPIKES cells of
## it against each.
func _raise_side_spikes(boss: Boss) -> void:
	var at := Vector2i(((boss.global_position - global_position) / TILE).floor())
	var floor_y := at.y
	while floor_y < _layout.height - 1 and not _layout.is_solid(at.x, floor_y + 1):
		floor_y += 1
	var gates := _layout.entities.filter(func(entity: Array) -> bool: return entity[0] == "G").map(func(entity: Array) -> int: return entity[1].x)
	var cells: Array[Vector2i] = []
	for side in [-1, 1]:
		var x := at.x
		while not _layout.is_solid(x + side, floor_y) and not (x + side) in gates and x + side > 0 and x + side < _layout.width - 1:
			x += side
		for i in SIDE_SPIKES:
			var cell := Vector2i(x - side * i, floor_y)
			if _layout.cell(cell.x, cell.y) == RoomLayout.EMPTY and _layout.is_solid(cell.x, cell.y + 1):
				cells.append(cell)
	_spike_teeth = Node2D.new()
	_spike_teeth.modulate.a = 0.35
	add_child(_spike_teeth)
	for cell in cells:
		_draw_spike(cell.x, cell.y, _spike_teeth)
	# Bound to the teeth: if the boss falls during the warning, they go and nothing rises.
	var rise := _spike_teeth.create_tween()
	rise.tween_property(_spike_teeth, "modulate:a", 0.6, SPIKE_WARNING).set_trans(Tween.TRANS_SINE)
	rise.tween_callback(func() -> void:
		_spike_teeth.modulate.a = 1.0
		var hazards := get_node(^"Hazards") as TileMapLayer
		for cell in cells:
			_layout.set_cell(cell.x, cell.y, RoomLayout.HAZARD)
			hazards.set_cell(cell, 0, _tiles.hazard[posmod(cell.x, 2)] if _tiles.has("hazard") else _tiles.blank)
		_raised_spikes = cells
		GameFeel.shake(5.0, 0.3)
		Sound.play(&"slam", 0.0, -2.0))


## The boss is down: the spikes it raised sink back.
func _retract_spikes() -> void:
	var hazards := get_node(^"Hazards") as TileMapLayer
	for cell in _raised_spikes:
		_layout.set_cell(cell.x, cell.y, RoomLayout.EMPTY)
		hazards.erase_cell(cell)
	_raised_spikes.clear()
	if is_instance_valid(_spike_teeth):
		_spike_teeth.queue_free()


func _place_entities() -> void:
	_place_false_walls()
	for entity: Array in _layout.entities:
		var node: Node2D
		if entity[0] in [RoomLayout.SECRET_WALL, RoomLayout.CRACKED_SLAB]:
			continue
		if Prop.KINDS.has(entity[0]):
			add_child(Prop.make(entity[0], entity[1]))
			if entity[0] == "H":
				_place_door(Door.of_house(room_id, entity[1]), entity[1])
			continue
		if entity[0] == "D":
			_place_door(Door.way_out(room_id), entity[1])
			continue
		if entity[0] == "F":
			var ferry := Ferry.at(room_id)
			_place_door(ferry, entity[1])
			_spawns[&"ferry"] = ferry.global_position
			continue
		if entity[0] == "*":
			node = Torch.new()
		elif entity[0] == "o":
			node = GrappleRing.new()
		elif entity[0] == "f":
			node = Forge.new()
		elif entity[0] == "y":
			node = Jar.new()
			node.id = "jar:%s:%d:%d" % [room_id, entity[1].x, entity[1].y]
		elif entity[0] == "%":
			node = Crumble.new()
		elif Room.PICKUPS.has(entity[0]):
			node = Chest.new()
			node.kind = Room.PICKUPS[entity[0]]
			node.id = "%s:%s:%d:%d" % [node.kind, room_id, entity[1].x, entity[1].y]
		elif entity[0] in BOSS_GLYPHS and boss_down:
			var boss_id := StringName(ENTITIES[entity[0]].resource_path.get_file().get_basename())
			if BossRemains.PARTS.has(boss_id):
				BossRemains.lay(self, boss_id, Vector2((entity[1].x + 0.5) * TILE, entity[1].y * TILE))
			continue
		elif entity[0] == "G" and boss_down:
			continue
		elif entity[0] == "G" and _arena_glyph() != "" and Champion.felled(_arena_glyph(), get_tree()):
			continue
		elif entity[0] == "G":
			node = Gate.new()
			node.waiting = _arena_glyph() != ""
		elif entity[0] == "V":
			node = Veuve.new()
		elif entity[0] == "v":
			node = Shrine.new()
			# Ysolde wakes standing on the cell the shrine stands in.
			_spawns[&"shrine"] = Vector2((entity[1].x + 0.5) * TILE, entity[1].y * TILE)
		elif entity[0] == "e":
			if not Souvenir.TEXTS.has(room_id):
				push_error("Room %s has a Souvenir (e) but no memory: add it to Souvenir.TEXTS." % room_id)
				continue
			node = Souvenir.new()
			node.id = "souvenir:%s" % room_id
			node.text = Souvenir.TEXTS[room_id]
		elif entity[0] == "n":
			if not Townsfolk.WHO_BY_ROOM.has(room_id):
				push_error("Room %s has a townsperson (n) but nobody lives there: add it to Townsfolk.WHO_BY_ROOM." % room_id)
				continue
			node = Townsfolk.new()
			node.who = Townsfolk.WHO_BY_ROOM[room_id]
		elif entity[0] == "&":
			if not Quests.ITEMS_BY_ROOM.has(room_id):
				push_error("Room %s has a quest item (&) but no quest wants one: add it to Quests.ITEMS_BY_ROOM." % room_id)
				continue
			node = Pickup.new()
			node.kind = Quests.ITEMS_BY_ROOM[room_id]
			node.id = "%s:%s:%d:%d" % [node.kind, room_id, entity[1].x, entity[1].y]
		elif entity[0] == "c":
			node = Relic.new()
			node.id = "altar:%s:%d:%d" % [room_id, entity[1].x, entity[1].y]
		elif RELIC_WEAPONS.has(entity[0]):
			node = Relic.new()
			node.weapon = RELIC_WEAPONS[entity[0]]
		elif Champion.ALL.has(entity[0]):
			if Champion.felled(entity[0], get_tree()):
				continue
			if _arena_glyph() == entity[0]:
				node = ChampionArena.new()
				node.glyph = entity[0]
			else:
				node = Champion.make(entity[0])
		elif ENTITIES.has(entity[0]):
			var cell: Vector2i = entity[1]
			if cell in slain:
				continue
			node = ENTITIES[entity[0]].instantiate()
			node.died.connect(func(_mercy: bool) -> void: slain.append(cell))
			if node is Boss:
				node.evolved.connect(reshape.bind(node))
				node.died.connect(func(_mercy: bool) -> void: _retract_spikes())
		else:
			push_error("Room %s: no scene for glyph \"%s\" yet. Add it to Room.ENTITIES." % [room_id, entity[0]])
			continue
		node.position = (Vector2(entity[1]) + Vector2(0.5, 0.5)) * TILE
		add_child(node)


## The champion whose arena this room is: a room with gates, a champion and no boss.
func _arena_glyph() -> String:
	var glyphs: Array = _layout.entities.map(func(entity: Array) -> String: return entity[0])
	if not "G" in glyphs or glyphs.any(func(glyph: String) -> bool: return glyph in BOSS_GLYPHS):
		return ""
	var champions := glyphs.filter(func(glyph: String) -> bool: return Champion.ALL.has(glyph))
	return champions[0] if not champions.is_empty() else ""


## A door stands on the floor of its cell; the street spawn in front of a house's door is named
## after the house (Door.spawn_name) so its way out lands her there.
func _place_door(door: Door, cell: Vector2i) -> void:
	door.position = Vector2((cell.x + 0.5) * TILE, (cell.y + 1) * TILE - Player.BODY_SIZE.y / 2.0)
	add_child(door)
	if door.target_room != "" and not door.target_room.begins_with(Door.STREETS_DIR):
		_spawns[Door.spawn_name(door.target_room)] = door.global_position


## Runs of W stacked in a column and of = side by side, first cell first: each run is one false
## wall or one cracked slab.
func _false_wall_runs() -> Array:
	var runs := []
	var slabs := _slab_cells()
	for entity: Array in _layout.entities:
		if entity[0] not in [RoomLayout.SECRET_WALL, RoomLayout.CRACKED_SLAB]:
			continue
		var cell: Vector2i = entity[1]
		var before := cell + (Vector2i.LEFT if slabs.has(cell) else Vector2i.UP)
		var run: Array = runs.filter(func(other: Array) -> bool: return other[-1] == before and slabs.has(before) == slabs.has(cell))
		if run.is_empty():
			runs.append([cell])
		else:
			run[0].append(cell)
	return runs


func _slab_cells() -> Dictionary:
	var slabs := {}
	for entity: Array in _layout.entities:
		if entity[0] == RoomLayout.CRACKED_SLAB:
			slabs[entity[1]] = true
	return slabs


func _wall_id(run: Array) -> String:
	return "wall:%s:%d:%d" % [room_id, run[0].x, run[0].y]


## Walls broken on an earlier visit are open stone before the tiles are laid.
func _open_broken_walls() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	for run: Array in _false_wall_runs():
		if _wall_id(run) in player.arsenal.found:
			for cell: Vector2i in run:
				_layout.clear(cell.x, cell.y)


func _place_false_walls() -> void:
	for run: Array in _false_wall_runs():
		if _layout.cell(run[0].x, run[0].y) != RoomLayout.SOLID:
			continue
		var wall := BreakableWall.new()
		wall.id = _wall_id(run)
		wall.cells.assign(run)
		wall.heavy = _slab_cells().has(run[0])
		wall.broken.connect(_open_wall)
		add_child(wall)


## The broken wall's stone goes, with the cap on top of it.
func _open_wall(cells: Array[Vector2i]) -> void:
	var tiles := get_node(^"Tiles") as TileMapLayer
	var deco := get_node(^"Deco") as TileMapLayer
	for cell in cells:
		_layout.clear(cell.x, cell.y)
		tiles.erase_cell(cell)
	for cell in cells:
		deco.erase_cell(cell + Vector2i.UP)
	get_node(^"Rims").queue_redraw()


## Every tile collides as a full square, from every side: no plank is passed through from below.
func _make_layer(layer_name: StringName, collision_layer: int) -> TileMapLayer:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	if collision_layer != 0:
		tile_set.add_physics_layer()
		tile_set.set_physics_layer_collision_layer(0, collision_layer)
		tile_set.set_physics_layer_collision_mask(0, 0)
	var source := TileSetAtlasSource.new()
	source.texture = _tiles.texture
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source)  # before create_tile so tiles get the physics layer
	var grid := Vector2i(_tiles.texture.get_size()) / TILE
	var half := TILE / 2.0
	var square := PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	for y in grid.y:
		for x in grid.x:
			var coords := Vector2i(x, y)
			source.create_tile(coords)
			if collision_layer == 0:
				continue
			var data := source.get_tile_data(coords, 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, square)
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	add_child(layer)
	return layer
