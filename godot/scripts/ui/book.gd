class_name Book
extends CanvasLayer
## Le Livre: Ysolde's book, opened with its own button. It pauses the game like the pause menu but
## lies open on two pages, with a ribbon per chapter: Arsenal (the weapons, their path of upgrades,
## which hand holds which), Compétences (the skill tree, bought with Cire), Techniques (the one held
## ready), Bestiaire (the Redites faced), Mémoire (what she is after, and the Souvenirs gathered in
## the order of that night) and Carte (the rooms walked, where pins can be set). The
## page buttons turn the chapters; the map button opens the book straight on the Carte.

const CHAPTERS := ["Arsenal", "Gigans", "Compétences", "Techniques", "Bestiaire", "Quêtes", "Mémoire", "Carte"]
const ARSENAL := 0
const GIGANS := 1
const SKILLS := 2
const TECHNIQUES := 3
const BESTIARY := 4
const QUESTS := 5
const MEMORY := 6
const MAP := 7
## The Gigans' medallions, row by row.
const GIGAN_COLUMNS := 6
const GIGAN_GAP := 30.0
const GIGAN_RADIUS := 10.0
const GIGAN_INK := Color("#5a2a7a")
## The Carte across both pages: 2 px per tile (or the whole town at a glance), panned with the
## directions.
const MAP_RECT := Rect2(42, 58, 396, 158)
const MAP_ZOOMS := [2.0, 0.8]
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
const INK := Color("#22150c")
const FADED := Color("#6a5538")
const RED_INK := Color("#8a2a18")
const GOLD := Color("#e0b060")
const LIGHT := Color("#e9d9b8")
const OPEN_TIME := 0.18
const FLIP_TIME := 0.22
const ROW := 28.0
## The rose window of skills, on the left page: its centre, the radius of each tier, and how far
## apart (in radians) the two skills of a fork stand.
const ROSE_CENTRE := Vector2(136, 130)
const ROSE_RADII := [16.0, 33.0, 48.0, 63.0, 78.0]
const ROSE_FORK := 0.25
const ROSE_NODE := 6.5
const LEAD := Color("#1a1210")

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
var _map_zoom: float = MAP_ZOOMS[0]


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
	var player := _player()
	if on_map:
		chapter = MAP
	elif player != null and chapter not in chapters(player.arsenal):
		chapter = ARSENAL
	_read(player)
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
	var player := _player()
	var shown: Array[int] = chapters(player.arsenal) if player != null else [ARSENAL, MEMORY, MAP]
	chapter = shown[(shown.find(chapter) + step + shown.size()) % shown.size()]
	_read(player)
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


## The chapters Ysolde has a use for yet: a page opens once there is something to write on it, so
## a new player meets the systems one at a time.
static func chapters(arsenal: Arsenal) -> Array[int]:
	var shown: Array[int] = [ARSENAL]
	if not arsenal.gigans_owned.is_empty():
		shown.append(GIGANS)
	if arsenal.cire > 0 or not arsenal.skills.is_empty():
		shown.append(SKILLS)
	if not arsenal.techniques.is_empty():
		shown.append(TECHNIQUES)
	if not arsenal.seen.is_empty():
		shown.append(BESTIARY)
	if Quests.ALL.keys().any(func(id: StringName) -> bool: return Quests.offered(id, arsenal)):
		shown.append(QUESTS)
	shown.append_array([MEMORY, MAP])
	return shown


## The names of the chapters opened but not read yet (sealed on their ribbon, called out by the HUD).
static func unread(arsenal: Arsenal) -> Array:
	return chapters(arsenal).map(func(i: int) -> String: return CHAPTERS[i]).filter(func(name: String) -> bool: return "chapter:%s" % name not in arsenal.found)


func _read(player: Player) -> void:
	var id := "chapter:%s" % CHAPTERS[chapter]
	if player != null and id not in player.arsenal.found:
		player.arsenal.found.append(id)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _rows() -> int:
	match chapter:
		ARSENAL:
			return Weapons.ALL.size()
		GIGANS:
			return Gigans.ALL.size()
		SKILLS:
			return Skills.ALL.size()
		TECHNIQUES:
			return Techniques.ALL.size()
		QUESTS:
			return maxi(1, _quests(_player().arsenal).size())
		MEMORY:
			return maxi(1, _memories(_player().arsenal).size())
	return Bestiary.ALL.size()


func _navigate(arsenal: Arsenal) -> void:
	var step := int(MenuInput.down()) - int(MenuInput.up())
	if chapter == SKILLS:
		_move_in_rose(Vector2(MenuInput.sideways(), step))
	elif chapter == GIGANS:
		_move_in_grid(MenuInput.sideways() + step * GIGAN_COLUMNS)
	elif step != 0:
		_move_to((cursor + step + _rows()) % _rows())
	var jump := Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept")
	var attack := Input.is_action_just_pressed(&"attack")
	match chapter:
		ARSENAL:
			var weapon: StringName = Weapons.ALL.keys()[cursor]
			if (jump or attack) and arsenal.levels.has(weapon) and arsenal.equip(weapon, 0 if jump else 1):
				Sound.play(&"gigan", 0.0, -6.0)
		GIGANS:
			if jump or attack:
				Sound.play(&"gigan" if arsenal.toggle_gigan(Gigans.ALL.keys()[cursor]) else &"menu_move", 0.0, -6.0)
		SKILLS:
			if jump or attack:
				var skill := _skill_at(cursor)
				Sound.play(&"gigan" if arsenal.learn(skill) else &"menu_move", 0.0, -6.0)
		TECHNIQUES:
			if (jump or attack) and arsenal.equip_technique(Techniques.ALL.keys()[cursor]):
				Sound.play(&"gigan", 0.0, -6.0)


## Directions pan the cross; jump sets or lifts a pin, attack picks the kind of pin.
func _navigate_map(arsenal: Arsenal, delta: float) -> void:
	_map_cursor += Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") * MAP_PAN / _map_zoom * delta
	if Input.is_action_just_pressed(&"dash"):
		_map_zoom = MAP_ZOOMS[1] if _map_zoom == MAP_ZOOMS[0] else MAP_ZOOMS[0]
		Sound.play(&"menu_move", 0.0, -6.0)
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


## The rose's skills in a fixed order: branch by branch, from the centre out.
func _skill_at(index: int) -> StringName:
	return _rose_order()[index]


func _rose_order() -> Array:
	var order := []
	for branch in Skills.BRANCHES.size():
		order.append_array(Skills.in_branch(branch))
	return order


