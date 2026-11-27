class_name Skills
extends RefCounted
## Ysolde's skill tree, bought with Cire (one or two drops each). Three branches; a skill needs
## the one above it. Effects are read where they act, like the Gigans.

const ALL := {
	&"vitalite": {name = "Vitalité", text = "+15 points de vie maximum.", cost = 1, branch = 0, tier = 0, needs = &""},
	&"gorgee": {name = "Gorgée généreuse", text = "Une gorgée de la gourde rend 55 % de la vie au lieu de 40 %.", cost = 1, branch = 0, tier = 1, needs = &"vitalite"},
	&"vitalite_2": {name = "Cœur de bronze", text = "+20 points de vie maximum.", cost = 2, branch = 0, tier = 2, needs = &"gorgee"},
	&"ferveur": {name = "Ferveur", text = "Chaque coup porté remplit la jauge de Ferveur moitié plus vite.", cost = 1, branch = 1, tier = 0, needs = &""},
	&"recueillement": {name = "Recueillement", text = "La Ferveur monte d'elle-même, lentement, hors des combats.", cost = 1, branch = 1, tier = 1, needs = &"ferveur"},
	&"maitrise": {name = "Maîtrise", text = "Les techniques frappent 40 % plus fort.", cost = 2, branch = 1, tier = 2, needs = &"recueillement"},
	&"garde": {name = "Garde haute", text = "La fenêtre de parade est 40 % plus large.", cost = 1, branch = 2, tier = 0, needs = &""},
	&"esquive": {name = "Pas de l'ombre", text = "La roulade rend invulnérable moitié plus longtemps.", cost = 1, branch = 2, tier = 1, needs = &"garde"},
	&"riposte_vive": {name = "Riposte vive", text = "Une parade réussie remplit un tiers de la Ferveur.", cost = 2, branch = 2, tier = 2, needs = &"esquive"},
}
const BRANCHES := ["Corps", "Esprit", "Garde"]


static func in_branch(branch: int) -> Array:
	var ids := ALL.keys().filter(func(id: StringName) -> bool: return ALL[id].branch == branch)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return ALL[a].tier < ALL[b].tier)
	return ids
