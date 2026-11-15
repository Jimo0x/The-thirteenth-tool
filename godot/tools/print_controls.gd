extends SceneTree
# Prints the README controls table from the same labels the game shows in prompts.

const ROWS := [
	["Se déplacer", [&"move_left", &"move_right"]],
	["Viser haut / interagir, poser la lanterne", [&"move_up"]],
	["Viser bas / se soigner (maintenir, dans le noir)", [&"move_down"]],
	["Sauter (hauteur variable)", [&"jump"]],
	["Attaquer", [&"attack"]],
	["Dash", [&"dash"]],
	["Voler une ombre", [&"steal"]],
	["Pouvoir d'ombre volée", [&"shadow_power"]],
	["Pause", [&"pause"]],
]
const FAMILIES := [
	ControllerGlyphs.Family.KEYBOARD,
	ControllerGlyphs.Family.XBOX,
	ControllerGlyphs.Family.PLAYSTATION,
	ControllerGlyphs.Family.NINTENDO,
	ControllerGlyphs.Family.GENERIC,
]


func _init() -> void:
	print("| Action | Clavier | Xbox | PlayStation (PS4/PS5) | Nintendo | Autre manette |")
	print("| --- | --- | --- | --- | --- | --- |")
	for row in ROWS:
		var cells: Array[String] = [row[0]]
		for family in FAMILIES:
			var labels: Array[String] = []
			for action in row[1]:
				var text := ControllerGlyphs.label(action, family)
				if text not in labels:
					labels.append(text)
			cells.append(" / ".join(labels))
		print("| " + " | ".join(cells) + " |")
	quit()