## A direction pressed in the rose moves to the nearest skill lying that way.
func _move_in_rose(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return
	var order := _rose_order()
	var from := _skill_position(order[cursor])
	var best := -1
	var best_score := INF
	for i in order.size():
		var offset := _skill_position(order[i]) - from
		if i == cursor or offset.normalized().dot(direction.normalized()) < 0.45:
			continue
		var score := offset.length() * (2.0 - offset.normalized().dot(direction.normalized()))
		if score < best_score:
			best_score = score
			best = i
	if best != -1:
		_move_to(best)


func _draw_book() -> void:
	var player := _player()
	if player == null:
		return
	var arsenal := player.arsenal
	_canvas.draw_rect(Rect2(Vector2.ZERO, _canvas.size), Color(0, 0, 0, 0.55 * _open))
	for i in 6:  # a vignette closing in round the book
		_canvas.draw_rect(Rect2(Vector2.ZERO, _canvas.size).grow(-i * 6.0), Color(0, 0, 0, 0.07 * _open), false, 6.0)
	_canvas.draw_set_transform(Vector2(0, _lift()))
	_draw_ribbons()
	_draw_cover()
	_draw_paper(LEFT, 1.0)
	_draw_paper(RIGHT, -1.0)
	match chapter:
		ARSENAL:
			_draw_arsenal(arsenal)
		GIGANS:
			_draw_gigans(arsenal)
		SKILLS:
			_draw_skills(arsenal)
		TECHNIQUES:
			_draw_techniques(arsenal, player.fervour)
		BESTIARY:
			_draw_bestiary(arsenal)
		QUESTS:
			_draw_quests(arsenal)
		MEMORY:
			_draw_memory(arsenal)
		MAP:
			_draw_map_page()
	_draw_flip()
	_canvas.draw_set_transform(Vector2.ZERO)
	_draw_hints()


## A leather tab per chapter standing above the cover, rounded at the top and edged with a gilt
## line; the open chapter's stands taller, in red, with a gem.
func _draw_ribbons() -> void:
	var player := _player()
	var shown: Array[int] = chapters(player.arsenal) if player != null else [chapter]
	var fresh := unread(player.arsenal) if player != null else []
	var width := COVER.size.x / CHAPTERS.size()
	for slot in shown.size():
		var i := shown[slot]
		var current := i == chapter
		var height := 17.0 if current else 13.0
		var tab := Rect2(COVER.position.x + slot * width + 3, COVER.position.y - height, width - 6, height + 2)
		var shape := _rounded_top(tab, 4.0)
		_canvas.draw_colored_polygon(_rounded_top(tab.grow(1.0), 5.0), Color.BLACK)
		_canvas.draw_colored_polygon(shape, Color("#7a1c14") if current else LEATHER.lightened(0.12))
		_canvas.draw_polyline(_rounded_top(tab.grow(-1.5), 3.0), Color(GOLD, 0.85 if current else 0.3), 0.6)
		if current:
			_canvas.draw_rect(Rect2(tab.position + Vector2(2, 2), Vector2(tab.size.x - 4, 3)), Color(1, 0.8, 0.5, 0.12))
			_canvas.draw_colored_polygon(Hud.diamond(Vector2(tab.get_center().x, tab.position.y + 2.5), 2.0), GOLD)
		_text(tab.position + Vector2(0, 10.5), CHAPTERS[i], GOLD.lightened(0.2) if current else Color("#a89070"), 9, HORIZONTAL_ALIGNMENT_CENTER, tab.size.x)
		if CHAPTERS[i] in fresh:
			_draw_wax(tab.position + Vector2(tab.size.x - 3, 2), 1.2)


## A rectangle with its top corners rounded off, as a closed polygon.
func _rounded_top(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(rect.position.x, rect.end.y)])
	for corner in [[rect.position + Vector2(radius, radius), PI], [Vector2(rect.end.x - radius, rect.position.y + radius), PI * 1.5]]:
		for k in 5:
			points.append(corner[0] + Vector2.from_angle(corner[1] + k * PI / 8.0) * radius)
	points.append(rect.end)
	return points


## The row under the cursor: a wash of red ink thinning out to the right, a bracket in the margin.
func _draw_row_highlight(rect: Rect2) -> void:
	for i in 8:
		var band := Rect2(rect.position + Vector2(rect.size.x * i / 8.0, 0), Vector2(rect.size.x / 8.0 + 0.5, rect.size.y))
		_canvas.draw_rect(band, Color(RED_INK, 0.16 * (1.0 - i / 8.0)))
	_canvas.draw_line(rect.position + Vector2(-1, 1), Vector2(rect.position.x - 1, rect.end.y - 1), RED_INK, 1.5)
	_canvas.draw_line(rect.position + Vector2(-1, 1), rect.position + Vector2(3, 1), RED_INK, 1.0)
	_canvas.draw_line(Vector2(rect.position.x - 1, rect.end.y - 1), Vector2(rect.position.x + 3, rect.end.y - 1), RED_INK, 1.0)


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
	for i in 5:  # candlelight: warmer and brighter in the middle of the page
		var glow := rect.grow(-rect.size.x * (0.12 + i * 0.07))
		_canvas.draw_rect(glow, Color(1.0, 0.95, 0.8, 0.045))
	for i in 14:  # fibres in the paper, the same on every opening
		var at := rect.position + Vector2(fmod(i * 37.0 + rect.position.x * 0.3, rect.size.x - 20.0) + 10.0, fmod(i * 61.0, rect.size.y - 20.0) + 10.0)
		_canvas.draw_line(at, at + Vector2(6 + i % 5, (i % 3) - 1), Color(PAPER_SHADE.darkened(0.1), 0.18), 0.5)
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
	# The folio at the foot of the page, in roman numerals.
	var folio: String = ["i", "ii", "iii", "iv", "v", "vi", "vii", "viii", "ix", "x"][(chapter * 2 + (0 if spine_side > 0 else 1)) % 10]
	if chapter != MAP:
		_text(Vector2(rect.position.x, rect.end.y - 3), "— %s —" % folio, Color(FADED, 0.7), 8, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x)


func _draw_title(page: Rect2, title: String) -> void:
	_canvas.draw_string(Fonts.TITLE, page.position + Vector2(0, 25), title, HORIZONTAL_ALIGNMENT_CENTER, page.size.x, 26, RED_INK)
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
	var row := ROW - 3.0  # five weapons and the blurb under them fill the page
	for i in ids.size():
		var weapon: StringName = ids[i]
		var top := LEFT.position.y + 50 + i * row
		var owned := arsenal.levels.has(weapon)
		if i == cursor:
			_draw_row_highlight(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, row - 1))
		if not owned:
			var unlock: int = Weapons.ALL[weapon].unlock
			_text(Vector2(LEFT.position.x + 40, top + 16), "— ? —" if arsenal.unlocked(weapon) else "— scellée · niveau %d —" % unlock, FADED)
			continue
		var level := arsenal.level(weapon)
		_draw_weapon_icon(weapon, Vector2(LEFT.position.x + 20, top + row / 2.0), _on_paper(Weapons.level_data(weapon, level).color), 2.0)
		_text(Vector2(LEFT.position.x + 40, top + 11), Weapons.ALL[weapon].name, INK)
		_text(Vector2(LEFT.position.x + 40, top + 22), "niv. %d · %s" % [level, Weapons.level_data(weapon, level).title], FADED)
		var hand := arsenal.slots.find(weapon)
		if hand != -1:
			_text(Vector2(LEFT.end.x - 52, top + 11), "main " + "AB"[hand], RED_INK, 11, HORIZONTAL_ALIGNMENT_RIGHT, 44)
	var selected: StringName = ids[cursor]
	if arsenal.levels.has(selected):
		_paragraph(Vector2(LEFT.position.x + 14, LEFT.position.y + 182), Weapons.ALL[selected].blurb, INK, LEFT.size.x - 28)
	_draw_upgrade_path(selected, arsenal)


