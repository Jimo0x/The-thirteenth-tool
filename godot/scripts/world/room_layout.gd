class_name RoomLayout
extends RefCounted

enum { EMPTY, SOLID, ONE_WAY, HAZARD }

const GLYPHS := {".": EMPTY, "#": SOLID, "-": ONE_WAY, "^": HAZARD}

var width := 0
var height := 0
var _cells := PackedInt32Array()


## Rows of unequal length are an error: the layout comes back empty.
static func parse(text: String) -> RoomLayout:
	var layout := RoomLayout.new()
	if text.strip_edges().is_empty():
		push_error("RoomLayout: layout text is empty. Draw the room with . # - ^")
		return layout
	var rows := text.strip_edges().split("\n")
	var width := rows[0].length()
	for row in rows:
		if row.length() != width:
			push_error("RoomLayout: row \"%s\" has %d columns, expected %d. Fix the layout text." % [row, row.length(), width])
			return layout
		for glyph in row:
			if not GLYPHS.has(glyph):
				push_error("RoomLayout: unknown glyph \"%s\". Use . # - ^" % glyph)
				return layout
			layout._cells.append(GLYPHS[glyph])
	layout.width = width
	layout.height = rows.size()
	return layout


func cell(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return EMPTY
	return _cells[y * width + x]
