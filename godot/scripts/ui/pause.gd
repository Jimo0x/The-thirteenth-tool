extends CanvasLayer
## Pause toggles the whole tree; this layer keeps listening while everything else is frozen.
## Paused, it is the Arsenal: the two weapons in hand (left/right changes one), and the owned
## Gigans (jump wears or takes one off, within the notches).

const PANEL := Rect2(64, 46, 352, 186)
const ROW_HEIGHT := 13.0
const FONT_SIZE := 10
const INK := Color("#e9d9b8")
const DIM := Color("#8a7d68")
const BRONZE := Color("#c9934a")
const GOLD := Color("#f0c987")
const GLASS := Color(0.05, 0.03, 0.05, 0.92)
const TITLE := "res://scenes/title.tscn"
const GIGAN_COLOR := Color("#b48ce0")
const FELURE_COLOR := Color("#d08a3a")
## The right-hand column: where she is and what the night has made of her.
const RIGHT_X := 252.0

var _cursor := 0
## The first press on "Retour au titre" only asks; the second leaves.
var _quit_asked := false

@onready var _label: Label = $Label
@onready var _menu: Control = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.visible = false
	_label.add_theme_font_override(&"font", Fonts.TITLE)
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_color", GOLD)
	_label.add_theme_color_override(&"font_outline_color", Color(0.03, 0.02, 0.03))
	_label.add_theme_constant_override(&"outline_size", 5)
	_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_label.position = Vector2(PANEL.position.x, PANEL.position.y - 14)
	_label.size = Vector2(PANEL.size.x, 28)
	_menu.visible = false
	_menu.draw.connect(_draw_menu)


func _process(_delta: float) -> void:
	# The Livre pauses the game too, and its Escape must not open this menu as it closes.
	var book_has_it := (get_tree().paused and not _menu.visible) or Book.last_closed_frame == Engine.get_process_frames()
	if Input.is_action_just_pressed(&"pause") and not book_has_it:
		get_tree().paused = not get_tree().paused
		_label.visible = get_tree().paused
		_menu.visible = get_tree().paused
		_cursor = 0
		_quit_asked = false
	# Paused by the Livre, this menu is hidden and must not read the Livre's keys.
	if not _menu.visible:
		return
	var arsenal := _arsenal()
	if arsenal == null:
		return
	# Weapon slots, then the owned Gigans, then "back to the title".
	var quit_row := Arsenal.SLOTS + arsenal.gigans_owned.size()
	var rows := quit_row + 1
	if MenuInput.down() or MenuInput.up():
		_quit_asked = false
	if MenuInput.down():
		_cursor = (_cursor + 1) % rows
		Sound.play(&"menu_move", 0.05, -6.0)
	elif MenuInput.up():
		_cursor = (_cursor + rows - 1) % rows
		Sound.play(&"menu_move", 0.05, -6.0)
	elif _cursor < Arsenal.SLOTS and MenuInput.sideways() != 0:
		_cycle_weapon(arsenal, _cursor, MenuInput.sideways())
		Sound.play(&"menu_move", 0.0, -4.0)
	elif _cursor == quit_row and Input.is_action_just_pressed(&"jump") and not _quit_asked:
		_quit_asked = true
		Sound.play(&"menu_move", 0.0, -2.0)
	elif _cursor == quit_row and Input.is_action_just_pressed(&"jump"):
		get_tree().paused = false
		get_tree().change_scene_to_file(TITLE)
		return
	elif _cursor >= Arsenal.SLOTS and Input.is_action_just_pressed(&"jump"):
		if arsenal.toggle_gigan(arsenal.gigans_owned[_cursor - Arsenal.SLOTS]):
			Sound.play(&"gigan", 0.0, -6.0)
	_menu.queue_redraw()


func _arsenal() -> Arsenal:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player.arsenal if player != null else null


func _cycle_weapon(arsenal: Arsenal, slot: int, step: int) -> void:
	var owned: Array = Weapons.ALL.keys().filter(func(id: StringName) -> bool: return arsenal.levels.has(id))
	var next: int = (owned.find(arsenal.slots[slot]) + step + owned.size()) % owned.size()
	arsenal.equip(owned[next], slot)