## The weapon's five levels as a column of seals, each with what it adds.
func _draw_upgrade_path(weapon: StringName, arsenal: Arsenal) -> void:
	if not arsenal.levels.has(weapon):
		_draw_title(RIGHT, "???")
		_paragraph(RIGHT.position + Vector2(12, 60), "Une arme qu'Ysolde n'a pas encore trouvée.", FADED, RIGHT.size.x - 24)
		_paragraph(RIGHT.position + Vector2(12, 96), "Ysolde est au niveau %d ; chaque boss abattu l'élève d'un niveau." % arsenal.rank, RED_INK, RIGHT.size.x - 24)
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
	_draw_rose(arsenal)
	var skill := _skill_at(cursor)
	var data: Dictionary = Skills.ALL[skill]
	var branch: Dictionary = Skills.BRANCHES[data.branch]
	var glass: Color = branch.color
	_draw_title(RIGHT, branch.name)
	_paragraph(RIGHT.position + Vector2(14, 44), branch.text, FADED, RIGHT.size.x - 28, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_skill_node(skill, RIGHT.position + Vector2(RIGHT.size.x / 2.0, 82), 13.0, arsenal)
	_text(RIGHT.position + Vector2(0, 112), data.name, glass.darkened(0.25), 13, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x)
	_paragraph(RIGHT.position + Vector2(16, 128), data.text, INK, RIGHT.size.x - 32, HORIZONTAL_ALIGNMENT_CENTER)
	for drop in data.cost:
		_draw_wax(RIGHT.position + Vector2(RIGHT.size.x / 2.0 + (drop - (data.cost - 1) / 2.0) * 8.0, 168), 1.1)
	var status := "Apprise."
	if not arsenal.has_skill(skill):
		var needs: Array = data.needs
		if not needs.is_empty() and not needs.any(func(need: StringName) -> bool: return arsenal.has_skill(need)):
			status = "Il faut d'abord : %s." % " ou ".join(needs.map(func(need: StringName) -> String: return Skills.ALL[need].name))
		elif arsenal.cire < data.cost:
			status = "Pas assez de Cire (%d / %d)." % [arsenal.cire, data.cost]
		else:
			status = "Saut : l'apprendre pour %d Cire." % data.cost
	_paragraph(RIGHT.position + Vector2(14, 182), status, RED_INK, RIGHT.size.x - 28, HORIZONTAL_ALIGNMENT_CENTER)
	# The Cire in hand and how much of the rose is lit, along the foot of the left page.
	_draw_wax(LEFT.position + Vector2(14, LEFT.size.y - 12), 1.0)
	_text(LEFT.position + Vector2(20, LEFT.size.y - 8), "Cire : %d" % arsenal.cire, INK)
	_text(LEFT.position + Vector2(0, LEFT.size.y - 8), "%d / %d" % [arsenal.skills.size(), Skills.ALL.size()], FADED, 11, HORIZONTAL_ALIGNMENT_RIGHT, LEFT.size.x - 12)


## Where a skill sits in the rose: its petal's angle, its tier's radius, a fork turned aside.
func _skill_position(id: StringName) -> Vector2:
	var data: Dictionary = Skills.ALL[id]
	var angle: float = _petal_angle(data.branch) + data.side * ROSE_FORK
	return ROSE_CENTRE + Vector2.from_angle(angle) * ROSE_RADII[data.tier]


func _petal_angle(branch: int) -> float:
	return -PI / 2.0 + branch * TAU / Skills.BRANCHES.size()


## A rose window: a stone ring, dark glass with a tinted petal per branch, lead cames along the
## spokes, a bell at the heart, and the skills set in it as roundels of glass, joined by lead
## (lit gold once the way is open).
func _draw_rose(arsenal: Arsenal) -> void:
	var centre := ROSE_CENTRE
	var outer: float = ROSE_RADII[-1] + 11.0
	_canvas.draw_circle(centre, outer + 4.0, Color(INK, 0.9))
	_canvas.draw_circle(centre, outer + 2.5, PAPER_SHADE.darkened(0.25))
	_canvas.draw_circle(centre, outer, Color("#120c10"))
	var petal_width := TAU / Skills.BRANCHES.size()
	for branch in Skills.BRANCHES.size():
		var glass: Color = Skills.BRANCHES[branch].color
		var angle := _petal_angle(branch)
		var petal := PackedVector2Array([centre])
		for k in 13:
			var a := angle - petal_width * 0.46 + petal_width * 0.92 * k / 12.0
			petal.append(centre + Vector2.from_angle(a) * outer * (0.94 + 0.06 * sin(k / 12.0 * PI)))
		_canvas.draw_colored_polygon(petal, Color(glass.lightened(0.05), 0.6 + 0.05 * sin(_time * 1.5 + branch)))
		# Light through the glass: brighter towards the rim, as if the sky were behind it.
		var shine := PackedVector2Array([centre + Vector2.from_angle(angle) * outer * 0.5])
		for k in 9:
			var a := angle - petal_width * 0.3 + petal_width * 0.6 * k / 8.0
			shine.append(centre + Vector2.from_angle(a) * outer * 0.9)
		_canvas.draw_colored_polygon(shine, Color(glass.lightened(0.5), 0.18))
		_canvas.draw_polyline(petal + PackedVector2Array([centre]), LEAD, 1.5)
	for ring in [ROSE_RADII[0] - 9.0, outer - 6.0]:
		_canvas.draw_arc(centre, ring, 0.0, TAU, 48, Color(LEAD, 0.9), 1.0)
	for i in 24:  # the stone ring's cusps
		var at := centre + Vector2.from_angle(i * TAU / 24.0) * (outer + 1.2)
		_canvas.draw_circle(at, 1.2, PAPER_SHADE.darkened(0.45))
	# The links: lead between skills, gilt once the one leading there is learnt.
	for id: StringName in Skills.ALL:
		var needs: Array = Skills.ALL[id].needs
		var to := _skill_position(id)
		if needs.is_empty():
			var from := centre + (to - centre).normalized() * (ROSE_RADII[0] - 9.0)
			_canvas.draw_line(from, to, GOLD if arsenal.has_skill(id) else LEAD, 1.5)
		for need: StringName in needs:
			_canvas.draw_line(_skill_position(need), to, GOLD if arsenal.has_skill(need) else LEAD, 1.5)
	# The bell at the heart.
	_canvas.draw_circle(centre, ROSE_RADII[0] - 9.0, Color("#2a1a14"))
	_draw_bell(centre, 1.0, GOLD.darkened(0.1))
	for id: StringName in Skills.ALL:
		_draw_skill_node(id, _skill_position(id), ROSE_NODE, arsenal)
	var selected := _skill_position(_skill_at(cursor))
	_canvas.draw_arc(selected, ROSE_NODE + 3.5 + sin(_time * 6.0) * 0.8, 0.0, TAU, 20, LIGHT, 1.5)
	_canvas.draw_arc(selected, ROSE_NODE + 3.5 + sin(_time * 6.0) * 0.8, 0.0, TAU, 20, Color(GOLD, 0.6), 0.5)


## A small bell, about 10 px tall at `size` 1.
func _draw_bell(at: Vector2, size: float, color: Color) -> void:
	var bell := PackedVector2Array()
	for point in [Vector2(-1.5, -4.5), Vector2(1.5, -4.5), Vector2(2.5, -2), Vector2(3, 1.5), Vector2(4.5, 3), Vector2(-4.5, 3), Vector2(-3, 1.5), Vector2(-2.5, -2)]:
		bell.append(at + point * size)
	_canvas.draw_colored_polygon(bell, color)
	_canvas.draw_circle(at + Vector2(0, 4.2) * size, 1.1 * size, color)
	_canvas.draw_line(at + Vector2(0, -4.5) * size, at + Vector2(0, -6) * size, color, 1.0)


## A roundel of glass: lit in its branch's colour once learnt, clear and ringed in it while it can
## be learnt, dark otherwise; the skill's sign drawn on it.
func _draw_skill_node(id: StringName, at: Vector2, radius: float, arsenal: Arsenal) -> void:
	var glass: Color = Skills.BRANCHES[Skills.ALL[id].branch].color
	var learnt := arsenal.has_skill(id)
	var open := arsenal.can_learn(id)
	if learnt:  # a halo of light through the glass
		_canvas.draw_circle(at, radius + 2.5, Color(glass.lightened(0.4), 0.35))
	_canvas.draw_circle(at, radius + 1.5, LEAD)
	_canvas.draw_circle(at, radius + 0.5, GOLD.darkened(0.15) if learnt else Color("#6a5a48"))
	var fill := glass.lightened(0.15) if learnt else glass.darkened(0.35) if open else Color("#2a2228")
	_canvas.draw_circle(at, radius - 0.5, fill)
	_canvas.draw_arc(at, radius - 2.0, PI * 1.05, PI * 1.55, 8, Color(1, 1, 1, 0.45 if learnt else 0.18), 1.0)
	if open:
		_canvas.draw_arc(at, radius + 2.5 + sin(_time * 4.0) * 0.6, 0.0, TAU, 20, Color(glass.lightened(0.3), 0.8), 1.0)
	var sign_color := Color("#fff4d8") if learnt else glass.lightened(0.55) if open else Color("#6e6268")
	_draw_skill_sign(id, at, radius / 9.0, sign_color)


## Each skill's sign, drawn about 9 px wide at `size` 1.
func _draw_skill_sign(id: StringName, at: Vector2, size: float, color: Color) -> void:
	_canvas.draw_set_transform(at + Vector2(0, _lift()), 0.0, Vector2.ONE * size)
	var heart := func(offset: Vector2, scale: float) -> void:
		_canvas.draw_circle(offset + Vector2(-1.5, -1) * scale, 2.0 * scale, color)
		_canvas.draw_circle(offset + Vector2(1.5, -1) * scale, 2.0 * scale, color)
		_canvas.draw_colored_polygon(PackedVector2Array([offset + Vector2(-3.4, -0.5) * scale, offset + Vector2(3.4, -0.5) * scale, offset + Vector2(0, 3.5) * scale]), color)
	var shield := func() -> void:
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-3.5, -4), Vector2(3.5, -4), Vector2(3.5, 0), Vector2(0, 4.5), Vector2(-3.5, 0)]), color)
	var star := func(points: int, outer: float, inner: float) -> void:
		var polygon := PackedVector2Array()
		for i in points * 2:
			polygon.append(Vector2.from_angle(-PI / 2.0 + i * PI / points) * (outer if i % 2 == 0 else inner))
		_canvas.draw_colored_polygon(polygon, color)
	match id:
		&"vitalite":
			heart.call(Vector2.ZERO, 1.0)
		&"vitalite_2":
			heart.call(Vector2(-1.5, -1), 0.8)
			heart.call(Vector2(1.5, 1.2), 0.8)
		&"sursaut":
			heart.call(Vector2.ZERO, 1.0)
			_canvas.draw_line(Vector2(-1, -3), Vector2(1, 0), Color(0, 0, 0, 0.7), 1.0)
			_canvas.draw_line(Vector2(1, 0), Vector2(-0.5, 2), Color(0, 0, 0, 0.7), 1.0)
		&"gorgee", &"gourde_large":
			_canvas.draw_circle(Vector2(0, 1.5), 3.0, color)
			_canvas.draw_rect(Rect2(-1, -4, 2, 3), color)
			if id == &"gourde_large":
				_canvas.draw_line(Vector2(3, -4), Vector2(3, -1), color, 1.0)
				_canvas.draw_line(Vector2(1.5, -2.5), Vector2(4.5, -2.5), color, 1.0)
		&"tranchant":
			_canvas.draw_line(Vector2(-3, 3), Vector2(4, -4), color, 1.5)
			_canvas.draw_line(Vector2(-4, 1), Vector2(-1, 4), color, 1.5)
		&"enchainement":
			_canvas.draw_arc(Vector2(-1.8, 0), 2.2, 0.0, TAU, 10, color, 1.2)
			_canvas.draw_arc(Vector2(1.8, 0), 2.2, 0.0, TAU, 10, color, 1.2)
		&"pointe":
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -4.5), Vector2(2.5, 0), Vector2(0, 4.5), Vector2(-2.5, 0)]), color)
			_canvas.draw_line(Vector2(0, -4.5), Vector2(0, 4.5), Color(0, 0, 0, 0.35), 0.8)
		&"main_lourde":
			_canvas.draw_rect(Rect2(-3.5, -4, 7, 3.5), color)
			_canvas.draw_line(Vector2(0, -0.5), Vector2(0, 4.5), color, 1.5)
		&"bourreau":
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4, 3), Vector2(-4, -2), Vector2(-2, 0), Vector2(0, -4), Vector2(2, 0), Vector2(4, -2), Vector2(4, 3)]), color)
		&"ferveur":
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -5), Vector2(3, 0), Vector2(2, 3.5), Vector2(-2, 3.5), Vector2(-3, 0)]), color)
		&"recueillement":
			_canvas.draw_rect(Rect2(-1.5, -1, 3, 5), color)
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -5), Vector2(1.2, -2), Vector2(-1.2, -2)]), color)
		&"maitrise":
			star.call(5, 4.5, 2.0)
		&"souffle_court":
			_canvas.draw_arc(Vector2(-0.5, 0), 3.0, -PI * 0.9, PI * 0.6, 10, color, 1.2)
			_canvas.draw_line(Vector2(-4, 3), Vector2(2, 3), color, 1.2)
		&"extase":
			_canvas.draw_circle(Vector2.ZERO, 2.2, color)
			for i in 8:
				_canvas.draw_line(Vector2.from_angle(i * TAU / 8.0) * 3.2, Vector2.from_angle(i * TAU / 8.0) * 4.6, color, 1.0)
		&"garde":
			shield.call()
		&"peau_bronze":
			shield.call()
			_canvas.draw_circle(Vector2(0, -0.5), 1.4, Color(0, 0, 0, 0.5))
		&"parade_benie":
			shield.call()
			_canvas.draw_line(Vector2(0, -3), Vector2(0, 2.5), Color(0, 0, 0, 0.55), 1.0)
			_canvas.draw_line(Vector2(-2, -1.2), Vector2(2, -1.2), Color(0, 0, 0, 0.55), 1.0)
		&"esquive":
			_canvas.draw_line(Vector2(-3, 4), Vector2(3, -4), color, 1.0)
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-1, 2), Vector2(3, -4), Vector2(2, 1)]), color)
		&"riposte_vive":
			_canvas.draw_line(Vector2(-4, -4), Vector2(4, 4), color, 1.5)
			_canvas.draw_line(Vector2(4, -4), Vector2(-4, 4), color, 1.5)
		&"pas_leger", &"elan":
			for k in (2 if id == &"elan" else 1):
				var x := k * 3.0 - (1.5 if id == &"elan" else 0.0)
				_canvas.draw_polyline(PackedVector2Array([Vector2(x - 2, -3.5), Vector2(x + 1.5, 0), Vector2(x - 2, 3.5)]), color, 1.5)
		&"roulade_vive":
			_canvas.draw_arc(Vector2.ZERO, 3.2, -PI * 0.3, PI * 1.4, 12, color, 1.3)
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(2.6, -1.9), Vector2(4.6, -3.8), Vector2(4.4, 0.0)]), color)
		&"envol":
			for side in [-1.0, 1.0]:
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, 2), Vector2(side * 4.5, -3), Vector2(side * 3, 0), Vector2(side * 4, 0.5)]), color)
		&"danse", &"vepres":
			_draw_bell(Vector2.ZERO, 0.75, color)
			if id == &"vepres":
				for side in [-1.0, 1.0]:
					_canvas.draw_arc(Vector2.ZERO, 5.2, PI / 2.0 - side * PI / 2.0 - 0.6, PI / 2.0 - side * PI / 2.0 + 0.6, 6, color, 0.8)
		&"cantique":
			_canvas.draw_circle(Vector2(-1.5, 3), 1.6, color)
			_canvas.draw_line(Vector2(0, 3), Vector2(0, -4), color, 1.0)
			_canvas.draw_line(Vector2(0, -4), Vector2(3, -2.5), color, 1.2)
		&"main_tendue":
			_canvas.draw_rect(Rect2(-2.5, -0.5, 5, 4), color)
			for finger in 4:
				_canvas.draw_line(Vector2(-2 + finger * 1.35, -0.5), Vector2(-2 + finger * 1.35, -3.8 + absf(finger - 1.5) * 0.6), color, 1.0)
		&"offrande":
			_canvas.draw_colored_polygon(Hud.diamond(Vector2.ZERO, 4.0), color)
			_canvas.draw_colored_polygon(Hud.diamond(Vector2.ZERO, 1.6), Color(0, 0, 0, 0.4))
		&"absolution":
			_canvas.draw_circle(Vector2(0, 1.2), 2.6, color)
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -4.5), Vector2(2.3, 0), Vector2(-2.3, 0)]), color)
		&"coeur_cloche":
			heart.call(Vector2(0, 1), 0.85)
			_canvas.draw_arc(Vector2(0, 0.5), 5.0, PI * 1.15, PI * 1.85, 8, color, 1.0)
		&"source_vive":
			_canvas.draw_circle(Vector2(0, 1.5), 3.0, color)
			_canvas.draw_rect(Rect2(-1, -4, 2, 3), color)
			for side in [-1.0, 1.0]:
				_canvas.draw_circle(Vector2(side * 4.2, -2.5), 0.9, color)
		&"lame_sainte":
			_canvas.draw_line(Vector2(0, 4.5), Vector2(0, -4.5), color, 1.5)
			_canvas.draw_line(Vector2(-3, 1.5), Vector2(3, 1.5), color, 1.2)
			_canvas.draw_arc(Vector2(0, -3), 2.2, 0.0, TAU, 10, color, 0.7)
		&"coup_de_grace":
			_canvas.draw_line(Vector2(-4, -4), Vector2(4, 4), color, 1.5)
			_canvas.draw_line(Vector2(4, -4), Vector2(-4, 4), color, 1.5)
		&"ardeur":
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -5), Vector2(2.2, -1), Vector2(3.2, 2), Vector2(0, 4.5), Vector2(-3.2, 2), Vector2(-1.4, -0.5)]), color)
		&"illumination":
			star.call(8, 4.8, 1.8)
		&"rempart":
			shield.call()
			_canvas.draw_line(Vector2(-3.5, -1.5), Vector2(3.5, -1.5), Color(0, 0, 0, 0.6), 1.0)
		&"contre":
			for side in [-1.0, 1.0]:
				_canvas.draw_line(Vector2(side * 4.5, -3), Vector2(side * 0.8, 0), color, 1.3)
				_canvas.draw_line(Vector2(side * 0.8, 0), Vector2(side * 4.5, 3), color, 1.3)
		&"vent_arriere":
			for row in 3:
				_canvas.draw_line(Vector2(-4 + row, -3 + row * 3), Vector2(4 - row, -3 + row * 3), color, 1.1)
		&"pied_sur":
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -4.5), Vector2(1, -4.5), Vector2(1, 1), Vector2(4.5, 2), Vector2(4.5, 4), Vector2(-2.5, 4)]), color)
		&"grace":
			_canvas.draw_arc(Vector2(0, -3), 3.5, PI, TAU, 10, color, 1.0)
			_canvas.draw_circle(Vector2(0, 1.5), 2.6, color)
		&"litanie":
			for note in [Vector2(-2, 3), Vector2(2.5, 2)]:
				_canvas.draw_circle(note, 1.5, color)
				_canvas.draw_line(note + Vector2(1.3, 0), note + Vector2(1.3, -6), color, 1.0)
			_canvas.draw_line(Vector2(-0.7, -3), Vector2(3.8, -4), color, 1.2)
	_canvas.draw_set_transform(Vector2(0, _lift()))


