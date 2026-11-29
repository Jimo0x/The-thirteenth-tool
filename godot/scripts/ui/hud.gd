class_name Hud
extends CanvasLayer
## A small reliquary in the top-left corner, drawn with fine lines (the UI runs at full
## resolution, so half-pixel strokes stay crisp): a gothic quatrefoil holding the weapon in hand
## (the other one waits in a little disc, the level shows as studs under it), a slim health bar
## ending in a lancet point with a notch every 25 points (the part just lost lingers pale, then
## drains), a gilt rule curling under it, the Ferveur in three segments, the gourd and the Bronze;
## the Fêlure cracks the quatrefoil. A boss's name and bar sit along the bottom.

const EMBLEM := Vector2(13, 12)
const EMBLEM_RADIUS := 7.5
const SPARE := Vector2(22.5, 20.5)
const SPARE_RADIUS := 3.6
const BAR_AT := Vector2(23, 8)
## Width per 100 health, and height.
const BAR_SIZE := Vector2(54, 2.5)
const NOTCH_HP := 25
const FERVOUR_AT := Vector2(25, 14.5)
const FERVOUR_SEGMENT := Vector2(9, 1.2)
const BRONZE_METAL := Color("#c9934a")
const BRONZE_LIGHT := Color("#f0c987")
const BRONZE_DARK := Color("#5a3a1a")
const INK := Color("#e9d9b8")
const BACK_COLOR := Color("#120a0c")
const HEALTH_COLOR := Color("#b3192a")
const HEALTH_LIGHT := Color("#ff7062")
const LOSS_COLOR := Color("#f0b0a0")
const LOSS_DRAIN := 0.6
const COIN_COLOR := Color("#e0a050")
const BOSS_BAR := Vector2(190, 2)
const FONT_SIZE := 7
const BOSS_FONT_SIZE := 12
const OUTLINE := Color("#08070b")
const FINE := 0.5
## The Fêlure is drawn as a crack across the quatrefoil, from its lower lobe up through the
## weapon; it runs further along this path as the Fêlure grows.
const CRACK := [Vector2(1, 9), Vector2(3, 5), Vector2(1, 2), Vector2(4, -1), Vector2(1, -4), Vector2(3, -8)]
const CRACK_COLOR := Color(2.0, 1.3, 0.6)

var _shown_loss := 1.0
var _time := 0.0

@onready var _canvas: Control = $Canvas


