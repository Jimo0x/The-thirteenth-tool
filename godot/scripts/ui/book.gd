class_name Book
extends CanvasLayer
## Le Livre: Ysolde's book, opened with its own button. It pauses the game like the pause menu but
## lies open on two pages, with a ribbon per chapter: Arsenal (the weapons, their path of upgrades,
## which hand holds which), Compétences (the skill tree, bought with Cire), Techniques (the one held
## ready), Bestiaire (the Redites faced) and Carte (the rooms walked, where pins can be set). The
## page buttons turn the chapters; the map button opens the book straight on the Carte.

const CHAPTERS := ["Arsenal", "Compétences", "Techniques", "Bestiaire", "Carte"]
const MAP := 4
## The Carte across both pages: 2 px per tile, panned with the directions.
const MAP_RECT := Rect2(42, 50, 396, 176)
const MAP_ZOOM := 2.0
const MAP_PAN := 90.0
const PIN_REACH := 4.0
const PINS := [
	{name = "Repère", color = Color("#8a2a18")},
	{name = "Trésor", color = Color("#b07a10")},
	{name = "Danger", color = Color("#2b1c12")},
	{name = "Mystère", color = Color("#2a4a8a")},
]
const COVER := Rect2(26, 24, 428, 226)
const LEFT := Rect2(36, 32, 200, 210)
const RIGHT := Rect2(244, 32, 200, 210)
const SPINE := 240.0
const PAPER := Color("#d8c59c")
const PAPER_SHADE := Color("#b9a479")
const LEATHER := Color("#3b2216")
const INK := Color("#2b1c12")
const FADED := Color("#806c52")
const RED_INK := Color("#8a2a18")
const GOLD := Color("#e0b060")
const LIGHT := Color("#e9d9b8")
const OPEN_TIME := 0.18
const FLIP_TIME := 0.22
const ROW := 28.0
const SKILL_TOP := 104.0
const SKILL_STEP := 44.0

## The frame the book was closed on: the same Escape must not also open the pause menu.
static var last_closed_frame := -1

var chapter := 0
var cursor := 0
var _open := 0.0
var _flip := 0.0
var _flip_dir := 1
var _time := 0.0
var _canvas: Control
var _map_view: Control
## Where the Carte's cross stands, in world tiles.
var _map_cursor := Vector2.ZERO
var _pin_kind := 0


func _ready() -> void:
	layer = 11  # over the HUD; the pause menu (10) never shows at the same time
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"book")
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_book)
	add_child(_canvas)
	_map_view = Control.new()
	_map_view.clip_contents = true
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_view.size = MAP_RECT.size
	_map_view.draw.connect(_draw_map)
	add_child(_map_view)
	visible = false


func is_open() -> bool:
	return visible


func open(on_map := false) -> void:
	visible = true
	cursor = 0
	if on_map:
		chapter = MAP
	var player := _player()
	if player != null and player.room != null:
		_map_cursor = WorldMap.to_world(player.room.scene_file_path, player.position)
	_open = 0.0
	get_tree().paused = true
	Sound.play(&"menu_move", 0.0, -2.0)


func close() -> void:
	visible = false
	get_tree().paused = false
	last_closed_frame = Engine.get_process_frames()


## Next (1) or previous (-1) chapter, with a page turning over.
func turn(step: int) -> void:
	chapter = (chapter + step + CHAPTERS.size()) % CHAPTERS.size()
	cursor = 0
	_flip = 1.0
	_flip_dir = step
	Sound.play(&"menu_move", 0.1, -4.0)