func _draw_menu() -> void:
	var arsenal := _arsenal()
	if arsenal == null:
		return
	var font := _menu.get_theme_default_font()
	_menu.draw_rect(Rect2(Vector2.ZERO, _menu.size), Color(0, 0, 0, 0.45))
	_draw_panel()
	var at := PANEL.position + Vector2(16, 30)
	_heading(font, at, "Mains")
	at.y += ROW_HEIGHT + 2
	for slot in Arsenal.SLOTS:
		var weapon := arsenal.slots[slot]
		var selected := _cursor == slot
		if selected:
			_highlight(Rect2(at + Vector2(-6, -10), Vector2(RIGHT_X - at.x - 6, ROW_HEIGHT)))
		_menu.draw_circle(at + Vector2(6, -3.5), 5.5, Color(0.02, 0.01, 0.02))
		_menu.draw_arc(at + Vector2(6, -3.5), 5.5, 0.0, TAU, 16, BRONZE, 0.7)
		var hand := "AB"[slot]
		if weapon == Arsenal.NONE:
			_text(font, at + Vector2(16, 0), "%s · main vide" % hand, INK if selected else DIM)
		else:
			var level := arsenal.level(weapon)
			var data := Weapons.level_data(weapon, level)
			_menu.draw_set_transform(at + Vector2(6, -3.5), 0.0, Vector2.ONE * 0.7)
			Hud.draw_weapon(_menu, weapon, Vector2.ZERO, data.color)
			_menu.draw_set_transform(Vector2.ZERO)
			_text(font, at + Vector2(16, 0), "%s · %s" % [hand, data.title], INK if selected else DIM)
			_text(font, Vector2(RIGHT_X - 44, at.y), "niv. %d" % level, BRONZE if selected else Color(BRONZE, 0.6))
		if selected:
			_text(font, Vector2(RIGHT_X - 16, at.y), "‹ ›", GOLD)
		at.y += ROW_HEIGHT
	at.y += 7
	_heading(font, at, "Gigans")
	for notch in arsenal.notches:  # one gem per notch, lit when used
		var gem := Vector2(at.x + 52 + notch * 7, at.y - 3.5)
		_menu.draw_colored_polygon(Hud.diamond(gem, 2.6), Color(0.02, 0.01, 0.02))
		_menu.draw_colored_polygon(Hud.diamond(gem, 1.8), GIGAN_COLOR if notch < arsenal.notches_used() else Color(GIGAN_COLOR, 0.2))
	at.y += ROW_HEIGHT + 2
	if arsenal.gigans_owned.is_empty():
		_text(font, at, "Aucun pour l'instant : cherche les autels.", DIM)
	for i in arsenal.gigans_owned.size():
		var id := arsenal.gigans_owned[i]
		var gigan: Dictionary = Gigans.ALL[id]
		var selected := _cursor == Arsenal.SLOTS + i
		var worn := arsenal.wears(id)
		if selected:
			_highlight(Rect2(at + Vector2(-6, -10), Vector2(RIGHT_X - at.x - 6, ROW_HEIGHT)))
		_menu.draw_circle(at + Vector2(6, -3.5), 3.2, Color(0.02, 0.01, 0.02))
		_menu.draw_circle(at + Vector2(6, -3.5), 2.4, GIGAN_COLOR if worn else Color(GIGAN_COLOR, 0.2))
		_text(font, at + Vector2(16, 0), gigan.name, INK if selected else DIM)
		for notch in gigan.cost:
			_menu.draw_colored_polygon(Hud.diamond(Vector2(RIGHT_X - 14 - notch * 5, at.y - 3.5), 1.5), Color(GIGAN_COLOR, 0.8 if worn else 0.35))
		at.y += ROW_HEIGHT
	_draw_night(font, arsenal)
	var quit_selected := _cursor == Arsenal.SLOTS + arsenal.gigans_owned.size()
	var quit_at := Vector2(RIGHT_X + 8, PANEL.end.y - 40)
	if quit_selected:
		_highlight(Rect2(quit_at + Vector2(-6, -10), Vector2(PANEL.end.x - quit_at.x - 8, ROW_HEIGHT)))
	_text(font, quit_at, "Vraiment ?" if _quit_asked else "Retour au titre", GOLD if quit_selected else DIM)
	var rule_y := PANEL.end.y - 24
	_menu.draw_line(Vector2(PANEL.position.x + 30, rule_y), Vector2(PANEL.end.x - 30, rule_y), Color(BRONZE, 0.4), 0.5)
	_menu.draw_colored_polygon(Hud.diamond(Vector2(PANEL.get_center().x, rule_y), 1.8), BRONZE)
	_menu.draw_string(font, Vector2(PANEL.position.x + 10, PANEL.end.y - 10), _description(arsenal), HORIZONTAL_ALIGNMENT_CENTER, PANEL.size.x - 20, FONT_SIZE, INK)


