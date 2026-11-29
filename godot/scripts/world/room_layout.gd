class_name RoomLayout
extends RefCounted

enum { EMPTY, SOLID, ONE_WAY, HAZARD }

const GLYPHS := {".": EMPTY, "#": SOLID, "-": ONE_WAY, "^": HAZARD}
## Glyphs that place something in an empty cell; Room decides what each one spawns.
## torch, hound, ghost, fire skull, Bête de Cierge, grapple ring, forge, bow, axe ("manche"), short sword (d), spear (S),
## Gigan altar, Cierge votif (save point), wolf, Jument de Minuit, boss gate; town scenery: house,
## lamp, crate, crate stack, barrel, well, wagon, sign; furniture: table T, bed Y, shelves E, hearth O,
## cupboard R (see Prop); pickups, each in a chest: Larme de cierge,
## Cire, technique scroll, Cœur (see Room.PICKUPS); y a jar of bronze.
const ENTITY_GLYPHS := "*hgsBofamcvwNGHLkKburptxqnezjiClD%AM1234567890U&PVFQdSJTYEORy"
## A false wall: solid stone until broken (see BreakableWall). Listed among the entities too.
const SECRET_WALL := "W"
## A cracked slab: solid floor until the Bailli's iron ball comes down on it (see BreakableWall).
const CRACKED_SLAB := "="

var width := 0
var height := 0
## [[glyph: String, cell: Vector2i], ...] in reading order.
var entities: Array = []
var _cells := PackedInt32Array()


## Rows of unequal length are an error: the layout comes back empty.
static func parse(text: String) -> RoomLayout:
	var layout := RoomLayout.new()
	if text.strip_edges().is_empty():
		push_error("RoomLayout: layout text is empty. Draw the room with . # - ^ and %s" % ENTITY_GLYPHS)
		return layout
	var rows := text.strip_edges().split("\n")
	var width := rows[0].length()
	for y in rows.size():
		var row := rows[y]
		if row.length() != width:
			push_error("RoomLayout: row \"%s\" has %d columns, expected %d. Fix the layout text." % [row, row.length(), width])
			return RoomLayout.new()
		for x in width:
			var glyph := row[x]
			if glyph in ENTITY_GLYPHS:
				layout.entities.append([glyph, Vector2i(x, y)])
				glyph = "."
			elif glyph == SECRET_WALL or glyph == CRACKED_SLAB:
				layout.entities.append([glyph, Vector2i(x, y)])
				glyph = "#"
			if not GLYPHS.has(glyph):
				push_error("RoomLayout: unknown glyph \"%s\". Use . # - ^ or %s" % [glyph, ENTITY_GLYPHS])
				return RoomLayout.new()
			layout._cells.append(GLYPHS[glyph])
	layout.width = width
	layout.height = rows.size()
	return layout


## Opens a cell for good (a false wall broken).
func clear(x: int, y: int) -> void:
	_cells[y * width + x] = EMPTY


## Changes a cell while the room stands (a boss's arena reshaping itself).
func set_cell(x: int, y: int, kind: int) -> void:
	_cells[y * width + x] = kind


func cell(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return EMPTY
	return _cells[y * width + x]


## Outside the room counts as solid: walls and floors run on past its edges.
func is_solid(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= width or y >= height:
		return true
	return _cells[y * width + x] == SOLID