func _process(delta: float) -> void:
	_time += delta
	var player := _player()
	if not is_open():
		var map := Input.is_action_just_pressed(&"map")
		if (map or Input.is_action_just_pressed(&"book")) and not get_tree().paused and player != null and not player.is_dead():
			open(map)
		return
	_open = minf(1.0, _open + delta / OPEN_TIME)
	_flip = maxf(0.0, _flip - delta / FLIP_TIME)
	_canvas.queue_redraw()
	_map_view.visible = chapter == MAP
	_map_view.position = MAP_RECT.position + Vector2(0, _lift())
	_map_view.queue_redraw()
	if player == null or Input.is_action_just_pressed(&"book") or Input.is_action_just_pressed(&"map") or Input.is_action_just_pressed(&"ui_cancel"):
		close()
	elif Input.is_action_just_pressed(&"page_next"):
		turn(1)
	elif Input.is_action_just_pressed(&"page_prev"):
		turn(-1)
	elif chapter == MAP:
		_navigate_map(player.arsenal, delta)
	else:
		_navigate(player.arsenal)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _rows() -> int:
	match chapter:
		0:
			return Weapons.ALL.size()
		1:
			return Skills.ALL.size()
		2:
			return Techniques.ALL.size()
	return Bestiary.ALL.size()


func _navigate(arsenal: Arsenal) -> void:
	var step := int(MenuInput.down()) - int(MenuInput.up())
	if chapter == 1:
		# The skill tree: up/down along a branch, left/right across branches.
		var branch := cursor / 3
		var tier := cursor % 3
		tier = clampi(tier + step, 0, 2)
		branch = (branch + MenuInput.sideways() + 3) % 3
		_move_to(branch * 3 + tier)
	elif step != 0:
		_move_to((cursor + step + _rows()) % _rows())
	var jump := Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept")
	var attack := Input.is_action_just_pressed(&"attack")
	match chapter:
		0:
			var weapon: StringName = Weapons.ALL.keys()[cursor]
			if (jump or attack) and arsenal.levels.has(weapon) and arsenal.equip(weapon, 0 if jump else 1):
				Sound.play(&"gigan", 0.0, -6.0)
		1:
			if jump or attack:
				var skill := _skill_at(cursor)
				Sound.play(&"gigan" if arsenal.learn(skill) else &"menu_move", 0.0, -6.0)
		2:
			if (jump or attack) and arsenal.equip_technique(Techniques.ALL.keys()[cursor]):
				Sound.play(&"gigan", 0.0, -6.0)


## Directions pan the cross; jump sets or lifts a pin, attack picks the kind of pin.
func _navigate_map(arsenal: Arsenal, delta: float) -> void:
	_map_cursor += Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") * MAP_PAN / MAP_ZOOM * delta
	if Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept"):
		arsenal.toggle_pin(_map_cursor, _pin_kind, PIN_REACH)
		Sound.play(&"gigan", 0.0, -8.0)
	elif Input.is_action_just_pressed(&"attack"):
		_pin_kind = (_pin_kind + 1) % PINS.size()
		Sound.play(&"menu_move", 0.0, -6.0)


func _move_to(row: int) -> void:
	if row == cursor:
		return
	cursor = row
	Sound.play(&"menu_move", 0.05, -8.0)


func _skill_at(index: int) -> StringName:
	return Skills.in_branch(index / 3)[index % 3]


func _draw_book() -> void:
	var player := _player()
	if player == null:
		return
	var arsenal := player.arsenal
	_canvas.draw_rect(Rect2(Vector2.ZERO, _canvas.size), Color(0, 0, 0, 0.6 * _open))
	_canvas.draw_set_transform(Vector2(0, _lift()))
	_draw_ribbons()
	_draw_cover()
	_draw_paper(LEFT, 1.0)
	_draw_paper(RIGHT, -1.0)
	match chapter:
		0:
			_draw_arsenal(arsenal)
		1:
			_draw_skills(arsenal)
		2:
			_draw_techniques(arsenal, player.fervour)
		3:
			_draw_bestiary(arsenal)
		MAP:
			_draw_map_page()
	_draw_flip()
	_canvas.draw_set_transform(Vector2.ZERO)
	_draw_hints()


