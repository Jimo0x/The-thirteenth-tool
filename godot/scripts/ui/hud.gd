class_name Hud
extends CanvasLayer
## Health as a blood-red bar (the part just lost lingers in pale red, then drains), the two
## weapons in hand with their level, the Bronze, and a boss's health along the bottom.

const MARGIN := Vector2(10, 10)
const BAR_SIZE := Vector2(110, 7)
const FRAME_COLOR := Color("#e9d9b8")
const BACK_COLOR := Color("#1a0d10")
const HEALTH_COLOR := Color("#c41e2a")
const LOSS_COLOR := Color("#f08a7a")
const LOSS_DRAIN := 0.6
const SLOT_SIZE := 18.0
const BRONZE_COLOR := Color("#e0a050")
const BOSS_BAR := Vector2(300, 5)
const FONT_SIZE := 11

var _shown_loss := 1.0

@onready var _canvas: Control = $Canvas


## A small line drawing of a weapon centred on `at`, for the HUD, the menu and the stands.
static func draw_weapon(canvas: CanvasItem, weapon: StringName, at: Vector2, color: Color) -> void:
	match weapon:
		&"sword":
			canvas.draw_line(at + Vector2(-5, 5), at + Vector2(5, -5), color, 2.0)
			canvas.draw_line(at + Vector2(-5, 1), at + Vector2(-1, 5), color, 1.0)
		&"lacot":
			canvas.draw_arc(at, 5.0, 0.6, TAU - 0.2, 12, color, 1.5)
			canvas.draw_arc(at, 2.5, 0.0, TAU * 0.75, 8, color, 1.0)
		&"bow":
			canvas.draw_arc(at + Vector2(-3, 0), 6.0, -1.2, 1.2, 10, color, 1.5)
			canvas.draw_line(at + Vector2(-1, -6), at + Vector2(-1, 6), Color(color, 0.7), 1.0)
		&"gauntlets":
			canvas.draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 7)), color)
			canvas.draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 2)), color.darkened(0.3))


func _ready() -> void:
	_canvas.draw.connect(_draw_hud)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		var ratio := float(player.health.hp) / player.health.max_hp
		_shown_loss = ratio if ratio > _shown_loss else move_toward(_shown_loss, ratio, LOSS_DRAIN * delta)
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var ratio := float(player.health.hp) / player.health.max_hp
	var bar := Rect2(MARGIN, BAR_SIZE * Vector2(player.health.max_hp / 100.0, 1.0))
	_canvas.draw_rect(bar.grow(2.0), FRAME_COLOR)
	_canvas.draw_rect(bar.grow(1.0), BACK_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown_loss, bar.size.y)), LOSS_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), HEALTH_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, 2.0)), HEALTH_COLOR.lightened(0.3))
	_draw_weapons(player.arsenal, MARGIN + Vector2(0, 16))
	_draw_flask(player.arsenal, MARGIN + Vector2(bar.size.x + 10, 0))
	_draw_fervour(player, MARGIN + Vector2(0, 16 + SLOT_SIZE + 6))
	_draw_boss()


## Three notches of Ferveur under the weapons, one per technique; lit in the technique's colour
## once one is ready.
func _draw_fervour(player: Player, at: Vector2) -> void:
	if player.arsenal.technique == &"":
		return
	var tint: Color = Techniques.ALL[player.arsenal.technique].color
	var notch := Vector2(14, 3)
	for i in 3:
		var box := Rect2(at + Vector2(i * (notch.x + 2), 0), notch)
		var fill := clampf((player.fervour - i * Techniques.COST) / Techniques.COST, 0.0, 1.0)
		_canvas.draw_rect(box.grow(1.0), BACK_COLOR)
		_canvas.draw_rect(Rect2(box.position, Vector2(notch.x * fill, notch.y)), tint if fill >= 1.0 else Color(tint, 0.45))


