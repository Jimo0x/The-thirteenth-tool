class_name Ending
extends CanvasLayer
## The end of the night, at the Veuve. First the choice — what Ysolde does with the bell — then
## that ending told as a Cinematic, then back to the title. Which endings she may choose
## follows what she has become (spec §8.9): breaking the bell is always there; the thirteenth
## stroke wants a low Fêlure and twelve Redites delivered; staying shows only once the Fêlure is
## full.

const NIGHT := Color(0.7, 0.75, 1.0)
const EMBER := Color(1.2, 0.85, 0.7)
const DAWN := Color(1.35, 1.1, 0.9)
const ALL := {
	&"briser": {
		name = "Briser la Veuve",
		shots = [
			{text = "Ysolde lève l'épée contre le bronze que son père a fondu.", backdrop = &"hall", figure = &"bell", mood = EMBER},
			{text = "La Veuve se fend d'un bout à l'autre. Le treizième coup ne sonnera jamais.", backdrop = &"hall", figure = &"ysolde", mood = EMBER},
			{text = "Au matin, la ville se réveille. Trois cents ans lui tombent dessus d'un coup : les poutres, les visages, les noms.", backdrop = &"town", figure = &"", mood = Color(1.0, 0.95, 0.9)},
			{text = "Aubin reste au marais. Il y restera.", backdrop = &"swamp", figure = &"lantern", mood = NIGHT},
			{text = "La nuit a cessé. Le deuil, non.", backdrop = &"cemetery", figure = &"ysolde", mood = NIGHT},
		],
	},
	&"treizieme": {
		name = "Le treizième coup",
		shots = [
			{text = "Ysolde prend la corde. Elle compte, cette fois : un, deux… douze.", backdrop = &"hall", figure = &"bell", mood = NIGHT},
			{text = "Il n'y a pas de treizième coup. Elle le sonne quand même.", backdrop = &"hall", figure = &"bell", mood = EMBER},
			{text = "Dans le marais, une lanterne s'éteint. Quelque part, un enfant cesse de l'appeler.", backdrop = &"swamp", figure = &"lantern", mood = NIGHT},
			{text = "« Je t'avais promis la cloche, Aubin. Tu l'as entendue. »", backdrop = &"cemetery", figure = &"ysolde", mood = Color(0.95, 0.9, 1.05)},
			{text = "À l'est, au-dessus des douves, le ciel pâlit. L'aube se lève sur Sainte-Vesprée.", backdrop = &"town", figure = &"", mood = DAWN},
		],
	},
	&"rester": {
		name = "Rester",
		shots = [
			{text = "Ysolde pose la main sur la Veuve. Le bronze est tiède, comme une épaule.", backdrop = &"hall", figure = &"bell", mood = EMBER},
			{text = "La Fêlure monte dans son bras, dans sa gorge. Elle ne la retient plus.", backdrop = &"church", figure = &"ysolde", mood = Color(1.1, 0.7, 0.9)},
			{text = "En bas, les Redites s'arrêtent l'une après l'autre, et s'endorment.", backdrop = &"cemetery", figure = &"", mood = NIGHT},
			{text = "Il reste une sonneuse au beffroi. Elle sonne les heures, toutes, pour toujours.", backdrop = &"hall", figure = &"bell", mood = NIGHT},
			{text = "La ville dort enfin. Elle, non.", backdrop = &"town", figure = &"", mood = Color(0.55, 0.6, 0.85)},
		],
	},
}
## After the ending, what became of the four lucid townsfolk, each where they stood that night;
## Corentin's line takes the number of Redites delivered.
const AFTER := {
	&"briser": {
		heloise = "Héloïse plie le drap. Il est sec. Le lavoir est en ruine, et elle a trois cents ans de plus.",
		gaspard = "Gaspard Lourdel ramasse un éclat de la Veuve et le garde dans sa poche. Il ne fondra plus jamais rien.",
		anselme = "Le Père Anselme dit la messe des morts pour Aubin, trois siècles en retard. Personne d'autre ne vient.",
		corentin = "Corentin Vasse ferme son registre. Délivrées : %d. « Le reste, je ne l'écris pas. »",
	},
	&"treizieme": {
		heloise = "Héloïse étend le drap au soleil. Pour la première fois depuis trois cents ans, il sèche.",
		gaspard = "Gaspard Lourdel descend au marais avec une barque et une gaffe. Ce soir, Aubin aura une tombe.",
		anselme = "Le Père Anselme sonne les matines à la petite cloche de la chapelle. Une seule fois, et à l'heure.",
		corentin = "Corentin Vasse écrit la dernière ligne du registre : « Délivrées : %d. Une sonneuse, rentrée chez elle. »",
	},
	&"rester": {
		heloise = "Héloïse ne lave plus rien. Chaque soir, elle laisse une lanterne allumée au pied du beffroi.",
		gaspard = "Une fois l'an, Gaspard Lourdel monte graisser le joug de la Veuve. Il ne lève pas les yeux vers la sonneuse.",
		anselme = "Le Père Anselme prie pour elle à chaque heure. C'est-à-dire tout le temps.",
		corentin = "Corentin Vasse ajoute une ligne au registre : « Une Redite de plus. La dernière. » Délivrées : %d.",
	},
}
const AFTER_SCENES := {heloise = &"cemetery", gaspard = &"church", anselme = &"church", corentin = &"town"}
const TITLE := "res://scenes/title.tscn"
const TRUE_DELIVERED := 12
const TRUE_FELURE := 1.0 / 3.0
const GOLD := Color("#f0c987")
const INK := Color("#e9d9b8")
const DIM := Color("#6a5a4a")