## A small drawing of a weapon centred on `at`, about 12 px across, for the HUD, the menu, the
## Livre and the stands.
static func draw_weapon(canvas: CanvasItem, weapon: StringName, at: Vector2, color: Color) -> void:
	var bronze := Color(BRONZE_METAL, color.a)
	match weapon:
		&"sword":  # long blade to a point, curled guard, wheel pommel
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-2, 1), at + Vector2(5, -6), at + Vector2(7, -7), at + Vector2(6, -5), at + Vector2(-1, 2)]), color)
			canvas.draw_line(at + Vector2(-1, 1), at + Vector2(6, -6), color.lightened(0.5), 0.6)
			canvas.draw_line(at + Vector2(-4, -1), at + Vector2(1, 4), bronze, 1.6)
			canvas.draw_line(at + Vector2(-2, 2), at + Vector2(-5, 5), Color(0.55, 0.15, 0.18, color.a), 1.6)
			canvas.draw_circle(at + Vector2(-6, 6), 1.3, bronze)
		&"short_sword":  # a broad leaf blade on a short hilt
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-1, 1), at + Vector2(2, -4), at + Vector2(5, -5), at + Vector2(4, -2), at + Vector2(1, 3)]), color)
			canvas.draw_line(at + Vector2(0, 2), at + Vector2(4, -4), color.lightened(0.5), 0.6)
			canvas.draw_line(at + Vector2(-3, 0), at + Vector2(1, 4), bronze, 1.6)
			canvas.draw_line(at + Vector2(-1, 2), at + Vector2(-4, 5), bronze.darkened(0.3), 1.6)
		&"spear":  # a long shaft, a leaf head and a red tassel
			canvas.draw_line(at + Vector2(-7, 7), at + Vector2(3, -3), Color(0.48, 0.34, 0.2, color.a), 1.5)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(2, -2), at + Vector2(3, -5), at + Vector2(7, -7), at + Vector2(5, -3)]), color)
			canvas.draw_line(at + Vector2(2, -2), at + Vector2(6, -6), color.lightened(0.5), 0.6)
			canvas.draw_line(at + Vector2(2, -1), at + Vector2(1, 3), Color(0.8, 0.16, 0.23, color.a), 1.2)
		&"bow":
			canvas.draw_arc(at + Vector2(-4, 0), 7.0, -1.1, 1.1, 12, bronze, 2.0)
			canvas.draw_line(at + Vector2(-1, -6), at + Vector2(-1, 6), Color(color, color.a * 0.8), 1.0)
			canvas.draw_line(at + Vector2(-3, 0), at + Vector2(5, 0), color, 1.0)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(4, -2), at + Vector2(7, 0), at + Vector2(4, 2)]), color)
		&"axe":
			canvas.draw_line(at + Vector2(0, 7), at + Vector2(0, -7), bronze.darkened(0.2), 2.0)
			for side in [-1.0, 1.0]:  # the double head, a crescent either side of the haft
				canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(side * 1, -5), at + Vector2(side * 6, -8), at + Vector2(side * 7, -4), at + Vector2(side * 6, 0), at + Vector2(side * 1, -2)]), color)
				canvas.draw_line(at + Vector2(side * 6, -8), at + Vector2(side * 6, 0), color.lightened(0.5), 1.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps redrawing while paused, to step aside for the Livre
	_canvas.draw.connect(_draw_hud)


func _process(delta: float) -> void:
	_time += delta
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var ratio := float(player.health.hp) / player.health.max_hp
		_shown_loss = ratio if ratio > _shown_loss else move_toward(_shown_loss, ratio, LOSS_DRAIN * delta)
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var book := get_tree().get_first_node_in_group(&"book") as Book
	if player == null or (book != null and book.is_open()):
		return
	_draw_shade()
	var bar_end := _draw_health(player)
	_draw_fervour(player)
	_draw_flask(player.arsenal, Vector2(bar_end + 5, 5))
	_draw_weapons(player.arsenal)
	_draw_felure(player.arsenal.felure_ratio())
	_draw_bronze(player.arsenal.bronze, Vector2(SPARE.x + SPARE_RADIUS + 5, 21))
	_draw_unread(Book.unread(player.arsenal), Vector2(6, 33))
	_draw_boss()


## A new chapter waiting in the Livre: a pulsing seal and its name, until it is read.
func _draw_unread(chapters: Array, at: Vector2) -> void:
	if chapters.is_empty():
		return
	var glow := 0.6 + 0.4 * sin(_time * 4.0)
	_canvas.draw_colored_polygon(diamond(at, 2.2), OUTLINE)
	_canvas.draw_colored_polygon(diamond(at, 1.6), Color(HEALTH_LIGHT, glow))
	var label := "Livre (%s) : %s" % [ControllerGlyphs.label(&"book", InputDevice.family), ", ".join(chapters.slice(0, 2).map(Lang.t)) + (" …" if chapters.size() > 2 else "")]
	_text(at + Vector2(4, 2.4), label, INK, HORIZONTAL_ALIGNMENT_LEFT, -1)


## A soft dark pool behind the corner, so the reliquary reads over bright scenery.
func _draw_shade() -> void:
	for i in 6:
		var reach := 1.0 - i / 6.0
		_canvas.draw_circle(Vector2(18, 10), 44.0 * reach + 8.0, Color(0, 0, 0, 0.06))


## The bar runs from behind the quatrefoil and ends in a lancet point; returns where it ends.
func _draw_health(player: Player) -> float:
	var ratio := float(player.health.hp) / player.health.max_hp
	var length := BAR_SIZE.x * player.health.max_hp / 100.0
	var bar := Rect2(BAR_AT, Vector2(length, BAR_SIZE.y))
	var tip := Vector2(bar.end.x + 5, bar.get_center().y)
	var frame := PackedVector2Array([
		bar.position + Vector2(-2, -1), Vector2(bar.end.x, bar.position.y - 1),
		Vector2(bar.end.x + 2.5, bar.position.y - 0.4), tip,
		Vector2(bar.end.x + 2.5, bar.end.y + 0.4), Vector2(bar.end.x, bar.end.y + 1),
		bar.position + Vector2(-2, bar.size.y + 1)])
	_canvas.draw_colored_polygon(frame, OUTLINE)
	_canvas.draw_rect(bar, BACK_COLOR)
	_canvas.draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - 1), Vector2(length, 1)), Color(HEALTH_COLOR, 0.18))
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * _shown_loss, bar.size.y)), LOSS_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * ratio, bar.size.y)), HEALTH_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * ratio, FINE)), HEALTH_LIGHT)
	# Low on blood, the bar's edge beats.
	if ratio <= 0.25:
		_canvas.draw_rect(Rect2(bar.position + Vector2(length * ratio - 1, 0), Vector2(1, bar.size.y)), Color(HEALTH_LIGHT, 0.5 + 0.5 * sin(_time * 8.0)))
	for hp in range(NOTCH_HP, player.health.max_hp, NOTCH_HP):
		var x := bar.position.x + length * hp / player.health.max_hp
		_canvas.draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(OUTLINE, 0.7), FINE)
	_canvas.draw_polyline(frame + PackedVector2Array([frame[0]]), BRONZE_METAL, FINE)
	_canvas.draw_line(Vector2(bar.position.x, bar.position.y - 1), Vector2(bar.end.x, bar.position.y - 1), BRONZE_LIGHT, FINE * 0.6)
	# A gilt rule under the bar, ending in a curl and a stud.
	var rule_y := bar.end.y + 2.5
	_canvas.draw_line(Vector2(bar.position.x + 1, rule_y), Vector2(tip.x - 3, rule_y), Color(BRONZE_METAL, 0.8), FINE)
	_canvas.draw_arc(Vector2(tip.x - 3, rule_y - 1.2), 1.2, PI / 2.0, PI * 2.2, 10, Color(BRONZE_METAL, 0.8), FINE)
	_canvas.draw_colored_polygon(diamond(tip + Vector2(2.5, 0), 1.1), BRONZE_LIGHT)
	return tip.x + 3.5