## One ribbon per chapter hanging over the top of the cover; the open chapter's is longer and red.
func _draw_ribbons() -> void:
	var width := COVER.size.x / CHAPTERS.size()
	for i in CHAPTERS.size():
		var current := i == chapter
		var height := 18.0 if current else 14.0
		var tab := Rect2(COVER.position.x + i * width + 6, COVER.position.y - height, width - 12, height)
		_canvas.draw_rect(tab.grow(1.0), Color.BLACK)
		_canvas.draw_rect(tab, RED_INK if current else LEATHER.lightened(0.15))
		_canvas.draw_rect(Rect2(tab.position, Vector2(tab.size.x, 1)), GOLD if current else Color(GOLD, 0.25))
		if current:
			_canvas.draw_colored_polygon(Hud.diamond(Vector2(tab.get_center().x, tab.position.y + 1), 2.0), GOLD)
		_text(tab.position + Vector2(0, 11), CHAPTERS[i], GOLD if current else FADED.lightened(0.3), 11, HORIZONTAL_ALIGNMENT_CENTER, tab.size.x)


## Tooled leather: grain, a gilt line pressed inside the edge, gilt brackets at the corners, the
## clasp on the fore-edge and a dark spine down the middle.
func _draw_cover() -> void:
	_canvas.draw_rect(COVER.grow(2.0), Color.BLACK)
	_canvas.draw_rect(COVER, LEATHER)
	for i in 18:  # the grain, the same on every opening
		var at := COVER.position + Vector2(fmod(i * 97.0, COVER.size.x), fmod(i * 53.0, COVER.size.y))
		_canvas.draw_line(at, at + Vector2(10 + i % 7, 1), LEATHER.darkened(0.25), 1.0)
	_canvas.draw_rect(COVER.grow(-4.0), Color(GOLD, 0.35), false, 1.0)
	var corners := [[COVER.position, Vector2(1, 1)], [Vector2(COVER.end.x, COVER.position.y), Vector2(-1, 1)], [COVER.end, Vector2(-1, -1)], [Vector2(COVER.position.x, COVER.end.y), Vector2(1, -1)]]
	for corner: Array in corners:
		var at: Vector2 = corner[0] + corner[1] * 2.0
		var way: Vector2 = corner[1]
		_canvas.draw_colored_polygon(PackedVector2Array([at, at + Vector2(14 * way.x, 0), at + Vector2(10 * way.x, 3 * way.y), at + Vector2(3 * way.x, 3 * way.y), at + Vector2(3 * way.x, 10 * way.y), at + Vector2(0, 14 * way.y)]), GOLD.darkened(0.2))
		_canvas.draw_circle(at + way * 4.0, 1.5, GOLD.lightened(0.3))
	_canvas.draw_rect(Rect2(COVER.end.x - 3, COVER.get_center().y - 10, 9, 20), Color.BLACK)
	_canvas.draw_rect(Rect2(COVER.end.x - 2, COVER.get_center().y - 9, 7, 18), GOLD.darkened(0.3))
	_canvas.draw_circle(Vector2(COVER.end.x + 1.5, COVER.get_center().y), 2.0, LEATHER)
	_canvas.draw_rect(Rect2(SPINE - 4, COVER.position.y, 8, COVER.size.y), LEATHER.darkened(0.4))


