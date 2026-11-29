class_name Pickup
extends Node2D
## Something found off the beaten path, taken once for good: a Larme de cierge (one sip more in
## the gourd), a drop of Cire (buys skills), a Cœur de bronze (more life) or a scroll that teaches
## a technique.

const PICKUP_RANGE := 14.0
const LOOKS := {
	&"tear": {color = Color(1.5, 1.7, 1.0), text = "Larme de cierge : la gourde s'agrandit"},
	&"cire": {color = Color(2.0, 1.6, 0.9), text = "Cire votive : une compétence de plus à apprendre"},
	&"coeur": {color = Color(2.2, 1.0, 0.7), text = "Cœur de bronze : +%d de vie" % Arsenal.HEART_HP},
	&"tourbillon": {color = Color(1.6, 1.3, 0.8), text = "Technique apprise : Chaîne tourbillon (Livre)"},
	&"echarpe": {color = Color(2.0, 0.6, 0.5), text = "L'écharpe d'Aubin, rouge sous la vase"},
	&"battant": {color = Color(1.8, 1.4, 0.7), text = "Un battant de cloche, en bronze"},
	&"masque": {color = Color(2.0, 1.2, 1.8), text = "Un masque de funambule, peint à la main"},
}

## &"tear", &"cire" or a technique id.
var kind := &"tear"
## "kind:room_id:x:y", set by Room.
var id := ""
var _time := randf() * TAU


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and id in player.arsenal.found:
		queue_free()
		return
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.3
	glow.color = LOOKS[kind].color / 2.0
	glow.energy = 0.8
	add_child(glow)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.is_dead() or player.global_position.distance_to(global_position) > PICKUP_RANGE:
		return
	player.arsenal.collect(id)
	var color: Color = LOOKS[kind].color
	ImpactFx.spawn(get_parent(), global_position, color, 26.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -18), LOOKS[kind].text, color)
	GameFeel.hit_stop(0.08)
	Sound.play(&"gigan")
	queue_free()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.2) * 2.0 - 2.0)
	var color: Color = LOOKS[kind].color
	match kind:
		&"tear":
			draw_colored_polygon(PackedVector2Array([bob + Vector2(0, -6), bob + Vector2(3, 0), bob + Vector2(0, 3), bob + Vector2(-3, 0)]), Color(color, 0.85))
		&"cire":
			draw_rect(Rect2(bob + Vector2(-3, -4), Vector2(6, 7)), Color(color, 0.85))
			draw_circle(bob + Vector2(0, -6), 1.5, Color(2.4, 1.4, 0.5))
		&"coeur":
			draw_circle(bob + Vector2(-2, -3), 2.5, Color(color, 0.9))
			draw_circle(bob + Vector2(2, -3), 2.5, Color(color, 0.9))
			draw_colored_polygon(PackedVector2Array([bob + Vector2(-4.5, -2), bob + Vector2(4.5, -2), bob + Vector2(0, 4)]), Color(color, 0.9))
		&"echarpe":
			draw_polyline(PackedVector2Array([bob + Vector2(-5, -4), bob + Vector2(-1, -1), bob + Vector2(3, -3), bob + Vector2(5, 3)]), Color(color, 0.9), 2.0)
		&"battant":
			draw_line(bob + Vector2(0, -5), bob + Vector2(0, 1), Color(color, 0.9), 1.5)
			draw_circle(bob + Vector2(0, 2), 2.5, Color(color, 0.9))
		&"masque":
			draw_colored_polygon(PackedVector2Array([bob + Vector2(-5, -4), bob + Vector2(5, -4), bob + Vector2(4, 1), bob + Vector2(0, 3), bob + Vector2(-4, 1)]), Color(color, 0.9))
			draw_circle(bob + Vector2(-2, -2), 1.0, Color.BLACK)
			draw_circle(bob + Vector2(2, -2), 1.0, Color.BLACK)
		_:
			draw_rect(Rect2(bob + Vector2(-5, -4), Vector2(10, 7)), Color(color, 0.85))
			draw_line(bob + Vector2(-6, -4), bob + Vector2(-6, 3), color.lightened(0.4), 2.0)
			draw_line(bob + Vector2(6, -4), bob + Vector2(6, 3), color.lightened(0.4), 2.0)
	draw_circle(bob + Vector2(-1, -1), 1.0, Color(2.0, 2.0, 1.8))