## A drop of wax, the price of skills.
func _draw_wax(at: Vector2, size: float) -> void:
	_canvas.draw_circle(at + Vector2(0, 1) * size, 2.2 * size, Color("#b03a1a"))
	_canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-1.6, 0.5) * size, at + Vector2(0, -3) * size, at + Vector2(1.6, 0.5) * size]), Color("#b03a1a"))
	_canvas.draw_circle(at + Vector2(-0.7, 0.5) * size, 0.6 * size, Color(1, 0.8, 0.7, 0.7))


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
			_draw_row_highlight(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, ROW - 4))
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
	var first := LEFT.position.y + 56
	var row := minf(24.0, (LEFT.end.y - 4.0 - first) / ids.size())
	for i in ids.size():
		var id: StringName = ids[i]
		var top := first + i * row
		if i == cursor:
			_draw_row_highlight(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, row - 2))
		var seen := id in arsenal.seen
		_text(Vector2(LEFT.position.x + 14, top + row / 2.0 + 3), Bestiary.ALL[id].name if seen else "— ? —", INK if seen else FADED)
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


## Moves the cursor `step` medallions along the grid (a row is GIGAN_COLUMNS), staying inside it.
func _move_in_grid(step: int) -> void:
	if step != 0:
		_move_to(clampi(cursor + step, 0, Gigans.ALL.size() - 1))