## A page: the stack of leaves under it, aged edges, a few old stains, darker towards the spine
## (`spine_side` 1 = the spine is on its right) and a faded flourish in the outer corners.
func _draw_paper(rect: Rect2, spine_side: float) -> void:
	var outer := -spine_side
	for i in [3, 2, 1]:  # the leaves beneath, peeking out on the fore-edge and the foot
		var leaf := Rect2(rect.position + Vector2(outer * i * 1.5 if outer > 0 else outer * i * 1.5, i * 1.5), rect.size)
		_canvas.draw_rect(leaf, PAPER_SHADE.darkened(0.1 * i))
		_canvas.draw_rect(leaf, Color(INK, 0.25), false, 1.0)
	_canvas.draw_rect(rect, PAPER)
	for i in 4:  # browned edges
		_canvas.draw_rect(rect.grow(-i), Color(PAPER_SHADE, 0.35 - i * 0.08), false, 1.0)
	for i in 3:  # faint stains
		var at := rect.position + Vector2(fmod(i * 71.0 + rect.position.x, rect.size.x - 30) + 15, fmod(i * 113.0, rect.size.y - 40) + 20)
		_canvas.draw_circle(at, 10.0 + i % 2 * 6.0, Color(PAPER_SHADE, 0.08))
	for i in 8:
		var band := Rect2(rect.end.x - (i + 1) * 3 if spine_side > 0 else rect.position.x + i * 3, rect.position.y, 3, rect.size.y)
		_canvas.draw_rect(band, Color(PAPER_SHADE.darkened(0.15), 0.55 - i * 0.07))
	for top in [true, false]:
		var corner := Vector2(rect.position.x + 6 if outer < 0 else rect.end.x - 6, rect.position.y + 6 if top else rect.end.y - 6)
		var way := Vector2(1 if outer < 0 else -1, 1 if top else -1)
		_canvas.draw_line(corner, corner + Vector2(12 * way.x, 0), Color(RED_INK, 0.35), 1.0)
		_canvas.draw_line(corner, corner + Vector2(0, 12 * way.y), Color(RED_INK, 0.35), 1.0)
		_canvas.draw_arc(corner + way * 4.0, 2.5, 0.0, TAU * 0.75, 8, Color(RED_INK, 0.35), 1.0)


func _draw_title(page: Rect2, title: String) -> void:
	_text(page.position + Vector2(0, 24), title, RED_INK, 22, HORIZONTAL_ALIGNMENT_CENTER, page.size.x)
	# A flourish under the title: rules thinning outwards, curls at the ends, a diamond between.
	var mid := Vector2(page.position.x + page.size.x / 2.0, page.position.y + 31)
	for side in [-1.0, 1.0]:
		_canvas.draw_line(mid + Vector2(side * 5, 0), mid + Vector2(side * 30, 0), Color(RED_INK, 0.7), 1.0)
		_canvas.draw_line(mid + Vector2(side * 30, 0), mid + Vector2(side * 55, 0), Color(RED_INK, 0.35), 1.0)
		_canvas.draw_arc(mid + Vector2(side * 58, -2), 2.5, 0.0, TAU * 0.8, 8, Color(RED_INK, 0.5), 1.0)
	_canvas.draw_colored_polygon(Hud.diamond(mid, 2.5), RED_INK)


func _draw_arsenal(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Arsenal")
	_text(LEFT.position + Vector2(10, 46), "Bronze : %d · se dépense à la Forge" % arsenal.bronze, FADED)
	var ids: Array = Weapons.ALL.keys()
	for i in ids.size():
		var weapon: StringName = ids[i]
		var top := LEFT.position.y + 50 + i * ROW
		var owned := arsenal.levels.has(weapon)
		if i == cursor:
			_canvas.draw_rect(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, ROW - 2), Color(PAPER_SHADE, 0.9))
		if not owned:
			_text(Vector2(LEFT.position.x + 40, top + 18), "— ? —", FADED)
			continue
		var level := arsenal.level(weapon)
		_draw_weapon_icon(weapon, Vector2(LEFT.position.x + 20, top + ROW / 2.0 - 1), _on_paper(Weapons.level_data(weapon, level).color), 2.0)
		_text(Vector2(LEFT.position.x + 40, top + 13), Weapons.ALL[weapon].name, INK)
		_text(Vector2(LEFT.position.x + 40, top + 25), "niv. %d · %s" % [level, Weapons.level_data(weapon, level).title], FADED)
		var hand := arsenal.slots.find(weapon)
		if hand != -1:
			_text(Vector2(LEFT.end.x - 52, top + 13), "main " + "AB"[hand], RED_INK, 11, HORIZONTAL_ALIGNMENT_RIGHT, 44)
	var selected: StringName = ids[cursor]
	if arsenal.levels.has(selected):
		_paragraph(Vector2(LEFT.position.x + 10, LEFT.position.y + 180), Weapons.ALL[selected].blurb, INK, LEFT.size.x - 20)
	_draw_upgrade_path(selected, arsenal)