## Where Ysolde is, and what the night has made of her: her level, the Fêlure, the Délivrés,
## the Cire and Bronze, the skills learnt.
func _draw_night(font: Font, arsenal: Arsenal) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var at := Vector2(RIGHT_X + 8, PANEL.position.y + 30)
	var zone := "Sainte-Vesprée"
	if player != null and player.room != null:
		zone = WorldMap.ZONES[WorldMap.zone_of(player.room.scene_file_path)].name
	_heading(font, at, zone)
	at.y += ROW_HEIGHT + 3
	for line in [["Niveau", str(arsenal.rank)], ["Délivrés", str(arsenal.delivered)], ["Cire", str(arsenal.cire)], ["Bronze", str(arsenal.bronze)], ["Compétences", "%d / %d" % [arsenal.skills.size(), Skills.ALL.size()]]]:
		_text(font, at, line[0], DIM)
		_menu.draw_string(font, Vector2(at.x, at.y), line[1], HORIZONTAL_ALIGNMENT_RIGHT, PANEL.end.x - at.x - 14, FONT_SIZE, INK)
		at.y += ROW_HEIGHT - 1
	at.y += 3
	_text(font, at, "Fêlure", DIM)
	var bar := Rect2(at + Vector2(40, -5), Vector2(PANEL.end.x - at.x - 54, 3))
	_menu.draw_rect(bar.grow(0.8), Color(0.02, 0.01, 0.02))
	_menu.draw_rect(Rect2(bar.position, Vector2(bar.size.x * arsenal.felure_ratio(), bar.size.y)), FELURE_COLOR)
	_menu.draw_rect(bar.grow(0.8), Color(BRONZE, 0.6), false, 0.5)


## A dark glass panel in a double bronze frame, gems at the corners, a bell hung from the top.
func _draw_panel() -> void:
	_menu.draw_rect(PANEL, GLASS)
	_menu.draw_rect(PANEL, Color(BRONZE, 0.75), false, 1.0)
	_menu.draw_rect(PANEL.grow(-3.0), Color(BRONZE, 0.3), false, 0.5)
	_menu.draw_line(Vector2(RIGHT_X - 2, PANEL.position.y + 22), Vector2(RIGHT_X - 2, PANEL.end.y - 30), Color(BRONZE, 0.25), 0.5)
	for corner in [PANEL.position, Vector2(PANEL.end.x, PANEL.position.y), PANEL.end, Vector2(PANEL.position.x, PANEL.end.y)]:
		_menu.draw_colored_polygon(Hud.diamond(corner, 3.5), Color(0.03, 0.02, 0.03))
		_menu.draw_colored_polygon(Hud.diamond(corner, 2.4), BRONZE)
	for side in [-1.0, 1.0]:  # rules either side of the title
		var from := Vector2(PANEL.get_center().x + side * 34.0, PANEL.position.y)
		_menu.draw_line(from, from + Vector2(side * 60.0, 0), Color(GOLD, 0.6), 1.0)


## A section's name in small bronze letters over a fine rule.
func _heading(font: Font, at: Vector2, text: String) -> void:
	_menu.draw_string(font, at, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, BRONZE)
	var width := font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_menu.draw_line(at + Vector2(0, 2.5), at + Vector2(width, 2.5), Color(BRONZE, 0.5), 0.5)


## Warm light behind the chosen row, fading to the right, a bronze tick in the margin.
func _highlight(rect: Rect2) -> void:
	for k in 10:
		var strip := Rect2(rect.position.x + rect.size.x * k / 10.0, rect.position.y, rect.size.x / 10.0 + 0.5, rect.size.y)
		_menu.draw_rect(strip, Color(0.6, 0.28, 0.08, 0.35 * (1.0 - k / 10.0)))
	_menu.draw_line(rect.position, Vector2(rect.position.x, rect.end.y), GOLD, 1.0)


func _description(arsenal: Arsenal) -> String:
	if _cursor == Arsenal.SLOTS + arsenal.gigans_owned.size():
		return "Appuie encore pour quitter : tu reprendras au dernier Cierge." if _quit_asked else "Retour à l'écran titre."
	if _cursor < Arsenal.SLOTS:
		var weapon := arsenal.slots[_cursor]
		return "D'autres armes attendent sur leurs présentoirs." if weapon == Arsenal.NONE else Weapons.ALL[weapon].blurb
	return Gigans.ALL[arsenal.gigans_owned[_cursor - Arsenal.SLOTS]].text


func _text(font: Font, at: Vector2, text: String, color: Color) -> void:
	_menu.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color.BLACK)
	_menu.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