## Left, the notches and every Gigan as a medallion in its slot — worn ones gilt, unfound ones a
## dotted ring; right, the chosen one.
func _draw_gigans(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Gigans")
	var used := arsenal.notches_used()
	_text(LEFT.position + Vector2(10, 46), "Crans", FADED)
	for notch in arsenal.notches:
		var at := LEFT.position + Vector2(44 + notch * 9, 42)
		_canvas.draw_colored_polygon(Hud.diamond(at, 3.6), INK)
		_canvas.draw_colored_polygon(Hud.diamond(at, 2.6), GIGAN_INK.lightened(0.3) if notch < used else PAPER)
	_text(LEFT.position + Vector2(10, 58), "%d / %d trouvés" % [arsenal.gigans_owned.size(), Gigans.ALL.size()], FADED, 9)
	var ids: Array = Gigans.ALL.keys()
	for i in ids.size():
		var id: StringName = ids[i]
		var at := LEFT.position + Vector2(25 + (i % GIGAN_COLUMNS) * GIGAN_GAP, 82 + (i / GIGAN_COLUMNS) * GIGAN_GAP)
		if i == cursor:
			_canvas.draw_circle(at, GIGAN_RADIUS + 3.5, Color(RED_INK, 0.25))
			_canvas.draw_arc(at, GIGAN_RADIUS + 3.5, 0.0, TAU, 24, RED_INK, 1.0)
		_draw_medallion(id, at, arsenal)
	var selected: StringName = ids[cursor]
	if selected not in arsenal.gigans_owned:
		_draw_title(RIGHT, "???")
		_paragraph(RIGHT.position + Vector2(12, 56), "Un Gigan qu'Ysolde n'a pas encore trouvé. Les autels en gardent, les champions et les boss en laissent, les habitants en donnent pour un service rendu.", FADED, RIGHT.size.x - 24)
		return
	var gigan: Dictionary = Gigans.ALL[selected]
	_draw_title(RIGHT, Gigans.short(selected))
	for k in gigan.cost:
		_canvas.draw_colored_polygon(Hud.diamond(RIGHT.position + Vector2(RIGHT.size.x / 2.0 + (k - (gigan.cost - 1) / 2.0) * 9.0, 48), 3.2), GIGAN_INK)
	_paragraph(RIGHT.position + Vector2(12, 66), gigan.text, INK, RIGHT.size.x - 24)
	var state := "Porté."
	if not arsenal.wears(selected):
		state = "Prêt à porter." if used + gigan.cost <= arsenal.notches else "Pas assez de crans libres."
	_text(RIGHT.position + Vector2(12, RIGHT.size.y - 24), state, RED_INK if arsenal.wears(selected) else FADED)


## A Gigan's bronze medallion with its initial; gilt and ringed in red when worn.
func _draw_medallion(id: StringName, at: Vector2, arsenal: Arsenal) -> void:
	if id not in arsenal.gigans_owned:
		for k in 12:
			_canvas.draw_arc(at, GIGAN_RADIUS - 2.0, k * TAU / 12.0, k * TAU / 12.0 + 0.25, 3, FADED, 1.0)
		return
	var worn := arsenal.wears(id)
	_canvas.draw_circle(at, GIGAN_RADIUS, INK)
	_canvas.draw_circle(at, GIGAN_RADIUS - 1.5, Color("#c98a3a") if worn else Color("#8a6a4a"))
	_canvas.draw_arc(at, GIGAN_RADIUS - 3.5, 0.0, TAU, 20, Color(INK, 0.5), 0.6)
	_canvas.draw_string(Fonts.TITLE, at + Vector2(-GIGAN_RADIUS, 4.5), Gigans.short(id).left(1), HORIZONTAL_ALIGNMENT_CENTER, GIGAN_RADIUS * 2.0, 13, INK)
	if worn:
		_canvas.draw_arc(at, GIGAN_RADIUS + 1.2, 0.0, TAU, 24, RED_INK, 1.2)


## The quests offered so far, in the order they were asked.
func _quests(arsenal: Arsenal) -> Array:
	return Quests.ALL.keys().filter(func(id: StringName) -> bool: return Quests.offered(id, arsenal))


## Left, the quests asked of Ysolde, a wax seal on those settled, and how much of the night she
## has seen (Completion); right, the chosen one: who asked, what, how far along, and where to look.
func _draw_quests(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Quêtes")
	var ids := _quests(arsenal)
	var settled := ids.filter(func(id: StringName) -> bool: return Quests.settled(id, arsenal)).size()
	_text(LEFT.position + Vector2(10, 46), "%d accomplies · %d en cours · nuit vue à %s" % [settled, ids.size() - settled, Completion.label(arsenal)], FADED)
	if ids.is_empty():
		_paragraph(LEFT.position + Vector2(12, 70), "Personne ne t'a encore rien demandé. Les habitants lucides ont peut-être quelque chose sur le cœur.", FADED, LEFT.size.x - 24)
		return
	var first := LEFT.position.y + 56
	var row := 18.0
	for i in ids.size():
		var id: StringName = ids[i]
		var top := first + i * row
		var done := Quests.settled(id, arsenal)
		if i == cursor:
			_draw_row_highlight(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, row - 2))
		if done:
			_draw_wax(Vector2(LEFT.position.x + 16, top + row / 2.0 - 1), 1.5)
		else:
			_canvas.draw_arc(Vector2(LEFT.position.x + 16, top + row / 2.0 - 1), 3.0, 0.0, TAU, 12, FADED, 0.8)
		_text(Vector2(LEFT.position.x + 26, top + row / 2.0 + 3), Quests.ALL[id].name, FADED if done else INK)
	var selected: StringName = ids[mini(cursor, ids.size() - 1)]
	var quest: Dictionary = Quests.ALL[selected]
	_draw_title(RIGHT, quest.name)
	_text(RIGHT.position + Vector2(0, 46), Townsfolk.PEOPLE[quest.giver].name, RED_INK, 10, HORIZONTAL_ALIGNMENT_CENTER, RIGHT.size.x)
	_paragraph(RIGHT.position + Vector2(12, 62), "« %s »" % quest.ask, INK, RIGHT.size.x - 24)
	var progress: Array = Quests.progress(selected, arsenal)
	var state := "Accomplie." if Quests.settled(selected, arsenal) else ("Prête : retourne voir %s." % Townsfolk.PEOPLE[quest.giver].name.get_slice(",", 0) if Quests.met(selected, arsenal) else "%d / %d" % progress)
	_text(RIGHT.position + Vector2(12, RIGHT.size.y - 34), state, RED_INK if Quests.met(selected, arsenal) else INK)
	_paragraph(RIGHT.position + Vector2(12, RIGHT.size.y - 22), quest.hint, FADED, RIGHT.size.x - 24)


## The Souvenirs she has, in the order of that night.
func _memories(arsenal: Arsenal) -> Array:
	return Souvenir.TITLES.keys().filter(func(room: StringName) -> bool: return "souvenir:%s" % room in arsenal.found)


## What she believes she must do, then the next thing standing in her way.
static func objective(arsenal: Arsenal) -> String:
	if arsenal.found.any(func(id: String) -> bool: return id.begins_with("ending:")):
		return "La nuit d'Aubin est finie. Au débarcadère, une barque attend : l'Autre Rive, où l'on joue cette nuit-là tous les soirs."
	var goal := "Monter au Beffroi avant le douzième coup, et briser la Veuve."
	for id: StringName in BossRemains.PARTS:
		var part: Dictionary = BossRemains.PARTS[id]
		if part.ability not in arsenal.found:
			return "%s\nProchaine étape : %s, %s." % [goal, part.boss, part.where]
	return "%s\nLes gardiens sont tombés. Derrière la rosace de la Nef, l'escalier du Beffroi est ouvert." % goal


func _draw_memory(arsenal: Arsenal) -> void:
	_draw_title(LEFT, "Mémoire")
	var goal := objective(arsenal)
	_paragraph(LEFT.position + Vector2(12, 56), goal, INK, LEFT.size.x - 24)
	var rooms := _memories(arsenal)
	var first := LEFT.position.y + 66 + _font().get_multiline_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, LEFT.size.x - 24, 11).y
	_text(Vector2(LEFT.position.x + 12, first - 2), "Souvenirs : %d / %d" % [rooms.size(), Souvenir.TITLES.size()], RED_INK, 10)
	var row := 11.0
	var shown := int((LEFT.end.y - 18 - first) / row)  # the list scrolls with the cursor
	var start := clampi(cursor - shown / 2, 0, maxi(0, rooms.size() - shown))
	for i in range(start, mini(rooms.size(), start + shown)):
		var top := first + (i - start) * row
		if i == cursor:
			_draw_row_highlight(Rect2(LEFT.position.x + 4, top, LEFT.size.x - 8, row))
		_text(Vector2(LEFT.position.x + 16, top + row - 2), Souvenir.TITLES[rooms[i]], INK, 10)
	if rooms.is_empty():
		_draw_title(RIGHT, "Rien encore")
		_paragraph(RIGHT.position + Vector2(12, 56), "Là où quelque chose s'est passé cette nuit-là, une lueur pâle attend. Haut, devant elle, pour se souvenir.", FADED, RIGHT.size.x - 24)
		return
	var room: StringName = rooms[mini(cursor, rooms.size() - 1)]
	_draw_title(RIGHT, Souvenir.TITLES[room])
	_paragraph(RIGHT.position + Vector2(12, 56), Souvenir.TEXTS[room], INK, RIGHT.size.x - 24)


