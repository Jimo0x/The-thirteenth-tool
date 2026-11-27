class_name Weapons
extends RefCounted
## The four weapons and their five levels. A level's `color` and `scale` restyle every effect the
## weapon draws (trails, cords, arrows, impacts); `techs` lists the techniques unlocked so far.

const MAX_LEVEL := 5
## Bronze to reach levels 2..5.
const UPGRADE_COST := [0, 60, 140, 260, 420]

const ALL := {
	&"sword": {
		name = "Épée",
		## Ysolde's level (1 + bosses down) from which its stand gives it up.
		unlock = 1,
		blurb = "Combo de trois coups. Le dernier bondit.",
		levels = [
			{title = "Épée d'acier", damage = 10, color = Color(1.35, 1.55, 1.85), scale = 1.0, techs = []},
			{title = "Lame d'argent", damage = 13, color = Color(1.2, 1.5, 2.0), scale = 1.1, techs = []},
			{title = "Lame de l'Aube", damage = 15, color = Color(2.2, 1.8, 0.9), scale = 1.15, techs = [&"air_blade"]},
			{title = "Lame Ardente", damage = 18, color = Color(2.4, 0.9, 0.35), scale = 1.25, techs = [&"air_blade", &"burn"]},
			{title = "Glas", damage = 22, color = Color(0.7, 2.0, 2.4), scale = 1.35, techs = [&"air_blade", &"burn", &"toll_wave"]},
		],
	},
	&"lacot": {
		name = "Lacot",
		## Ysolde's level (1 + bosses down) from which its stand gives it up.
		unlock = 1,
		blurb = "Corde-fouet de sonneuse. Saisit les Redites ; attaque à nouveau pour les projeter.",
		levels = [
			{title = "Lacot de chanvre", damage = 7, color = Color(1.8, 1.3, 0.75), scale = 1.0, reach = 96.0, techs = [&"grapple", &"grab"]},
			{title = "Lacot ferré", damage = 9, color = Color(1.3, 1.4, 1.5), scale = 1.1, reach = 112.0, techs = [&"grapple", &"grab"]},
			{title = "Lacot traqueur", damage = 10, color = Color(1.6, 1.3, 2.0), scale = 1.15, reach = 120.0, techs = [&"grapple", &"grab", &"pull"]},
			{title = "Lacot jumeau", damage = 12, color = Color(2.0, 1.2, 1.6), scale = 1.2, reach = 128.0, techs = [&"grapple", &"grab", &"pull", &"double_lash"]},
			{title = "Lacot de bronze", damage = 14, color = Color(2.4, 1.6, 0.6), scale = 1.3, reach = 136.0, techs = [&"grapple", &"grab", &"pull", &"double_lash", &"stun"]},
		],
	},
	&"bow": {
		name = "Arc",
		## Ysolde's level (1 + bosses down) from which its stand gives it up.
		unlock = 2,
		blurb = "Tire à distance. Maintenir pour une flèche chargée qui perce.",
		levels = [
			{title = "Arc de frêne elfique", damage = 8, color = Color(1.35, 1.9, 1.45), scale = 1.0, techs = []},
			{title = "Arc de chasse", damage = 11, color = Color(1.3, 1.6, 1.2), scale = 1.05, techs = []},
			{title = "Arc en éventail", damage = 12, color = Color(1.2, 1.5, 2.1), scale = 1.1, techs = [&"spread"]},
			{title = "Arc des braises", damage = 14, color = Color(2.4, 1.0, 0.4), scale = 1.15, techs = [&"spread", &"burn"]},
			{title = "Arc du Tocsin", damage = 16, color = Color(2.2, 2.0, 0.8), scale = 1.2, techs = [&"spread", &"burn", &"blast"]},
		],
	},
	&"axe": {
		name = "Hache",
		## Ysolde's level (1 + bosses down) from which its stand gives it up.
		unlock = 3,
		blurb = "Lente et lourde. Une taille, puis un coup vertical qui brise les gardes.",
		levels = [
			{title = "Hache de bûcheron", damage = 12, color = Color(1.7, 1.3, 0.85), scale = 1.0, techs = [&"guard_break"]},
			{title = "Hache d'armes", damage = 15, color = Color(1.45, 1.6, 1.85), scale = 1.05, techs = [&"guard_break", &"slam"]},
			{title = "Hache de fonte", damage = 18, color = Color(1.9, 1.25, 0.7), scale = 1.1, techs = [&"guard_break", &"slam", &"gravity"]},
			{title = "Hache d'orage", damage = 21, color = Color(1.0, 1.7, 2.6), scale = 1.15, techs = [&"guard_break", &"slam", &"gravity", &"chain"]},
			{title = "Hache du Beffroi", damage = 25, color = Color(2.5, 1.8, 0.7), scale = 1.25, techs = [&"guard_break", &"slam", &"gravity", &"chain", &"quake"]},
		],
	},

}


## What each tech is called in the Livre.
const TECH_NAMES := {
	&"air_blade": "Lame d'air", &"burn": "Brûlure", &"toll_wave": "Onde du glas",
	&"grapple": "Grappin", &"grab": "Saisie et projection", &"pull": "Traction", &"double_lash": "Double fouet", &"stun": "Étourdir",
	&"spread": "Éventail", &"blast": "Flèche explosive",
	&"guard_break": "Brise-garde", &"slam": "Écrasement", &"gravity": "Gravité", &"chain": "Arc d'orage", &"quake": "Séisme",
}


static func level_data(weapon: StringName, level: int) -> Dictionary:
	return ALL[weapon].levels[clampi(level, 1, MAX_LEVEL) - 1]


static func has_tech(weapon: StringName, level: int, tech: StringName) -> bool:
	return tech in level_data(weapon, level).techs