func _draw_felure(ratio: float) -> void:
	var left := ratio * (CRACK.size() - 1)
	for i in CRACK.size() - 1:
		if left <= 0.0:
			return
		var from: Vector2 = EMBLEM + CRACK[i]
		var to: Vector2 = from.lerp(EMBLEM + CRACK[i + 1], minf(left, 1.0))
		_canvas.draw_line(from, to, CRACK_COLOR, 0.7)
		left -= 1.0


## Three fine segments under the rule, lit in the technique's colour as they fill.
func _draw_fervour(player: Player) -> void:
	if player.arsenal.technique == &"":
		return
	var tint: Color = Techniques.ALL[player.arsenal.technique].color
	for i in 3:
		var box := Rect2(FERVOUR_AT + Vector2(i * (FERVOUR_SEGMENT.x + 2.5), 0), FERVOUR_SEGMENT)
		var fill := clampf((player.fervour - i * Techniques.COST) / Techniques.COST, 0.0, 1.0)
		_canvas.draw_rect(box.grow(0.6), OUTLINE)
		_canvas.draw_rect(Rect2(box.position, Vector2(box.size.x * fill, box.size.y)), tint if fill >= 1.0 else Color(tint.clamp(), 0.5))
		_canvas.draw_colored_polygon(diamond(Vector2(box.end.x + 1.25, box.get_center().y), 0.9), tint if fill >= 1.0 else BRONZE_DARK)