## The weapon's five levels as a column of seals, each with what it adds.
func _draw_upgrade_path(weapon: StringName, arsenal: Arsenal) -> void:
	if not arsenal.levels.has(weapon):
		_draw_title(RIGHT, "???")
		_paragraph(RIGHT.position + Vector2(12, 60), "Une arme qu'Ysolde n'a pas encore trouvée.", FADED, RIGHT.size.x - 24)
		return
	_draw_title(RIGHT, Weapons.ALL[weapon].name)
	var level := arsenal.level(weapon)
	var x := RIGHT.position.x + 18
	var previous: Array = []
	for i in Weapons.MAX_LEVEL:
		var data := Weapons.level_data(weapon, i + 1)
		var at := Vector2(x, RIGHT.position.y + 48 + i * 32)
		var reached := i < level
		if i < Weapons.MAX_LEVEL - 1:
			_canvas.draw_line(at + Vector2(0, 6), at + Vector2(0, 26), RED_INK if i + 1 < level else FADED, 2.0)
		_canvas.draw_circle(at, 6.0, RED_INK if reached else PAPER)
		_canvas.draw_arc(at, 6.0, 0.0, TAU, 16, RED_INK if reached else FADED, 1.5)
		if reached:
			_canvas.draw_circle(at, 2.0, GOLD)
		var heading: String = "%d. %s" % [i + 1, data.title]
		if not reached:
			heading += "  · %d Br." % Weapons.UPGRADE_COST[i]
		_text(at + Vector2(12, 4), heading, INK if reached else FADED)
		var gained: Array = data.techs.filter(func(tech: StringName) -> bool: return tech not in previous)
		var detail := "dégâts %d" % data.damage
		if not gained.is_empty():
			detail += " · " + ", ".join(gained.map(func(tech: StringName) -> String: return Weapons.TECH_NAMES[tech]))
		_text(at + Vector2(12, 16), detail, RED_INK if reached else FADED)
		previous = data.techs


