extends CanvasLayer
## Pause toggles the whole tree; this layer keeps listening while everything else is frozen.
## Paused, it is the Arsenal: the two weapons in hand (left/right changes one), and the owned
## Gigans (jump wears or takes one off, within the notches).

const PANEL := Rect2(60, 40, 360, 190)
const ROW_HEIGHT := 12.0
const FONT_SIZE := 10
const INK := Color("#e9d9b8")
const DIM := Color("#8a7d68")
const BACK := Color(0.06, 0.03, 0.05, 0.88)
const ACCENT := Color("#d4a24a")
const GIGAN_COLOR := Color("#b48ce0")

var _cursor := 0

@onready var _label: Label = $Label
@onready var _menu: Control = $Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.visible = false
	_menu.visible = false
	_menu.draw.connect(_draw_menu)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"pause"):
		get_tree().paused = not get_tree().paused
		_label.visible = get_tree().paused
		_menu.visible = get_tree().paused
		_cursor = 0
	if not get_tree().paused:
		return
	var arsenal := _arsenal()
	if arsenal == null:
		return
	var rows := Arsenal.SLOTS + arsenal.gigans_owned.size()
	if Input.is_action_just_pressed(&"move_down"):
		_cursor = (_cursor + 1) % rows
	elif Input.is_action_just_pressed(&"move_up"):
		_cursor = (_cursor + rows - 1) % rows
	elif _cursor < Arsenal.SLOTS and (Input.is_action_just_pressed(&"move_right") or Input.is_action_just_pressed(&"move_left")):
		_cycle_weapon(arsenal, _cursor, 1 if Input.is_action_just_pressed(&"move_right") else -1)
	elif _cursor >= Arsenal.SLOTS and Input.is_action_just_pressed(&"jump"):
		arsenal.toggle_gigan(arsenal.gigans_owned[_cursor - Arsenal.SLOTS])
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
	_text(font, at, "Arsenal", ACCENT)
	at.y += ROW_HEIGHT + 2
	for slot in Arsenal.SLOTS:
		var weapon := arsenal.slots[slot]
		var level := arsenal.level(weapon)
		var data := Weapons.level_data(weapon, level)
		var selected := _cursor == slot
		Hud.draw_weapon(_menu, weapon, at + Vector2(6, -3), data.color)
		_text(font, at + Vector2(18, 0), "%s  %s  · niv. %d" % ["< " + "AB"[slot] + " >" if selected else "  " + "AB"[slot] + "  ", data.title, level], INK if selected else DIM)
		at.y += ROW_HEIGHT
	at.y += 6
	_text(font, at, "Gigans  %d / %d crans" % [arsenal.notches_used(), arsenal.notches], ACCENT)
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
	_text(font, Vector2(PANEL.position.x + 12, PANEL.end.y - 8), _description(arsenal), INK)


func _description(arsenal: Arsenal) -> String:
	if _cursor < Arsenal.SLOTS:
		return Weapons.ALL[arsenal.slots[_cursor]].blurb
	return Gigans.ALL[arsenal.gigans_owned[_cursor - Arsenal.SLOTS]].text


func _text(font: Font, at: Vector2, text: String, color: Color) -> void:
	_menu.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color.BLACK)
	_menu.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