## The gourd after the bar's point: a round vial whose liquid shows what is left, a drop per sip.
func _draw_flask(arsenal: Arsenal, at: Vector2) -> void:
	var bulb := at + Vector2(2.2, 4.2)
	var neck := Rect2(at + Vector2(1.4, 0.2), Vector2(1.6, 2.2))
	_canvas.draw_rect(neck.grow(0.5), OUTLINE)
	_canvas.draw_circle(bulb, 2.8, OUTLINE)
	_canvas.draw_rect(neck, BRONZE_METAL)
	_canvas.draw_circle(bulb, 2.2, BACK_COLOR)
	var full := float(arsenal.flask_sips) / arsenal.flask_capacity()
	if full > 0.0:  # the liquid: the bulb's lower part, up to its level
		var level := bulb.y + 2.2 - 4.4 * full
		var liquid := PackedVector2Array()
		for i in 17:
			var point := bulb + Vector2.from_angle(TAU * i / 16.0) * 2.2
			liquid.append(Vector2(point.x, maxf(point.y, level)))
		_canvas.draw_colored_polygon(liquid, Player.DRINK_COLOR * 0.75)
	_canvas.draw_arc(bulb, 2.2, 0.0, TAU, 16, BRONZE_METAL, FINE * 0.8)
	_canvas.draw_arc(bulb, 1.4, PI * 1.1, PI * 1.45, 4, Color(1, 1, 1, 0.5), FINE * 0.6)
	for sip in arsenal.flask_capacity():
		var drop := at + Vector2(8 + sip * 3.2, 4.2)
		_canvas.draw_circle(drop, 1.0, Player.DRINK_COLOR if sip < arsenal.flask_sips else Color(INK, 0.16))
		if sip == arsenal.flask_sips and arsenal.flask_hits > 0:
			_canvas.draw_circle(drop, 1.0 * arsenal.flask_hits / Arsenal.FLASK_HITS, Player.DRINK_COLOR * 0.8)  # the sip filling up


## The quatrefoil holds the weapon in hand, its level as studs on the lower lobe; the other
## weapon waits small and dim beside it.
func _draw_weapons(arsenal: Arsenal) -> void:
	var held := arsenal.slots[arsenal.active]
	var spare := arsenal.slots[1 - arsenal.active]
	_draw_disc(SPARE, SPARE_RADIUS)
	if spare != Arsenal.NONE:
		_canvas.draw_set_transform(SPARE, 0.0, Vector2.ONE * 0.38)
		draw_weapon(_canvas, spare, Vector2.ZERO, Color(Weapons.level_data(spare, arsenal.level(spare)).color.clamp().darkened(0.3), 0.9))
		_canvas.draw_set_transform(Vector2.ZERO)
	_draw_quatrefoil(EMBLEM, EMBLEM_RADIUS)
	var tint: Color = Weapons.level_data(held, arsenal.level(held)).color
	_canvas.draw_set_transform(EMBLEM, 0.0, Vector2.ONE * 0.72)
	draw_weapon(_canvas, held, Vector2.ZERO, tint)
	_canvas.draw_set_transform(Vector2.ZERO)
	for stud in Weapons.MAX_LEVEL:
		var at := EMBLEM + Vector2((stud - (Weapons.MAX_LEVEL - 1) / 2.0) * 2.0, EMBLEM_RADIUS + 1.6)
		_canvas.draw_circle(at, 0.6, tint if stud < arsenal.level(held) else BRONZE_DARK)