## The Carte's frame, title cartouche, compass rose and legend; the rooms themselves are drawn by
## _draw_map in a clipped view.
func _draw_map_page() -> void:
	var spread := Rect2(LEFT.position, RIGHT.end - LEFT.position)
	_canvas.draw_rect(spread, PAPER)
	for i in 6:  # the paper browns towards the edges
		_canvas.draw_rect(spread.grow(-i * 2.0), Color(PAPER_SHADE, 0.12), false, 2.0)
	_canvas.draw_line(Vector2(SPINE, spread.position.y), Vector2(SPINE, spread.end.y), Color(PAPER_SHADE.darkened(0.2), 0.5), 2.0)
	# The cartouche: a scroll band across the top.
	var band := Rect2(Vector2(SPINE - 90, spread.position.y + 4), Vector2(180, 15))
	_canvas.draw_rect(band, PAPER_SHADE.lightened(0.1))
	_canvas.draw_rect(band, Color(INK, 0.6), false, 1.0)
	for side in [-1.0, 1.0]:
		var end := Vector2(SPINE + side * 90, band.get_center().y)
		_canvas.draw_colored_polygon(PackedVector2Array([end, end + Vector2(side * 8, -7.5), end + Vector2(side * 5, 0), end + Vector2(side * 8, 7.5)]), PAPER_SHADE.darkened(0.1))
	_canvas.draw_string(Fonts.TITLE, Vector2(band.position.x, band.end.y - 3), "Carte de Sainte-Vesprée", HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 14, RED_INK)
	# The frame round the map: a double rule with gilt corners.
	_canvas.draw_rect(MAP_RECT.grow(3.0), Color(INK, 0.75), false, 1.0)
	_canvas.draw_rect(MAP_RECT.grow(1.0), Color(INK, 0.4), false, 0.5)
	for corner in [MAP_RECT.position, Vector2(MAP_RECT.end.x, MAP_RECT.position.y), MAP_RECT.end, Vector2(MAP_RECT.position.x, MAP_RECT.end.y)]:
		_canvas.draw_colored_polygon(Hud.diamond(corner, 4.0), INK)
		_canvas.draw_colored_polygon(Hud.diamond(corner, 2.5), GOLD.darkened(0.1))
	_draw_compass(Vector2(LEFT.position.x + 18, LEFT.position.y + 14))
	# The legend along the foot.
	var y := spread.end.y - 7
	var x := spread.position.x + 10
	for entry in [[&"shrine", "Cierge"], [&"boss", "Boss"], [&"forge", "Forge"], [&"folk", "Habitant"], [&"souvenir", "Souvenir"], [&"treasure", "Trésor"]]:
		_draw_mark(_canvas, entry[0], Vector2(x + 3, y - 3), false)
		_text(Vector2(x + 9, y), entry[1], INK, 9)
		x += 50
	_draw_pin(Vector2(x + 6, y - 3), _pin_kind)
	_text(Vector2(x + 13, y), PINS[_pin_kind].name, INK, 9)


