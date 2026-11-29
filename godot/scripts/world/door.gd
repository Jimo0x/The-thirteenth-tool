class_name Door
extends RoomExit
## A house's door. Unlike a RoomExit she walks into, it takes Up in front of it: in the street it
## leads inside one of the HOUSES, inside (glyph D) back out to the street. A street door that
## leads nowhere is barred.

## Street room id -> {column of the house (H) -> the interior behind its door}.
const HOUSES := {
	&"ville_01": {10: "res://scenes/interiors/auberge.tscn", 26: "res://scenes/interiors/boutique.tscn", 58: "res://scenes/interiors/eglise.tscn"},
	&"ville_02": {10: "res://scenes/interiors/maison_fondeur.tscn", 28: "res://scenes/interiors/apothicaire.tscn"},
	&"ville_03": {22: "res://scenes/interiors/corps_de_garde.tscn"},
	&"ville_05": {39: "res://scenes/interiors/atelier_fondeur.tscn"},
}
const STREETS_DIR := "res://scenes/rooms/"
const SIZE := Vector2(16, 32)

var _prompt := Label.new()


## The door of the house standing in `cell` of street `room_id` (barred if nobody lives there).
static func of_house(room_id: StringName, cell: Vector2i) -> Door:
	var door := Door.new()
	door.target_room = HOUSES.get(room_id, {}).get(cell.x, "")
	door.target_spawn = &"start"
	return door


## The way out of interior `interior_id`: its street, at the spawn in front of its door.
static func way_out(interior_id: StringName) -> Door:
	var door := Door.new()
	for street: StringName in HOUSES:
		for interior: String in HOUSES[street].values():
			if interior.get_file().get_basename() == interior_id:
				door.target_room = STREETS_DIR + street + ".tscn"
				door.target_spawn = spawn_name(interior)
	if door.target_room == "":
		push_error("Door: no street leads to interior \"%s\". Add it to Door.HOUSES." % interior_id)
	return door


## The street spawn in front of the door to `interior`.
static func spawn_name(interior: String) -> StringName:
	return StringName("door_" + interior.get_file().get_basename())


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = SIZE
	add_child(shape)
	_prompt.text = "Haut : entrer" if target_room != "" else "Haut : frapper"
	if target_room.begins_with(STREETS_DIR):
		_prompt.text = "Haut : sortir"
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-30, -34)
	_prompt.modulate = Color(1.6, 1.3, 0.8)
	_prompt.visible = false
	add_child(_prompt)


## Walking into a door does nothing: it waits for Up.
func _on_body_entered(_body: Node2D) -> void:
	return


func _process(_delta: float) -> void:
	var near := get_overlapping_bodies().any(func(body: Node2D) -> bool: return body is Player and not body.is_dead())
	_prompt.visible = near
	if not near or not Input.is_action_just_pressed(&"move_up") or get_tree().paused:
		return
	if target_room == "":
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "Personne n'ouvre.", Color(0.9, 0.8, 0.7), 10)
		Sound.play(&"punch", 0.1, -12.0)
		return
	Sound.play(&"menu_move", 0.0, -4.0)
	entered.emit(target_room, target_spawn)
