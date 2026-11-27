class_name Hud
extends CanvasLayer
## A small bronze reliquary in the top-left corner: a medallion holding the weapon in hand (the
## other one waits in a smaller disc, the level shows as studs round the rim), a slim health
## bar with pointed ends (the part just lost lingers pale, then drains), the Ferveur in three
## segments below it, the gourd and the Bronze; the Fêlure cracks the medallion. A boss's name and bar sit along the bottom.

const MEDALLION := Vector2(17, 17)
const MEDALLION_RADIUS := 11.0
const SPARE := Vector2(31, 31)
const SPARE_RADIUS := 6.0
const BAR_AT := Vector2(31, 11)
## Width per 100 health, and height.
const BAR_SIZE := Vector2(74, 4)
const FERVOUR_AT := Vector2(33, 18)
const BRONZE_METAL := Color("#c9934a")
const BRONZE_DARK := Color("#5a3a1a")
const INK := Color("#e9d9b8")
const BACK_COLOR := Color("#120a0c")
const HEALTH_COLOR := Color("#c41e2a")
const HEALTH_LIGHT := Color("#ff6a5a")
const LOSS_COLOR := Color("#f0b0a0")
const LOSS_DRAIN := 0.6
const COIN_COLOR := Color("#e0a050")
const BOSS_BAR := Vector2(220, 3)
const FONT_SIZE := 11
const OUTLINE := Color("#08070b")
## The Fêlure is drawn as a crack across the medallion, from its lower rim up through the weapon;
## it runs further along this path as the Fêlure grows.
const CRACK := [Vector2(8, 11), Vector2(4, 6), Vector2(6, 2), Vector2(1, -2), Vector2(3, -6), Vector2(-2, -9)]
const CRACK_COLOR := Color(2.0, 1.3, 0.6)

var _shown_loss := 1.0
var _time := 0.0

@onready var _canvas: Control = $Canvas


## A small drawing of a weapon centred on `at`, about 12 px across, for the HUD, the menu, the
## Livre and the stands.
static func draw_weapon(canvas: CanvasItem, weapon: StringName, at: Vector2, color: Color) -> void:
	var bronze := Color(BRONZE_METAL, color.a)
	match weapon:
		&"sword":
			canvas.draw_line(at + Vector2(-3, 3), at + Vector2(5, -5), color, 2.0)
			canvas.draw_line(at + Vector2(-1, -1), at + Vector2(4, -6), color.lightened(0.4), 1.0)
			canvas.draw_line(at + Vector2(-5, 0), at + Vector2(0, 5), bronze, 2.0)
			canvas.draw_line(at + Vector2(-4, 4), at + Vector2(-6, 6), bronze.darkened(0.3), 2.0)
		&"lacot":
			canvas.draw_arc(at + Vector2(-1, 0), 5.0, 0.0, TAU, 14, color, 1.5)
			canvas.draw_arc(at + Vector2(0, 1), 3.0, 0.0, TAU, 10, color.darkened(0.2), 1.0)
			canvas.draw_line(at + Vector2(3, 3), at + Vector2(5, 6), color, 1.5)
			canvas.draw_arc(at + Vector2(6, 6), 1.5, -PI / 2.0, PI, 6, bronze, 1.0)
		&"bow":
			canvas.draw_arc(at + Vector2(-4, 0), 7.0, -1.1, 1.1, 12, bronze, 2.0)
			canvas.draw_line(at + Vector2(-1, -6), at + Vector2(-1, 6), Color(color, color.a * 0.8), 1.0)
			canvas.draw_line(at + Vector2(-3, 0), at + Vector2(5, 0), color, 1.0)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(4, -2), at + Vector2(7, 0), at + Vector2(4, 2)]), color)
		&"axe":
			canvas.draw_line(at + Vector2(-5, 6), at + Vector2(3, -5), bronze.darkened(0.2), 2.0)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(4, -8), at + Vector2(7, -4), at + Vector2(6, 2), at + Vector2(2, -1)]), color)
			canvas.draw_line(at + Vector2(4, -8), at + Vector2(7, -4), color.lightened(0.5), 1.0)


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
	var bar_end := _draw_health(player)
	_draw_fervour(player)
	_draw_flask(player.arsenal, Vector2(bar_end + 7, 7))
	_draw_weapons(player.arsenal)
	_draw_felure(player.arsenal.felure_ratio())
	_draw_bronze(player.arsenal.bronze, Vector2(40, 30))
	_draw_boss()


