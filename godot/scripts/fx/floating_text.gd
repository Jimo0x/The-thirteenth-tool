class_name FloatingText
extends Label
## A word that pops above something, rises and fades: "Parade !", "Enchaînement ×2"…

const RISE := 18.0
const LIFETIME := 0.8


static func spawn(parent: Node, at: Vector2, text: String, tint: Color, font_size := 11) -> FloatingText:
	var label := FloatingText.new()
	label.text = Lang.t(text)
	label.modulate = tint
	label.z_index = 20
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.size = Vector2(160, 16)
	label.position = at - Vector2(80, 16)
	label.pivot_offset = Vector2(80, 8)
	label.scale = Vector2(1.4, 1.4)
	parent.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	tween.tween_property(label, "position:y", label.position.y - RISE, LIFETIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, LIFETIME * 0.4).set_delay(LIFETIME * 0.6)
	tween.chain().tween_callback(label.queue_free)
	return label
