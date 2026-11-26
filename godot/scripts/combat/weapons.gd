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
		blurb = "Combo de trois coups. Le dernier bondit.",
		levels = [
			{title = "Épée d'acier", damage = 10, color = Color(1.6, 1.6, 1.55), scale = 1.0, techs = []},
			{title = "Lame d'argent", damage = 13, color = Color(1.2, 1.5, 2.0), scale = 1.1, techs = []},
			{title = "Lame de l'Aube", damage = 15, color = Color(2.2, 1.8, 0.9), scale = 1.15, techs = [&"air_blade"]},
			{title = "Lame Ardente", damage = 18, color = Color(2.4, 0.9, 0.35), scale = 1.25, techs = [&"air_blade", &"burn"]},
			{title = "Glas", damage = 22, color = Color(0.7, 2.0, 2.4), scale = 1.35, techs = [&"air_blade", &"burn", &"toll_wave"]},
		],
	},
	&"lacot": {
		name = "Lacot",
		blurb = "Corde-fouet de sonneuse. Longue portée ; s'accroche aux anneaux.",
		levels = [
			{title = "Lacot de chanvre", damage = 7, color = Color(1.3, 1.1, 0.8), scale = 1.0, reach = 96.0, techs = [&"grapple"]},
			{title = "Lacot ferré", damage = 9, color = Color(1.3, 1.4, 1.5), scale = 1.1, reach = 112.0, techs = [&"grapple"]},
			{title = "Lacot traqueur", damage = 10, color = Color(1.6, 1.3, 2.0), scale = 1.15, reach = 120.0, techs = [&"grapple", &"pull"]},
			{title = "Lacot jumeau", damage = 12, color = Color(2.0, 1.2, 1.6), scale = 1.2, reach = 128.0, techs = [&"grapple", &"pull", &"double_lash"]},
			{title = "Lacot de bronze", damage = 14, color = Color(2.4, 1.6, 0.6), scale = 1.3, reach = 136.0, techs = [&"grapple", &"pull", &"double_lash", &"stun"]},
		],
	},
	&"bow": {
		name = "Arc",
		blurb = "Tire à distance. Maintenir pour une flèche chargée qui perce.",
		levels = [
			{title = "Arc de frêne", damage = 8, color = Color(1.4, 1.3, 1.1), scale = 1.0, techs = []},
			{title = "Arc de chasse", damage = 11, color = Color(1.3, 1.6, 1.2), scale = 1.05, techs = []},
			{title = "Arc en éventail", damage = 12, color = Color(1.2, 1.5, 2.1), scale = 1.1, techs = [&"spread"]},
			{title = "Arc des braises", damage = 14, color = Color(2.4, 1.0, 0.4), scale = 1.15, techs = [&"spread", &"burn"]},
			{title = "Arc du Tocsin", damage = 16, color = Color(2.2, 2.0, 0.8), scale = 1.2, techs = [&"spread", &"burn", &"blast"]},
		],
	},
	&"gauntlets": {
		name = "Gantelets",
		blurb = "Quatre coups très rapides, à bout portant.",
		levels = [
			{title = "Gantelets de cuir", damage = 6, color = Color(1.5, 1.2, 0.9), scale = 1.0, techs = []},
			{title = "Gantelets cloutés", damage = 7, color = Color(1.5, 1.5, 1.6), scale = 1.05, techs = [&"fast"]},
			{title = "Poings de fonte", damage = 8, color = Color(1.9, 1.3, 0.7), scale = 1.1, techs = [&"fast", &"uppercut"]},
			{title = "Poings d'orage", damage = 10, color = Color(1.0, 1.7, 2.6), scale = 1.15, techs = [&"fast", &"uppercut", &"chain"]},
			{title = "Poings du Beffroi", damage = 12, color = Color(2.5, 1.8, 0.7), scale = 1.25, techs = [&"fast", &"uppercut", &"chain", &"slam"]},
		],
	},
}


static func level_data(weapon: StringName, level: int) -> Dictionary:
	return ALL[weapon].levels[clampi(level, 1, MAX_LEVEL) - 1]


static func has_tech(weapon: StringName, level: int, tech: StringName) -> bool:
	return tech in level_data(weapon, level).techs
