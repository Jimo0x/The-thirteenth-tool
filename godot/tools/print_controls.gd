extends SceneTree
# Prints the README controls table from the same labels the game shows in prompts.

const ROWS := [
	["Se déplacer", [&"move_left", &"move_right"]],
	["Viser haut / forger", [&"move_up"]],
	["Viser bas / s'accroupir, coup plongeant", [&"move_down"]],
	["Sauter (en l'air : double saut)", [&"jump"]],
	["Attaquer", [&"attack"]],
	["Roulade", [&"dash"]],
	["Parade", [&"parry"]],
	["Harpon (relancer : projeter ; avec la Lanterne, s'accrocher aux anneaux de lumière)", [&"harpoon"]],
	["Boire à la gourde (se soigner)", [&"heal"]],
	["Technique spéciale (coûte de la Ferveur)", [&"technique"]],
	["Ouvrir le Livre (armes, Gigans, compétences, techniques, bestiaire, quêtes, mémoire, carte)", [&"book"]],
	["Ouvrir la carte", [&"map"]],
	["Changer d'arme (en plein coup : enchaînement)", [&"swap_weapon"]],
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