## Four lobes round a centre, the window shape of the cathedral: dark glass, a bronze came.
func _draw_quatrefoil(centre: Vector2, radius: float) -> void:
	var lobe := radius * 0.5
	var lobes: Array[Vector2] = []
	for i in 4:
		lobes.append(centre + Vector2.from_angle(i * PI / 2.0) * radius * 0.48)
	for pass_index in 3:
		var grow: float = [1.4, 0.7, 0.0][pass_index]
		var color: Color = [OUTLINE, BRONZE_METAL, BACK_COLOR][pass_index]
		for at in lobes:
			_canvas.draw_circle(at, lobe + grow, color)
		_canvas.draw_circle(centre, radius * 0.55 + grow, color)
	for at in lobes:  # a glint on each lobe
		_canvas.draw_arc(at, lobe - 0.8, PI * 1.1, PI * 1.5, 6, Color(INK, 0.18), FINE)
	for i in 4:  # the cusps between lobes, small bronze points
		_canvas.draw_colored_polygon(diamond(centre + Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * radius * 0.92, 0.9), BRONZE_LIGHT)


func _draw_disc(centre: Vector2, radius: float) -> void:
	_canvas.draw_circle(centre, radius + 1.2, OUTLINE)
	_canvas.draw_circle(centre, radius + 0.6, BRONZE_METAL)
	_canvas.draw_circle(centre, radius, BACK_COLOR)


func _draw_bronze(amount: int, at: Vector2) -> void:
	_canvas.draw_colored_polygon(diamond(at, 2.0), OUTLINE)
	_canvas.draw_colored_polygon(diamond(at, 1.4), COIN_COLOR)
	_canvas.draw_line(at + Vector2(-0.6, -0.3), at + Vector2(0, -0.9), Color(1, 1, 1, 0.6), FINE * 0.6)
	_text(at + Vector2(3.5, 2.4), str(amount), INK, HORIZONTAL_ALIGNMENT_LEFT, -1)


func _draw_boss() -> void:
	var boss := get_tree().get_first_node_in_group(&"boss") as Boss
	if boss == null:
		_draw_champion()
		return
	# While the intro strikes the name, the HUD does not repeat it.
	if boss.is_dead() or get_tree().get_first_node_in_group(&"boss_intro") != null:
		return
	var view := _canvas.size
	var bar := Rect2(Vector2((view.x - BOSS_BAR.x) / 2.0, view.y - 10), BOSS_BAR)
	var name := boss.title()
	var width := Fonts.TITLE.get_string_size(Lang.t(name), HORIZONTAL_ALIGNMENT_LEFT, -1, BOSS_FONT_SIZE).x
	var name_y := bar.position.y - 4
	_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, name_y), Lang.t(name), HORIZONTAL_ALIGNMENT_CENTER, view.x, BOSS_FONT_SIZE, 3, OUTLINE)
	_canvas.draw_string(Fonts.TITLE, Vector2(0, name_y), Lang.t(name), HORIZONTAL_ALIGNMENT_CENTER, view.x, BOSS_FONT_SIZE, BRONZE_LIGHT)
	for side in [-1.0, 1.0]:  # fine rules either side of the name, with a stud per phase
		var from := Vector2(view.x / 2.0 + side * (width / 2.0 + 5.0), name_y - 3.5)
		_canvas.draw_line(from, from + Vector2(side * 36.0, 0), Color(BRONZE_METAL, 0.7), FINE)
	for i in boss.phases:
		var at := Vector2(view.x / 2.0 + (i - (boss.phases - 1) / 2.0) * 6.0, name_y + 2.5)
		_canvas.draw_colored_polygon(diamond(at, 1.6), OUTLINE)
		_canvas.draw_colored_polygon(diamond(at, 1.1), HEALTH_LIGHT if i < boss.phase else BRONZE_DARK)
	# The bar is an option: by default the fight is read from the boss itself.
	if not Settings.boss_health_bar:
		return
	_canvas.draw_rect(bar.grow(0.8), OUTLINE)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.health.hp / boss.health.max_hp, bar.size.y)), Color("#e07a2a"))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.health.hp / boss.health.max_hp, FINE)), Color("#ffc080"))
	_canvas.draw_rect(bar.grow(0.8), Color(BRONZE_METAL, 0.8), false, FINE)
	for share in range(1, boss.phases):
		var x: float = bar.position.x + bar.size.x * share / boss.phases
		_canvas.draw_colored_polygon(diamond(Vector2(x, bar.get_center().y), 1.6), BRONZE_LIGHT)
	for side in [bar.position.x - 3.0, bar.end.x + 3.0]:
		_canvas.draw_colored_polygon(diamond(Vector2(side, bar.get_center().y), 1.8), BRONZE_METAL)