func _draw_skills(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Compétences")
	_text(LEFT.position + Vector2(10, 46), "Cire : %d" % arsenal.cire, FADED)
	for branch in 3:
		var x := _branch_x(branch)
		_text(Vector2(x - 32, LEFT.position.y + 66), Skills.BRANCHES[branch], RED_INK, 11, HORIZONTAL_ALIGNMENT_CENTER, 64)
		var ids := Skills.in_branch(branch)
		for tier in ids.size():
			var id: StringName = ids[tier]
			var at := Vector2(x, LEFT.position.y + SKILL_TOP - 32 + tier * SKILL_STEP + 18)
			if tier > 0:
				_canvas.draw_line(at - Vector2(0, SKILL_STEP - 10), at - Vector2(0, 10), RED_INK if arsenal.has_skill(id) else FADED, 2.0)
			var learnt := arsenal.has_skill(id)
			var open := arsenal.can_learn(id)
			_canvas.draw_circle(at, 9.0, RED_INK if learnt else PAPER_SHADE if open else PAPER)
			_canvas.draw_arc(at, 9.0, 0.0, TAU, 20, GOLD if learnt else INK if open else FADED, 1.5)
			for drop in Skills.ALL[id].cost:
				_canvas.draw_circle(at + Vector2((drop - (Skills.ALL[id].cost - 1) / 2.0) * 5.0, 0), 1.5, GOLD if learnt else FADED)
			if branch * 3 + tier == cursor:
				_canvas.draw_arc(at, 12.0 + sin(_time * 6.0), 0.0, TAU, 24, RED_INK, 1.5)
	var skill := _skill_at(cursor)
	var data: Dictionary = Skills.ALL[skill]
	_draw_title(RIGHT, Skills.BRANCHES[data.branch])
	_text(RIGHT.position + Vector2(12, 52), data.name, RED_INK)
	_paragraph(RIGHT.position + Vector2(12, 68), data.text, INK, RIGHT.size.x - 24)
	_text(RIGHT.position + Vector2(12, 130), "Coût : %d Cire" % data.cost, FADED)
	var status := "Apprise."
	if not arsenal.has_skill(skill):
		if data.needs != &"" and not arsenal.has_skill(data.needs):
			status = "Il faut d'abord : %s." % Skills.ALL[data.needs].name
		elif arsenal.cire < data.cost:
			status = "Pas assez de Cire."
		else:
			status = "Confirmer : l'apprendre."
	_paragraph(RIGHT.position + Vector2(12, 146), status, RED_INK, RIGHT.size.x - 24)
	_paragraph(RIGHT.position + Vector2(12, 180), "La Cire tombe des boss et se trouve hors des sentiers.", FADED, RIGHT.size.x - 24)


func _branch_x(branch: int) -> float:
	return LEFT.position.x + 36 + branch * 64


func _draw_techniques(arsenal: Arsenal, fervour: float) -> void:
	_draw_title(LEFT, "Techniques")
	_text(LEFT.position + Vector2(10, 50), "Ferveur : %d / %d" % [int(fervour), int(Techniques.FERVOUR_MAX)], FADED)
	var gauge := Rect2(LEFT.position + Vector2(10, 56), Vector2(LEFT.size.x - 20, 6))
	_canvas.draw_rect(gauge.grow(1.0), INK)
	_canvas.draw_rect(gauge, PAPER)
	_canvas.draw_rect(Rect2(gauge.position, Vector2(gauge.size.x * fervour / Techniques.FERVOUR_MAX, gauge.size.y)), RED_INK)
	for third in [1, 2]:
		var x: float = gauge.position.x + gauge.size.x * third / 3.0
		_canvas.draw_line(Vector2(x, gauge.position.y), Vector2(x, gauge.end.y), INK, 1.0)
	var ids: Array = Techniques.ALL.keys()
	for i in ids.size():
		var id: StringName = ids[i]
		var top := LEFT.position.y + 74 + i * ROW
		if i == cursor:
			_canvas.draw_rect(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, ROW - 4), Color(PAPER_SHADE, 0.9))
		var known := id in arsenal.techniques
		_text(Vector2(LEFT.position.x + 26, top + 17), Techniques.ALL[id].name if known else "— ? —", INK if known else FADED)
		if arsenal.technique == id:
			var at := Vector2(LEFT.position.x + 14, top + 13)
			_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(4, 0), at + Vector2(0, 5), at + Vector2(-4, 0)]), RED_INK)
	_paragraph(Vector2(LEFT.position.x + 10, LEFT.position.y + 176), "Chaque coup porté remplit la Ferveur ; une technique en coûte un tiers.", FADED, LEFT.size.x - 20)
	var selected: StringName = ids[cursor]
	var data: Dictionary = Techniques.ALL[selected]
	if selected not in arsenal.techniques:
		_draw_title(RIGHT, "???")
		_paragraph(RIGHT.position + Vector2(12, 56), "Pas encore apprise.\nOrigine : %s." % data.where, FADED, RIGHT.size.x - 24)
		return
	_draw_title(RIGHT, data.name)
	_paragraph(RIGHT.position + Vector2(12, 56), data.text, INK, RIGHT.size.x - 24)
	_text(RIGHT.position + Vector2(12, 132), "Origine : %s" % data.where, FADED)
	_text(RIGHT.position + Vector2(12, 150), "Se lance avec : %s" % ControllerGlyphs.label(&"technique", InputDevice.family), FADED)
	_text(RIGHT.position + Vector2(12, 172), "Tenue prête." if arsenal.technique == selected else "Confirmer : la tenir prête.", RED_INK)