## A compass rose in the corner of the map: north points to the belfry.
func _draw_compass(at: Vector2) -> void:
	_canvas.draw_arc(at, 8.0, 0.0, TAU, 24, Color(INK, 0.5), 0.8)
	_canvas.draw_arc(at, 5.5, 0.0, TAU, 24, Color(INK, 0.3), 0.5)
	for i in 8:
		var long := i % 2 == 0
		var tip := at + Vector2.from_angle(-PI / 2.0 + i * PI / 4.0) * (10.0 if long else 5.5)
		var side := Vector2.from_angle(i * PI / 4.0) * (1.8 if long else 1.1)
		_canvas.draw_colored_polygon(PackedVector2Array([tip, at + side, at, ]), RED_INK if i == 0 else INK)
		_canvas.draw_colored_polygon(PackedVector2Array([tip, at - side, at]), PAPER_SHADE.darkened(0.2) if i != 0 else RED_INK.lightened(0.2))
	_text(at + Vector2(13, 4), "N", RED_INK, 9)


## The rooms Ysolde has walked, tinted by zone; the rooms their doors lead to, guessed in dots;
## the zones' names; markers; her place (blinking) and the pins.
func _draw_map() -> void:
	var player := _player()
	if player == null:
		return
	var offset := (_map_view.size / 2.0 - _map_cursor * _map_zoom).round()
	var rooms := WorldMap.rooms()
	var seen: Array = player.arsenal.rooms_seen.filter(func(path: String) -> bool: return rooms.has(path))
	var guessed := {}
	for path: String in seen:
		for link: String in rooms[path].links:
			if rooms.has(link) and link not in seen:
				guessed[link] = true
	for path: String in guessed:
		var area: Rect2 = _map_area(rooms[path], offset)
		var ink: Color = WorldMap.ZONES[rooms[path].zone].ink
		_dotted_rect(area, Color(ink, 0.6))
		_map_view.draw_string(_font(), area.get_center() + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ink, 0.7))
	var zones := {}
	for path: String in seen:
		var room: Dictionary = rooms[path]
		var area := _map_area(room, offset)
		var ink: Color = WorldMap.ZONES[room.zone].ink
		_map_view.draw_texture_rect(room.picture, area, false, ink.lightened(0.15))
		_map_view.draw_rect(area, Color(ink.darkened(0.3), 0.9), false, 1.0)
		var name: String = WorldMap.ZONES[room.zone].name
		zones[name] = (zones[name] as Rect2).merge(area) if zones.has(name) else area
		for mark: Dictionary in room.marks:
			var at := offset + (Vector2(room.origin + mark.cell) + Vector2(0.5, 0.5)) * _map_zoom
			var done: bool = mark.id != "" and mark.id in player.arsenal.found
			if mark.kind == &"boss":
				done = path in _bosses_down()
			_draw_mark(_map_view, mark.kind, at, done)
	for name: String in zones:
		var area: Rect2 = zones[name]
		var at := Vector2(area.get_center().x, area.position.y - 3 if area.position.y > 14.0 else area.position.y + 13)
		_map_view.draw_string_outline(Fonts.TITLE, at - Vector2(100, 0), name, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, 3, Color(PAPER, 0.9))
		_map_view.draw_string(Fonts.TITLE, at - Vector2(100, 0), name, HORIZONTAL_ALIGNMENT_CENTER, 200, 12, INK)
	for pin in player.arsenal.pins:
		_draw_pin(offset + Vector2(pin.x, pin.y) * _map_zoom, pin.kind, _map_view)
	if player.room != null:
		var here := offset + WorldMap.to_world(player.room.scene_file_path, player.position) * _map_zoom
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		_map_view.draw_arc(here, 4.0 + pulse * 2.0, 0.0, TAU, 16, Color(RED_INK, 0.6 - pulse * 0.4), 1.0)
		_map_view.draw_circle(here, 3.0, Color.BLACK)
		_map_view.draw_circle(here, 2.0, Color("#e0402a"))
	var cross := _map_view.size / 2.0
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_map_view.draw_line(cross + side * 3.0, cross + side * 7.0, INK, 1.0)


