class_name Ending
extends CanvasLayer
## The end of the night, at the Veuve. First the choice — what Ysolde does with the bell — then
## that ending told line by line over black, then back to the title. Which endings she may choose
## follows what she has become (spec §8.9): breaking the bell is always there; the thirteenth
## stroke wants a low Fêlure and twelve Redites delivered; staying shows only once the Fêlure is
## full.

const ALL := {
	&"briser": {
		name = "Briser la Veuve",
		lines = [
			"Ysolde lève l'épée contre le bronze que son père a fondu.",
			"La Veuve se fend d'un bout à l'autre. Le treizième coup ne sonnera jamais.",
			"Au matin, la ville se réveille. Trois cents ans lui tombent dessus d'un coup : les poutres, les visages, les noms.",
			"Aubin reste au marais. Il y restera.",
			"La nuit a cessé. Le deuil, non.",
		],
	},
	&"treizieme": {
		name = "Le treizième coup",
		lines = [
			"Ysolde prend la corde. Elle compte, cette fois : un, deux… douze.",
			"Il n'y a pas de treizième coup. Elle le sonne quand même.",
			"Dans le marais, une lanterne s'éteint. Quelque part, un enfant cesse de l'appeler.",
			"« Je t'avais promis la cloche, Aubin. Tu l'as entendue. »",
			"À l'est, au-dessus des douves, le ciel pâlit. L'aube se lève sur Sainte-Vesprée.",
		],
	},
	&"rester": {
		name = "Rester",
		lines = [
			"Ysolde pose la main sur la Veuve. Le bronze est tiède, comme une épaule.",
			"La Fêlure monte dans son bras, dans sa gorge. Elle ne la retient plus.",
			"En bas, les Redites s'arrêtent l'une après l'autre, et s'endorment.",
			"Il reste une sonneuse au beffroi. Elle sonne les heures, toutes, pour toujours.",
			"La ville dort enfin. Elle, non.",
		],
	},
}
const TITLE := "res://scenes/title.tscn"
const TRUE_DELIVERED := 12
const TRUE_FELURE := 1.0 / 3.0
const LINE_TIME := 5.5
const FADE := 1.0
const GOLD := Color("#f0c987")
const INK := Color("#e9d9b8")
const DIM := Color("#6a5a4a")

var _game: Node
var _choices: Array = []
var _cursor := 0
## &"" while choosing; then the ending being told.
var playing := &""
var _line := 0
var _time := 0.0
var _canvas := Control.new()


## Pauses the game and asks what Ysolde does with the bell.
static func offer(game: Node, arsenal: Arsenal) -> Ending:
	var ending := Ending.new()
	ending._game = game
	ending._choices = choices(arsenal)
	game.add_child(ending)
	return ending


## The endings on offer, in order: {id, open, why}; "rester" only when the Fêlure is full.
static func choices(arsenal: Arsenal) -> Array:
	var list := [{id = &"briser", open = true, why = ""}]
	var true_open := arsenal.felure_ratio() <= TRUE_FELURE and arsenal.delivered >= TRUE_DELIVERED
	list.append({id = &"treizieme", open = true_open, why = "" if true_open else "Il faudrait une Fêlure basse et %d Redites délivrées (%d)." % [TRUE_DELIVERED, arsenal.delivered]})
	if arsenal.felure >= Arsenal.FELURE_MAX:
		list.append({id = &"rester", open = true, why = ""})
	return list


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ending)
	add_child(_canvas)
	Sound.play(&"bell", 0.0, -4.0)


func _process(delta: float) -> void:
	_time += delta
	_canvas.queue_redraw()
	if playing == &"":
		_choose()
		return
	var lines: Array = ALL[playing].lines
	var skip := Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept")
	if _time < LINE_TIME and not (skip and _time > FADE):
		return
	_time = 0.0
	_line += 1
	if _line <= lines.size():  # the last step, past the lines, is the title of the ending
		Sound.play(&"bell", 0.0, -10.0)
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)


func _choose() -> void:
	if MenuInput.down() or MenuInput.up():
		_cursor = (_cursor + (1 if MenuInput.down() else -1) + _choices.size()) % _choices.size()
		Sound.play(&"menu_move", 0.05, -6.0)
	elif Input.is_action_just_pressed(&"attack"):
		get_tree().paused = false
		queue_free()
	elif Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept"):
		var choice: Dictionary = _choices[_cursor]
		if not choice.open:
			Sound.play(&"menu_move", 0.0, -2.0)
			return
		play(choice.id)


## Tells ending `id` from its first line; the night is recorded as ended in the save.
func play(id: StringName) -> void:
	playing = id
	_line = 0
	_time = 0.0
	Sound.music(&"story")
	if _game is Game:
		_game.end_night(id)
	else:
		push_error("Ending told outside a Game: the end of the night is not saved.")


func _draw_ending() -> void:
	var size := _canvas.size
	var font := _canvas.get_theme_default_font()
	if playing == &"":
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, minf(0.75, _time * 2.0)))
		_canvas.draw_string(Fonts.TITLE, Vector2(0, 70), "La Veuve", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GOLD)
		for i in _choices.size():
			var choice: Dictionary = _choices[i]
			var y := 112.0 + i * 24.0
			var color := (GOLD if i == _cursor else INK) if choice.open else DIM
			_canvas.draw_string(font, Vector2(0, y), ("›  %s  ‹" if i == _cursor else "%s") % ALL[choice.id].name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, color)
		var chosen: Dictionary = _choices[_cursor]
		if not chosen.open:
			_canvas.draw_string(font, Vector2(0, 112.0 + _choices.size() * 24.0 + 8.0), chosen.why, HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, DIM)
		_canvas.draw_string(font, Vector2(0, size.y - 16), "Saut : choisir   ·   Attaque : pas encore", HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, DIM)
		return
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK if _line > 0 else Color(0, 0, 0, minf(1.0, _time / FADE)))
	var lines: Array = ALL[playing].lines
	var alpha := minf(1.0, minf(_time / FADE, (LINE_TIME - _time) / FADE))
	if _line < lines.size():
		_paragraph(font, lines[_line], size, Color(INK, alpha))
		return
	_canvas.draw_string(Fonts.TITLE, Vector2(0, size.y / 2.0 - 4.0), ALL[playing].name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(GOLD, alpha))
	_canvas.draw_string(font, Vector2(0, size.y / 2.0 + 18.0), "Fin", HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(INK, alpha))


## One line of the ending, wrapped and centred on the screen.
func _paragraph(font: Font, text: String, size: Vector2, color: Color) -> void:
	var width := size.x * 0.7
	var height := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, 12).y
	_canvas.draw_multiline_string(font, Vector2((size.x - width) / 2.0, (size.y - height) / 2.0 + 12.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, 12, -1, color)