func _draw_bestiary(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Bestiaire")
	_text(LEFT.position + Vector2(10, 46), "%d / %d rencontrés" % [arsenal.seen.size(), Bestiary.ALL.size()], FADED)
	var ids: Array = Bestiary.ALL.keys()
	for i in ids.size():
		var id: StringName = ids[i]
		var top := LEFT.position.y + 56 + i * 24
		if i == cursor:
			_canvas.draw_rect(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, 22), Color(PAPER_SHADE, 0.9))
		var seen := id in arsenal.seen
		_text(Vector2(LEFT.position.x + 14, top + 15), Bestiary.ALL[id].name if seen else "— ? —", INK if seen else FADED)
	var selected: StringName = ids[cursor]
	var data: Dictionary = Bestiary.ALL[selected]
	if selected not in arsenal.seen:
		_draw_title(RIGHT, "???")
		_paragraph(RIGHT.position + Vector2(12, 56), "Une Redite qu'Ysolde n'a pas encore affrontée.", FADED, RIGHT.size.x - 24)
		return
	var portrait := Bestiary.portrait(selected)
	var frame := Rect2(RIGHT.position + Vector2(12, 8), Vector2(RIGHT.size.x - 24, 78))
	var size := Vector2(portrait.get_width(), portrait.get_height())
	var fit := minf(frame.size.x / size.x, frame.size.y / size.y)
	fit = floorf(fit) if fit >= 1.0 else fit
	_canvas.draw_rect(frame, Color(INK, 0.85))
	_canvas.draw_texture_rect(portrait, Rect2(frame.get_center() - size * fit / 2.0, size * fit), false)
	_text(RIGHT.position + Vector2(0, 104), data.name, RED_INK, 11, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x)
	_paragraph(RIGHT.position + Vector2(12, 120), data.lore, INK, RIGHT.size.x - 24)
	_paragraph(RIGHT.position + Vector2(12, 172), "Conseil : " + data.tip, FADED, RIGHT.size.x - 24)


## The Carte's frame and legend; the rooms themselves are drawn by _draw_map in a clipped view.
func _draw_map_page() -> void:
	var spread := Rect2(LEFT.position, RIGHT.end - LEFT.position)
	_canvas.draw_rect(spread, PAPER)
	_canvas.draw_line(Vector2(SPINE, spread.position.y), Vector2(SPINE, spread.end.y), Color(PAPER_SHADE, 0.6), 2.0)
	_text(Vector2(spread.position.x, spread.position.y + 14), "Carte de Sainte-Vesprée", RED_INK, 11, HORIZONTAL_ALIGNMENT_CENTER, spread.size.x)
	_canvas.draw_rect(MAP_RECT.grow(1.0), Color(INK, 0.6), false, 1.0)
	var kind: Dictionary = PINS[_pin_kind]
	_draw_pin(Vector2(spread.position.x + 14, spread.end.y - 7), _pin_kind)
	_text(Vector2(spread.position.x + 24, spread.end.y - 3), "%s   ·   Saut : poser / retirer   ·   Attaque : autre repère" % kind.name, INK)


## The rooms Ysolde has walked, her place (blinking), the Cierges votifs and the pins.
func _draw_map() -> void:
	var player := _player()
	if player == null:
		return
	var offset := _map_view.size / 2.0 - _map_cursor * MAP_ZOOM
	var rooms := WorldMap.rooms()
	for path in player.arsenal.rooms_seen:
		if not rooms.has(path):
			continue
		var room: Dictionary = rooms[path]
		var area := Rect2(offset + Vector2(room.origin) * MAP_ZOOM, Vector2(room.size) * MAP_ZOOM)
		_map_view.draw_texture_rect(room.picture, area, false)
		_map_view.draw_rect(area, Color(RED_INK, 0.5), false, 1.0)
		for shrine: Vector2i in room.shrines:
			var at := offset + (Vector2(room.origin + shrine) + Vector2(0.5, 0.5)) * MAP_ZOOM
			_map_view.draw_rect(Rect2(at - Vector2(1.5, 3), Vector2(3, 5)), GOLD.darkened(0.2))
	for pin in player.arsenal.pins:
		_draw_pin(offset + Vector2(pin.x, pin.y) * MAP_ZOOM, pin.kind, _map_view)
	if player.room != null and fmod(_time, 0.8) < 0.55:
		var here := offset + WorldMap.to_world(player.room.scene_file_path, player.position) * MAP_ZOOM
		_map_view.draw_circle(here, 3.0, Color.BLACK)
		_map_view.draw_circle(here, 2.0, Color("#e0402a"))
	var cross := _map_view.size / 2.0
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_map_view.draw_line(cross + side * 3.0, cross + side * 7.0, INK, 1.0)