func _map_area(room: Dictionary, offset: Vector2) -> Rect2:
	return Rect2(offset + Vector2(room.origin) * _map_zoom, Vector2(room.size) * _map_zoom)


func _dotted_rect(area: Rect2, color: Color) -> void:
	var corners := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for i in 4:
		_map_view.draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 1.0, 3.0)


func _bosses_down() -> Array:
	var game := get_tree().get_first_node_in_group(&"game")
	return game.bosses_down if game != null else []


## A small sign for a marker on the map: a candle for a Cierge, a skull for a boss (struck through
## once down), an anvil, a speech mark, a pale glow, a star for treasure (gone once taken).
func _draw_mark(canvas: CanvasItem, kind: StringName, at: Vector2, done: bool) -> void:
	var ink := Color(INK, 0.35) if done else INK
	match kind:
		&"shrine":
			canvas.draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 4)), GOLD.darkened(0.3))
			canvas.draw_circle(at + Vector2(0, -2.5), 1.2, Color("#e07a20"))
		&"boss":
			canvas.draw_circle(at + Vector2(0, -0.5), 3.0, RED_INK if not done else Color(INK, 0.4))
			canvas.draw_rect(Rect2(at + Vector2(-1.8, 1.5), Vector2(3.6, 2)), RED_INK if not done else Color(INK, 0.4))
			canvas.draw_circle(at + Vector2(-1.1, -0.7), 0.8, PAPER)
			canvas.draw_circle(at + Vector2(1.1, -0.7), 0.8, PAPER)
			if done:
				canvas.draw_line(at + Vector2(-4, -4), at + Vector2(4, 4), INK, 1.0)
		&"forge":
			canvas.draw_rect(Rect2(at + Vector2(-3, -1.5), Vector2(6, 2)), ink)
			canvas.draw_rect(Rect2(at + Vector2(-1, 0.5), Vector2(2, 2.5)), ink)
		&"folk":
			canvas.draw_circle(at + Vector2(0, -0.5), 2.6, Color("#3a5a8a"))
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-1, 1.5), at + Vector2(-2.5, 3.5), at + Vector2(1, 2)]), Color("#3a5a8a"))
		&"souvenir":
			canvas.draw_circle(at, 2.6, Color(0.5, 0.6, 0.9, 0.25 if done else 0.5))
			canvas.draw_circle(at, 1.2, Color(0.75, 0.85, 1.0) if not done else Color(INK, 0.35))
		&"treasure":
			if done:
				return
			for i in 4:
				canvas.draw_line(at, at + Vector2.from_angle(i * PI / 2.0) * 2.8, Color("#b07a10"), 1.0)
			canvas.draw_circle(at, 0.9, Color("#e0b060"))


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
		hint = "%s / %s : chapitre   ·   Saut / Attaque : repères   ·   %s : zoom" % [ControllerGlyphs.label(&"page_prev", family), ControllerGlyphs.label(&"page_next", family), ControllerGlyphs.label(&"dash", family)]
	if chapter == GIGANS:
		hint = "%s / %s : chapitre   ·   Saut : porter / ôter" % [ControllerGlyphs.label(&"page_prev", family), ControllerGlyphs.label(&"page_next", family)]
	if chapter == ARSENAL:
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


func _paragraph(at: Vector2, text: String, color: Color, width: float, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_multiline_string(_font(), at, text, align, width, 11, -1, color)