## The bar runs from behind the medallion and ends in a point; returns where it ends.
func _draw_health(player: Player) -> float:
	var ratio := float(player.health.hp) / player.health.max_hp
	var length := BAR_SIZE.x * player.health.max_hp / 100.0
	var bar := Rect2(BAR_AT, Vector2(length, BAR_SIZE.y))
	var tip := Vector2(bar.end.x + 4, bar.get_center().y)
	var frame := PackedVector2Array([bar.position + Vector2(-2, -2), Vector2(bar.end.x, bar.position.y - 2), tip + Vector2(1, 0), Vector2(bar.end.x, bar.end.y + 2), bar.position + Vector2(-2, bar.size.y + 2)])
	_canvas.draw_colored_polygon(frame, OUTLINE)
	_canvas.draw_polyline(frame + PackedVector2Array([frame[0]]), BRONZE_METAL.darkened(0.15), 1.0)
	_canvas.draw_rect(bar, BACK_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * _shown_loss, bar.size.y)), LOSS_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * ratio, bar.size.y)), HEALTH_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(length * ratio, 1)), HEALTH_LIGHT)
	# Low on blood, the bar's edge beats.
	if ratio <= 0.25:
		_canvas.draw_rect(Rect2(bar.position + Vector2(length * ratio - 1, 0), Vector2(1, bar.size.y)), Color(HEALTH_LIGHT, 0.5 + 0.5 * sin(_time * 8.0)))
	_canvas.draw_line(Vector2(bar.end.x, bar.position.y - 2), tip + Vector2(1, 0), BRONZE_METAL, 1.0)
	return tip.x


func _draw_felure(ratio: float) -> void:
	var left := ratio * (CRACK.size() - 1)
	for i in CRACK.size() - 1:
		if left <= 0.0:
			return
		var from: Vector2 = MEDALLION + CRACK[i]
		var to: Vector2 = from.lerp(MEDALLION + CRACK[i + 1], minf(left, 1.0))
		_canvas.draw_line(from, to, CRACK_COLOR, 1.0)
		left -= 1.0


## Three thin segments under the bar, lit in the technique's colour as they fill.
func _draw_fervour(player: Player) -> void:
	if player.arsenal.technique == &"":
		return
	var tint: Color = Techniques.ALL[player.arsenal.technique].color
	var segment := Vector2(16, 2)
	for i in 3:
		var box := Rect2(FERVOUR_AT + Vector2(i * (segment.x + 3), 0), segment)
		var fill := clampf((player.fervour - i * Techniques.COST) / Techniques.COST, 0.0, 1.0)
		_canvas.draw_rect(box.grow(1.0), OUTLINE)
		_canvas.draw_rect(Rect2(box.position, Vector2(segment.x * fill, segment.y)), tint if fill >= 1.0 else Color(tint.clamp(), 0.5))
		_canvas.draw_colored_polygon(diamond(box.end + Vector2(1.5, -1), 1.5), tint if fill >= 1.0 else BRONZE_DARK)


## The gourd after the bar's point: a little bottle whose liquid shows what is left, a drop per sip.
func _draw_flask(arsenal: Arsenal, at: Vector2) -> void:
	var body := Rect2(at + Vector2(0, 3), Vector2(6, 7))
	_canvas.draw_rect(Rect2(at + Vector2(1, 0), Vector2(4, 3)).grow(1.0), OUTLINE)
	_canvas.draw_rect(body.grow(1.0), OUTLINE)
	_canvas.draw_rect(Rect2(at + Vector2(2, 0), Vector2(2, 3)), BRONZE_METAL)
	_canvas.draw_rect(body, BACK_COLOR)
	var full := float(arsenal.flask_sips) / arsenal.flask_capacity()
	_canvas.draw_rect(Rect2(body.position + Vector2(0, body.size.y * (1.0 - full)), Vector2(body.size.x, body.size.y * full)), Player.DRINK_COLOR * 0.8)
	_canvas.draw_rect(Rect2(body.position, Vector2(1, body.size.y)), Color(INK, 0.3))
	for sip in arsenal.flask_capacity():
		var drop := at + Vector2(11 + sip * 5, 7)
		_canvas.draw_circle(drop, 1.5, Player.DRINK_COLOR if sip < arsenal.flask_sips else Color(INK, 0.18))
		if sip == arsenal.flask_sips and arsenal.flask_hits > 0:
			_canvas.draw_circle(drop, 1.5 * arsenal.flask_hits / Arsenal.FLASK_HITS, Player.DRINK_COLOR * 0.8)  # the sip filling up