func _draw_pin(at: Vector2, kind: int, on: CanvasItem = null) -> void:
	var canvas: CanvasItem = on if on != null else _canvas
	var color: Color = PINS[kind].color
	match kind:
		0:
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 0), at + Vector2(0, 4), at + Vector2(-3, 0)]), color)
		1:
			for i in 5:
				canvas.draw_line(at, at + Vector2.from_angle(-PI / 2.0 + i * TAU / 5.0) * 4.0, color, 1.5)
		2:
			canvas.draw_line(at + Vector2(-3, -3), at + Vector2(3, 3), color, 1.5)
			canvas.draw_line(at + Vector2(3, -3), at + Vector2(-3, 3), color, 1.5)
		3:
			canvas.draw_arc(at, 3.0, 0.0, TAU, 12, color, 1.5)
			canvas.draw_circle(at, 1.0, color)


func _lift() -> float:
	return (1.0 - ease(_open, 0.4)) * 40.0


## A page turning over the spine: its width follows the cosine of the turn.
func _draw_flip() -> void:
	if _flip <= 0.0:
		return
	var width := cos((1.0 - _flip) * PI) * RIGHT.size.x * _flip_dir
	var page := Rect2(SPINE, LEFT.position.y, width, LEFT.size.y).abs()
	_canvas.draw_rect(page, PAPER.darkened(0.15 * (1.0 - absf(width) / RIGHT.size.x)))
	_canvas.draw_rect(page, PAPER_SHADE, false, 1.0)


func _draw_hints() -> void:
	var family := InputDevice.family
	var hint := "%s / %s : chapitre   ·   Saut : choisir" % [ControllerGlyphs.label(&"page_prev", family), ControllerGlyphs.label(&"page_next", family)]
	if chapter == MAP:
		hint = "%s / %s : chapitre   ·   Directions : parcourir la carte" % [ControllerGlyphs.label(&"page_prev", family), ControllerGlyphs.label(&"page_next", family)]
	if chapter == 0:
		hint = "%s / %s : chapitre   ·   Saut : main A   ·   Attaque : main B" % [ControllerGlyphs.label(&"page_prev", family), ControllerGlyphs.label(&"page_next", family)]
	hint += "   ·   %s : fermer" % ControllerGlyphs.label(&"book", family)
	_canvas.draw_string_outline(_font(), Vector2(0, 264), hint, HORIZONTAL_ALIGNMENT_CENTER, 480, 11, 3, Color.BLACK)
	_canvas.draw_string(_font(), Vector2(0, 264), hint, HORIZONTAL_ALIGNMENT_CENTER, 480, 11, LIGHT)


## Weapon tints are HDR (bright for the glow); on paper they are inked darker.
func _on_paper(tint: Color) -> Color:
	return tint.clamp().darkened(0.45)


func _draw_weapon_icon(weapon: StringName, at: Vector2, color: Color, zoom: float) -> void:
	_canvas.draw_set_transform(at + Vector2(0, _lift()), 0.0, Vector2.ONE * zoom)
	Hud.draw_weapon(_canvas, weapon, Vector2.ZERO, color)
	_canvas.draw_set_transform(Vector2(0, _lift()))


func _font() -> Font:
	return _canvas.get_theme_default_font()


func _text(at: Vector2, text: String, color: Color, size := 11, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	_canvas.draw_string(_font(), at, text, align, width, size, color)


func _paragraph(at: Vector2, text: String, color: Color, width: float) -> void:
	_canvas.draw_multiline_string(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, width, 11, -1, color)
