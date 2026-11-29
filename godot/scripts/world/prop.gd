class_name Prop
extends Sprite2D
## Scenery standing on the street: houses behind the walkway, lamps, crates, barrels, a well, a
## wagon; and indoors the furniture (tools/assets/draw_interior.py): table, bed, shelves, hearth,
## cupboard. Placed by a layout glyph; it stands on the floor below its cell, centred on it.

const DIR := "res://assets/gothicvania/town/props/"
const INDOORS := "res://assets/interior/"
## glyph -> textures (houses pick one by column so a street does not repeat itself).
const KINDS := {
	"H": [preload(DIR + "house_a.png"), preload(DIR + "house_b.png"), preload(DIR + "house_c.png")],
	"L": [preload(DIR + "street_lamp.png")],
	"k": [preload(DIR + "crate.png")],
	"K": [preload(DIR + "crate_stack.png")],
	"b": [preload(DIR + "barrel.png")],
	"u": [preload(DIR + "well.png")],
	"r": [preload(DIR + "wagon.png")],
	"p": [preload(DIR + "sign.png")],
	"T": [preload(INDOORS + "table.png")],
	"Y": [preload(INDOORS + "bed.png")],
	"E": [preload(INDOORS + "shelves.png")],
	"O": [preload(INDOORS + "hearth.png")],
	"R": [preload(INDOORS + "cupboard.png")],
}
## Lit things: glyph -> [colour, depth of the flame below the prop's top].
const LIGHTS := {"L": [Color(1.0, 0.75, 0.45), 12.0], "O": [Color(1.0, 0.6, 0.3), 38.0]}
## Houses are scenery, dimmed and pushed back so the walkable street reads in front of them.
const HOUSE_TINT := Color(0.62, 0.66, 0.78)
const HOUSE_Z := -6
const SMALL_Z := -2


static func make(glyph: String, cell: Vector2i) -> Prop:
	var prop := Prop.new()
	var choices: Array = KINDS[glyph]
	prop.texture = choices[posmod(cell.x * 7 + cell.y, choices.size())]
	prop.centered = false
	prop.offset = Vector2(-prop.texture.get_width() / 2.0, -prop.texture.get_height())
	prop.position = Vector2((cell.x + 0.5) * Room.TILE, (cell.y + 1) * Room.TILE)
	prop.z_index = HOUSE_Z if glyph == "H" else SMALL_Z
	if glyph == "H":
		prop.self_modulate = HOUSE_TINT
	if LIGHTS.has(glyph):
		var light := PointLight2D.new()
		light.texture = Ambience.light_texture()
		light.color = LIGHTS[glyph][0]
		light.energy = 1.2
		light.texture_scale = 0.8
		light.position = Vector2(0, -prop.texture.get_height() + LIGHTS[glyph][1])
		prop.add_child(light)
	return prop