## The medallion holds the weapon in hand, its level as studs round the lower rim; the other
## weapon waits small and dim beside it.
func _draw_weapons(arsenal: Arsenal) -> void:
	var held := arsenal.slots[arsenal.active]
	var spare := arsenal.slots[1 - arsenal.active]
	_draw_disc(SPARE, SPARE_RADIUS)
	if spare != Arsenal.NONE:
		_canvas.draw_set_transform(SPARE, 0.0, Vector2.ONE * 0.6)
		draw_weapon(_canvas, spare, Vector2.ZERO, Color(Weapons.level_data(spare, arsenal.level(spare)).color.clamp().darkened(0.3), 0.9))
		_canvas.draw_set_transform(Vector2.ZERO)
	_draw_disc(MEDALLION, MEDALLION_RADIUS)
	var tint: Color = Weapons.level_data(held, arsenal.level(held)).color
	draw_weapon(_canvas, held, MEDALLION, tint)
	for stud in Weapons.MAX_LEVEL:
		var angle := PI * (0.25 + 0.125 * stud)
		var at := MEDALLION + Vector2.from_angle(angle) * (MEDALLION_RADIUS + 0.5)
		_canvas.draw_circle(at, 1.2, tint if stud < arsenal.level(held) else BRONZE_DARK)


func _draw_disc(centre: Vector2, radius: float) -> void:
	_canvas.draw_circle(centre, radius + 2.0, OUTLINE)
	_canvas.draw_circle(centre, radius + 1.0, BRONZE_METAL)
	_canvas.draw_circle(centre, radius, BACK_COLOR)
	_canvas.draw_arc(centre, radius - 1.5, PI * 1.1, PI * 1.6, 8, Color(INK, 0.15), 1.0)  # glint


func _draw_bronze(amount: int, at: Vector2) -> void:
	_canvas.draw_colored_polygon(diamond(at, 3.5), OUTLINE)
	_canvas.draw_colored_polygon(diamond(at, 2.5), COIN_COLOR)
	_text(at + Vector2(5, 3), str(amount), INK, HORIZONTAL_ALIGNMENT_LEFT, -1)


func _draw_boss() -> void:
	var boss := get_tree().get_first_node_in_group(&"boss") as Boss
	# While the intro strikes the name, the HUD does not repeat it.
	if boss == null or boss.is_dead() or get_tree().get_first_node_in_group(&"boss_intro") != null:
		return
	var view := _canvas.size
	var bar := Rect2(Vector2((view.x - BOSS_BAR.x) / 2.0, view.y - 12), BOSS_BAR)
	var name := "%s  ·  %s" % [boss.title(), ["I", "II", "III"][boss.phase - 1]]
	_text(bar.position + Vector2(0, -4), name, INK, HORIZONTAL_ALIGNMENT_CENTER, BOSS_BAR.x)
	var width := _canvas.get_theme_default_font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	for side in [-1.0, 1.0]:  # thin bronze rules either side of the name
		var from := Vector2(view.x / 2.0 + side * (width / 2.0 + 6.0), bar.position.y - 7)
		_canvas.draw_line(from, from + Vector2(side * 30.0, 0), Color(BRONZE_METAL, 0.7), 1.0)
		_canvas.draw_colored_polygon(diamond(from + Vector2(side * 32.0, 0), 1.5), BRONZE_METAL)
	# The bar is an option: by default the fight is read from the boss itself.
	if not Settings.boss_health_bar:
		return
	_canvas.draw_rect(bar.grow(1.0), OUTLINE)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.health.hp / boss.health.max_hp, bar.size.y)), Color("#e07a2a"))
	for third in [1, 2]:
		var x: float = bar.position.x + bar.size.x * third / 3.0
		_canvas.draw_colored_polygon(diamond(Vector2(x, bar.get_center().y), 2.0), BRONZE_METAL)


func _text(at: Vector2, text: String, color: Color, align: HorizontalAlignment, width: float) -> void:
	var font := _canvas.get_theme_default_font()
	_canvas.draw_string_outline(font, at, text, align, width, FONT_SIZE, 3, OUTLINE)
	_canvas.draw_string(font, at, text, align, width, FONT_SIZE, color)


static func diamond(centre: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([centre + Vector2(0, -radius), centre + Vector2(radius, 0), centre + Vector2(0, radius), centre + Vector2(-radius, 0)])
