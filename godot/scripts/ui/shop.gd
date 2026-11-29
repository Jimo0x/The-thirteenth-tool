class_name Shop
extends CanvasLayer
## A counter in the Ville basse: what a townsperson has to offer for Bronze. The game waits while
## Ysolde looks; Jump buys, Attack leaves. Wares with an `id` are sold once (kept in Arsenal.found,
## as the thing they give: "tear:shop:1" counts as a Larme like any other); the others can be
## bought again.

## Counter -> wares: {id, name, text, price, give}. `give` is a kind Arsenal.collect knows (tear,
## coeur, cire) or a service: &"penance" (the Fêlure closes by PENANCE), &"soup" (life and gourd
## filled).
const WARES := {
	&"boutique": [
		{id = "tear:shop:1", name = "Larme de cierge", text = "Une gorgée de plus dans la gourde.", price = 400, give = &"tear"},
		{id = "tear:shop:2", name = "Larme de cierge", text = "Une gorgée de plus dans la gourde.", price = 750, give = &"tear"},
		{id = "coeur:shop:1", name = "Cœur de bronze", text = "+%d de vie, pour de bon." % Arsenal.HEART_HP, price = 350, give = &"coeur"},
		{id = "cire:shop:1", name = "Cire votive", text = "De quoi apprendre une compétence.", price = 200, give = &"cire"},
		{id = "cire:shop:2", name = "Cire votive", text = "De quoi apprendre une compétence.", price = 320, give = &"cire"},
		{id = "cire:shop:3", name = "Cire votive", text = "De quoi apprendre une compétence.", price = 480, give = &"cire"},
	],
	&"eglise": [
		{id = "", name = "Pénitence", text = "La Fêlure se referme un peu (−%d)." % 10, price = 150, give = &"penance"},
	],
	&"auberge": [
		{id = "", name = "Une soupe chaude", text = "Toute ta vie, et la gourde pleine.", price = 30, give = &"soup"},
	],
}
const PENANCE := 10
const GOLD := Color("#f0c987")
const INK := Color("#e9d9b8")
const DIM := Color("#6a5a4a")

var counter := &""
var keeper := ""
var greeting := ""
var _player: Player
var _cursor := 0
var _canvas := Control.new()


## Opens `counter`'s wares for `player`; `greeting` is what the keeper says over them.
static func open(player: Player, counter_id: StringName, keeper_name: String, greeting_line: String) -> Shop:
	var shop := Shop.new()
	shop.counter = counter_id
	shop.keeper = keeper_name
	shop.greeting = greeting_line
	shop._player = player
	player.get_tree().root.add_child(shop)
	return shop


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_shop)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()
	var wares: Array = WARES[counter]
	if MenuInput.down() or MenuInput.up():
		_cursor = (_cursor + (1 if MenuInput.down() else -1) + wares.size()) % wares.size()
		Sound.play(&"menu_move", 0.05, -6.0)
	elif Input.is_action_just_pressed(&"attack"):
		get_tree().paused = false
		queue_free()
	elif Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"ui_accept"):
		Sound.play(&"gigan" if buy(wares[_cursor]) else &"menu_move", 0.0, -4.0)


## Pays for `ware` and hands it over; false (nothing spent) if it is sold or too dear.
func buy(ware: Dictionary) -> bool:
	var arsenal := _player.arsenal
	if sold(ware) or arsenal.bronze < ware.price:
		return false
	arsenal.bronze -= ware.price
	match ware.give:
		&"penance":
			arsenal.felure = maxi(0, arsenal.felure - PENANCE)
			arsenal.changed.emit()
		&"soup":
			_player.health.hp = _player.health.max_hp
			arsenal.refill_flask()
		_:
			arsenal.collect(ware.id)
	return true


func sold(ware: Dictionary) -> bool:
	return ware.id != "" and ware.id in _player.arsenal.found


func _draw_shop() -> void:
	var size := _canvas.size
	var font := _canvas.get_theme_default_font()
	var box := Rect2(size.x * 0.18, 40, size.x * 0.64, size.y - 80)
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	_canvas.draw_rect(box, Color(0.05, 0.03, 0.03, 0.94))
	_canvas.draw_rect(box, Color(GOLD, 0.6), false, 1.0)
	_canvas.draw_string(Fonts.TITLE, box.position + Vector2(0, 24), Lang.t(keeper.get_slice(",", 0)), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, GOLD)
	_canvas.draw_multiline_string(font, box.position + Vector2(14, 42), Lang.t(greeting), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 28, 10, -1, Color(INK, 0.8))
	var wares: Array = WARES[counter]
	for i in wares.size():
		var ware: Dictionary = wares[i]
		var y := box.position.y + 84 + i * 18
		var dear: bool = sold(ware) or _player.arsenal.bronze < ware.price
		var color := (GOLD if i == _cursor else INK) if not dear else DIM
		var label: String = ("›  %s" if i == _cursor else "   %s") % ware.name
		_canvas.draw_string(font, Vector2(box.position.x + 18, y), Lang.t(label), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
		var price := "Vendu" if sold(ware) else "%d Bronze" % ware.price
		_canvas.draw_string(font, Vector2(box.position.x, y), Lang.t(price), HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 18, 11, color)
	var chosen: Dictionary = wares[_cursor]
	_canvas.draw_string(font, Vector2(box.position.x, box.end.y - 34), Lang.t(chosen.text), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10, Color(INK, 0.85))
	_canvas.draw_string(font, Vector2(box.position.x, box.end.y - 14), Lang.t("Bronze : %d   ·   Saut : acheter   ·   Attaque : partir" % _player.arsenal.bronze), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 9, DIM)
