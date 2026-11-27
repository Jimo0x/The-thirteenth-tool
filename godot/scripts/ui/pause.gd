extends CanvasLayer
## Pause toggles the whole tree; this layer keeps listening while everything else is frozen.
## Paused, it is the Arsenal: the two weapons in hand (left/right changes one), and the owned
## Gigans (jump wears or takes one off, within the notches).

const PANEL := Rect2(60, 40, 360, 190)
const ROW_HEIGHT := 12.0
const FONT_SIZE := 11
const INK := Color("#e9d9b8")
const DIM := Color("#8a7d68")
const BACK := Color(0.06, 0.03, 0.05, 0.88)
const TITLE := "res://scenes/title.tscn"
const GIGAN_COLOR := Color("#b48ce0")

var _cursor := 0
## The first press on "Retour au titre" only asks; the second leaves.
var _quit_asked := false

@onready var _label: Label = $Label
@onready var _menu: Control = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.visible = false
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
	_menu.draw_rect(PANEL, BACK)
	_menu.draw_rect(PANEL, Color(INK, 0.4), false, 1.0)
	var at := PANEL.position + Vector2(12, 30)
	_text(font, at, "Arsenal", Settings.accent_color())
	at.y += ROW_HEIGHT + 2
	for slot in Arsenal.SLOTS:
		var weapon := arsenal.slots[slot]
		var selected := _cursor == slot
		var hand: String = "< " + "AB"[slot] + " >" if selected else "  " + "AB"[slot] + "  "
		if weapon == Arsenal.NONE:
			_text(font, at + Vector2(18, 0), "%s  main vide" % hand, INK if selected else DIM)
		else:
			var level := arsenal.level(weapon)
			var data := Weapons.level_data(weapon, level)
			Hud.draw_weapon(_menu, weapon, at + Vector2(6, -3), data.color)
			_text(font, at + Vector2(18, 0), "%s  %s  · niv. %d" % [hand, data.title, level], INK if selected else DIM)
		at.y += ROW_HEIGHT
	at.y += 6
	_text(font, at, "Gigans  %d / %d crans" % [arsenal.notches_used(), arsenal.notches], Settings.accent_color())
	at.y += ROW_HEIGHT + 2
	if arsenal.gigans_owned.is_empty():
		_text(font, at, "Aucun pour l'instant : cherche les autels.", DIM)
	for i in arsenal.gigans_owned.size():
		var id := arsenal.gigans_owned[i]
		var gigan: Dictionary = Gigans.ALL[id]
		var selected := _cursor == Arsenal.SLOTS + i
		var worn := arsenal.wears(id)
		_menu.draw_circle(at + Vector2(6, -3), 3.0, GIGAN_COLOR if worn else Color(GIGAN_COLOR, 0.25))
		_text(font, at + Vector2(18, 0), "%s%s  (%d)" % ["> " if selected else "", gigan.name, gigan.cost], INK if selected else DIM)
		at.y += ROW_HEIGHT
	var quit_selected := _cursor == Arsenal.SLOTS + arsenal.gigans_owned.size()
	var quit_label := "Vraiment ?" if _quit_asked else "Retour au titre"
	_text(font, Vector2(PANEL.end.x - 110, PANEL.position.y + 30), ("> " if quit_selected else "  ") + quit_label, Settings.accent_color() if quit_selected else DIM)
	_text(font, Vector2(PANEL.position.x + 12, PANEL.end.y - 8), _description(arsenal), INK)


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