## The champion Ysolde is near: its name over a narrower bar (always shown, its fight is short).
func _draw_champion() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	# While an intro strikes its name, the HUD does not repeat it.
	if player == null or get_tree().get_first_node_in_group(&"boss_intro") != null:
		return
	for node in get_tree().get_nodes_in_group(&"champion"):
		var enemy := node as Enemy
		if enemy.is_dead() or not enemy.visible or enemy.global_position.distance_to(player.global_position) > Champion.NOTICE:
			continue
		var champion := enemy.get_children().filter(func(child: Node) -> bool: return child is Champion)[0] as Champion
		var view := _canvas.size
		var bar := Rect2(Vector2((view.x - BOSS_BAR.x * 0.7) / 2.0, view.y - 10), Vector2(BOSS_BAR.x * 0.7, BOSS_BAR.y))
		var name_y := bar.position.y - 4
		var tint := Color("#ff5a3a") if champion.enraged else Color("#e07a2a")
		_canvas.draw_string_outline(Fonts.TITLE, Vector2(0, name_y), Lang.t(champion.title()), HORIZONTAL_ALIGNMENT_CENTER, view.x, BOSS_FONT_SIZE - 2, 3, OUTLINE)
		_canvas.draw_string(Fonts.TITLE, Vector2(0, name_y), Lang.t(champion.title()), HORIZONTAL_ALIGNMENT_CENTER, view.x, BOSS_FONT_SIZE - 2, BRONZE_LIGHT)
		var width := Fonts.TITLE.get_string_size(Lang.t(champion.title()), HORIZONTAL_ALIGNMENT_LEFT, -1, BOSS_FONT_SIZE - 2).x
		for side in [-1.0, 1.0]:  # its frame: fine rules either side of the name, studs at the bar's ends
			var from := Vector2(view.x / 2.0 + side * (width / 2.0 + 5.0), name_y - 3.5)
			_canvas.draw_line(from, from + Vector2(side * 24.0, 0), Color(BRONZE_METAL, 0.7), FINE)
			_canvas.draw_colored_polygon(diamond(Vector2(bar.get_center().x + side * (bar.size.x / 2.0 + 3.0), bar.get_center().y), 1.8), BRONZE_METAL)
		_canvas.draw_rect(bar.grow(0.8), OUTLINE)
		_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * enemy.health.hp / enemy.health.max_hp, bar.size.y)), tint)
		_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * enemy.health.hp / enemy.health.max_hp, FINE)), tint.lightened(0.5))
		_canvas.draw_rect(bar.grow(0.8), Color(BRONZE_METAL, 0.8), false, FINE)
		_canvas.draw_colored_polygon(diamond(Vector2(bar.get_center().x, bar.get_center().y), 1.4), BRONZE_LIGHT)
		return


func _text(at: Vector2, text: String, color: Color, align: HorizontalAlignment, width: float) -> void:
	var font := _canvas.get_theme_default_font()
	_canvas.draw_string_outline(font, at, Lang.t(text), align, width, FONT_SIZE, 3, OUTLINE)
	_canvas.draw_string(font, at, Lang.t(text), align, width, FONT_SIZE, color)


static func diamond(centre: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([centre + Vector2(0, -radius), centre + Vector2(radius, 0), centre + Vector2(0, radius), centre + Vector2(-radius, 0)])