var _game: Node
var _choices: Array = []
var _cursor := 0
## &"" while choosing; then the ending being told.
var playing := &""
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


## Tells ending `id`; the night is recorded as ended in the save.
func play(id: StringName) -> void:
	playing = id
	_canvas.visible = false
	Sound.music(&"story")
	if _game is Game:
		_game.end_night(id)
	else:
		push_error("Ending told outside a Game: the end of the night is not saved.")
	var delivered: int = _game.player.arsenal.delivered if _game is Game else 0
	var told := Cinematic.play(self, ALL[id].shots + afterword(id, delivered), ALL[id].name)
	told.finished.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(TITLE))


## The townsfolk's shots told after ending `id`.
static func afterword(id: StringName, delivered: int) -> Array:
	var shots := []
	for who: String in AFTER[id]:
		var line: String = AFTER[id][who]
		shots.append({text = line % delivered if "%d" in line else line, backdrop = AFTER_SCENES[who], figure = StringName("folk:" + who), mood = ALL[id].shots[-1].mood})
	return shots


func _draw_ending() -> void:
	var size := _canvas.size
	var font := _canvas.get_theme_default_font()
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, minf(0.75, _time * 2.0)))
	_canvas.draw_string(Fonts.TITLE, Vector2(0, 70), Lang.t("La Veuve"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GOLD)
	for i in _choices.size():
		var choice: Dictionary = _choices[i]
		var y := 112.0 + i * 24.0
		var color := (GOLD if i == _cursor else INK) if choice.open else DIM
		_canvas.draw_string(font, Vector2(0, y), Lang.t(("›  %s  ‹" if i == _cursor else "%s") % ALL[choice.id].name), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, color)
	var chosen: Dictionary = _choices[_cursor]
	if not chosen.open:
		_canvas.draw_string(font, Vector2(0, 112.0 + _choices.size() * 24.0 + 8.0), Lang.t(chosen.why), HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, DIM)
	_canvas.draw_string(font, Vector2(0, size.y - 16), Lang.t("Saut : choisir   ·   Attaque : pas encore"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, DIM)