## The gourd beside the health bar: a bottle whose liquid shows what is left, and one pip per
## sip it can hold.
func _draw_flask(arsenal: Arsenal, at: Vector2) -> void:
	var body := Rect2(at + Vector2(0, 3), Vector2(8, 9))
	_canvas.draw_rect(Rect2(at + Vector2(2, 0), Vector2(4, 3)), FRAME_COLOR)
	_canvas.draw_rect(body.grow(1.0), FRAME_COLOR)
	_canvas.draw_rect(body, BACK_COLOR)
	var full := float(arsenal.flask_sips) / arsenal.flask_capacity()
	var liquid := Rect2(body.position + Vector2(0, body.size.y * (1.0 - full)), Vector2(body.size.x, body.size.y * full))
	_canvas.draw_rect(liquid, Player.DRINK_COLOR * 0.8)
	for sip in arsenal.flask_capacity():
		var pip := Rect2(at + Vector2(12 + sip * 5, 5), Vector2(3, 5))
		_canvas.draw_rect(pip, Player.DRINK_COLOR if sip < arsenal.flask_sips else Color(FRAME_COLOR, 0.3))


func _draw_weapons(arsenal: Arsenal, at: Vector2) -> void:
	var font := _canvas.get_theme_default_font()
	for slot in Arsenal.SLOTS:
		var weapon := arsenal.slots[slot]
		var box := Rect2(at + Vector2(slot * (SLOT_SIZE + 6), 0), Vector2.ONE * SLOT_SIZE)
		var drawn := slot == arsenal.active
		_canvas.draw_rect(box.grow(1.0), FRAME_COLOR if drawn else Color(FRAME_COLOR, 0.35))
		_canvas.draw_rect(box, BACK_COLOR)
		var level := arsenal.level(weapon)
		var tint: Color = Weapons.level_data(weapon, level).color
		draw_weapon(_canvas, weapon, box.get_center(), tint if drawn else Color(tint.darkened(0.4), 0.8))
		for pip in level:
			_canvas.draw_rect(Rect2(box.position + Vector2(2 + pip * 3, SLOT_SIZE - 3), Vector2(2, 1)), Color(tint, 1.0))
	var bronze_at := at + Vector2(2 * (SLOT_SIZE + 6) + 2, SLOT_SIZE / 2.0)
	_canvas.draw_colored_polygon(PackedVector2Array([bronze_at + Vector2(0, -4), bronze_at + Vector2(3, 0), bronze_at + Vector2(0, 4), bronze_at + Vector2(-3, 0)]), BRONZE_COLOR)
	_canvas.draw_string(font, bronze_at + Vector2(6, 4), str(arsenal.bronze), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, FRAME_COLOR)


func _draw_boss() -> void:
	var boss := get_tree().get_first_node_in_group(&"boss") as Boss
	# While the intro strikes the name, the HUD does not repeat it.
	if boss == null or boss.is_dead() or get_tree().get_first_node_in_group(&"boss_intro") != null:
		return
	var view := _canvas.size
	var bar := Rect2(Vector2((view.x - BOSS_BAR.x) / 2.0, view.y - 18), BOSS_BAR)
	var font := _canvas.get_theme_default_font()
	var name := "%s  ·  %s" % [boss.title(), ["I", "II", "III"][boss.phase - 1]]
	_canvas.draw_string_outline(font, bar.position + Vector2(0, -4), name, HORIZONTAL_ALIGNMENT_CENTER, BOSS_BAR.x, FONT_SIZE, 3, Color.BLACK)
	_canvas.draw_string(font, bar.position + Vector2(0, -4), name, HORIZONTAL_ALIGNMENT_CENTER, BOSS_BAR.x, FONT_SIZE, FRAME_COLOR)
	# The bar is an option: by default the fight is read from the boss itself.
	if not Settings.boss_health_bar:
		return
	_canvas.draw_rect(bar.grow(1.0), BACK_COLOR)
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * boss.health.hp / boss.health.max_hp, bar.size.y)), Color("#e07a2a"))
	for third in [1, 2]:
		var x: float = bar.position.x + bar.size.x * third / 3.0
		_canvas.draw_line(Vector2(x, bar.position.y - 1), Vector2(x, bar.end.y + 1), FRAME_COLOR, 1.0)
