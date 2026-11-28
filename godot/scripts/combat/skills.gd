class_name Skills
extends RefCounted
## Ysolde's skills, laid out in the Livre as a rose window: six petals, each a branch of seven.
## Along a petal: a first skill, a second, then a fork (two skills, each needing the second), a
## capstone that needs either side of the fork, and at the rim a last fork past the capstone.
## Bought with Cire; the effects are read where they act, like the Gigans.

const BRANCHES := [
	{name = "Corps", color = Color("#a3202a"), text = "La vie, la gourde, le souffle qui reste."},
	{name = "Lame", color = Color("#b07a10"), text = "Le fil des armes et le poids des coups."},
	{name = "Esprit", color = Color("#3a3aa0"), text = "La Ferveur et les techniques."},
	{name = "Garde", color = Color("#2f7a52"), text = "La parade, la roulade, la peau."},
	{name = "Pas", color = Color("#3d7fa8"), text = "Courir, sauter, s'élancer dans le vide."},
	{name = "Miséricorde", color = Color("#a8803a"), text = "Délivrer les Redites plutôt que les abattre."},
]
## Tiers along a petal; the forks are tiers 2 and 4, left and right.
const TIERS := 5

const ALL := {
	&"vitalite": {name = "Vitalité", text = "+15 points de vie maximum.", cost = 1, branch = 0, tier = 0, side = 0, needs = []},
	&"gorgee": {name = "Gorgée généreuse", text = "Une gorgée de la gourde rend 55 % de la vie au lieu de 40 %.", cost = 1, branch = 0, tier = 1, side = 0, needs = [&"vitalite"]},
	&"vitalite_2": {name = "Sang de fondeur", text = "+20 points de vie maximum.", cost = 2, branch = 0, tier = 2, side = -1, needs = [&"gorgee"]},
	&"gourde_large": {name = "Gourde de pèlerin", text = "La gourde tient une gorgée de plus.", cost = 2, branch = 0, tier = 2, side = 1, needs = [&"gorgee"]},
	&"sursaut": {name = "Dernier souffle", text = "Une fois entre deux Cierges, un coup mortel la laisse à 1 point de vie.", cost = 3, branch = 0, tier = 3, side = 0, needs = [&"vitalite_2", &"gourde_large"]},
	&"coeur_cloche": {name = "Cœur de cloche", text = "+25 points de vie maximum.", cost = 3, branch = 0, tier = 4, side = -1, needs = [&"sursaut"]},
	&"source_vive": {name = "Source vive", text = "Une gorgée rend 70 % de la vie.", cost = 3, branch = 0, tier = 4, side = 1, needs = [&"sursaut"]},

	&"tranchant": {name = "Fil d'acier", text = "Les armes frappent 10 % plus fort.", cost = 1, branch = 1, tier = 0, side = 0, needs = []},
	&"enchainement": {name = "Fil rouge", text = "Chaque maillon d'Enchaînement (changer d'arme entre deux coups) ajoute 25 % au lieu de 15 %.", cost = 1, branch = 1, tier = 1, side = 0, needs = [&"tranchant"]},
	&"pointe": {name = "Pointe d'or", text = "Le bout de l'arme frappe 70 % plus fort au lieu de 40 %.", cost = 2, branch = 1, tier = 2, side = -1, needs = [&"enchainement"]},
	&"main_lourde": {name = "Main lourde", text = "Une Redite étourdie prend 30 % de dégâts en plus.", cost = 2, branch = 1, tier = 2, side = 1, needs = [&"enchainement"]},
	&"bourreau": {name = "Fléau des géants", text = "Les boss prennent 20 % de dégâts en plus.", cost = 3, branch = 1, tier = 3, side = 0, needs = [&"pointe", &"main_lourde"]},
	&"lame_sainte": {name = "Lame consacrée", text = "Les armes frappent encore 15 % plus fort.", cost = 3, branch = 1, tier = 4, side = -1, needs = [&"bourreau"]},
	&"coup_de_grace": {name = "Coup de grâce", text = "Une Redite sous le quart de sa vie prend 30 % de dégâts en plus.", cost = 3, branch = 1, tier = 4, side = 1, needs = [&"bourreau"]},

	&"ferveur": {name = "Ferveur", text = "Chaque coup porté remplit la jauge de Ferveur moitié plus vite.", cost = 1, branch = 2, tier = 0, side = 0, needs = []},
	&"recueillement": {name = "Recueillement", text = "La Ferveur monte d'elle-même, lentement, hors des combats.", cost = 1, branch = 2, tier = 1, side = 0, needs = [&"ferveur"]},
	&"maitrise": {name = "Maîtrise", text = "Les techniques frappent 40 % plus fort.", cost = 2, branch = 2, tier = 2, side = -1, needs = [&"recueillement"]},
	&"souffle_court": {name = "Souffle court", text = "Une technique coûte un quart de Ferveur en moins.", cost = 2, branch = 2, tier = 2, side = 1, needs = [&"recueillement"]},
	&"extase": {name = "Extase", text = "Tant que la Ferveur est pleine, les coups portent 25 % plus fort.", cost = 3, branch = 2, tier = 3, side = 0, needs = [&"maitrise", &"souffle_court"]},
	&"ardeur": {name = "Ardeur", text = "La Ferveur monte encore 30 % plus vite à chaque coup.", cost = 3, branch = 2, tier = 4, side = -1, needs = [&"extase"]},
	&"illumination": {name = "Illumination", text = "Les techniques frappent encore 30 % plus fort.", cost = 3, branch = 2, tier = 4, side = 1, needs = [&"extase"]},

	&"garde": {name = "Garde haute", text = "La fenêtre de parade est 40 % plus large.", cost = 1, branch = 3, tier = 0, side = 0, needs = []},
	&"esquive": {name = "Pas de l'ombre", text = "La roulade rend invulnérable moitié plus longtemps.", cost = 1, branch = 3, tier = 1, side = 0, needs = [&"garde"]},
	&"riposte_vive": {name = "Riposte vive", text = "Une parade réussie remplit un tiers de la Ferveur.", cost = 2, branch = 3, tier = 2, side = -1, needs = [&"esquive"]},
	&"peau_bronze": {name = "Peau de bronze", text = "Les coups reçus font 15 % de dégâts en moins.", cost = 2, branch = 3, tier = 2, side = 1, needs = [&"esquive"]},
	&"parade_benie": {name = "Parade bénie", text = "Une parade réussie rend 8 points de vie.", cost = 3, branch = 3, tier = 3, side = 0, needs = [&"riposte_vive", &"peau_bronze"]},
	&"rempart": {name = "Rempart", text = "Les coups reçus font encore 15 % de dégâts en moins.", cost = 3, branch = 3, tier = 4, side = -1, needs = [&"parade_benie"]},
	&"contre": {name = "Contre-coup", text = "Une parade étourdit deux fois plus longtemps.", cost = 3, branch = 3, tier = 4, side = 1, needs = [&"parade_benie"]},

	&"pas_leger": {name = "Pas léger", text = "Ysolde court 8 % plus vite.", cost = 1, branch = 4, tier = 0, side = 0, needs = []},
	&"roulade_vive": {name = "Roulade vive", text = "La roulade revient 30 % plus vite.", cost = 1, branch = 4, tier = 1, side = 0, needs = [&"pas_leger"]},
	&"envol": {name = "Second envol", text = "Un saut de plus en l'air.", cost = 2, branch = 4, tier = 2, side = -1, needs = [&"roulade_vive"]},
	&"elan": {name = "Élan du vent", text = "Deux élans en l'air avant de toucher le sol.", cost = 2, branch = 4, tier = 2, side = 1, needs = [&"roulade_vive"]},
	&"danse": {name = "Danse des cloches", text = "Esquiver un coup au dernier instant fige le temps et rend un tiers de Ferveur.", cost = 3, branch = 4, tier = 3, side = 0, needs = [&"envol", &"elan"]},
	&"vent_arriere": {name = "Vent arrière", text = "Ysolde court encore 8 % plus vite.", cost = 3, branch = 4, tier = 4, side = -1, needs = [&"danse"]},
	&"pied_sur": {name = "Pied sûr", text = "La roulade revient encore 30 % plus vite.", cost = 3, branch = 4, tier = 4, side = 1, needs = [&"danse"]},

	&"cantique": {name = "Cantique", text = "Les Redites restent étourdies moitié plus longtemps : le temps de les délivrer.", cost = 1, branch = 5, tier = 0, side = 0, needs = []},
	&"main_tendue": {name = "Main tendue", text = "Délivrer une Redite rend 6 points de vie.", cost = 1, branch = 5, tier = 1, side = 0, needs = [&"cantique"]},
	&"offrande": {name = "Offrande", text = "Une Redite délivrée laisse son Bronze, comme une abattue.", cost = 2, branch = 5, tier = 2, side = -1, needs = [&"main_tendue"]},
	&"absolution": {name = "Absolution", text = "Délivrer referme la Fêlure deux fois plus.", cost = 2, branch = 5, tier = 2, side = 1, needs = [&"main_tendue"]},
	&"vepres": {name = "Vêpres", text = "Délivrer sonne une onde de lumière qui étourdit les Redites autour.", cost = 3, branch = 5, tier = 3, side = 0, needs = [&"offrande", &"absolution"]},
	&"grace": {name = "Grâce", text = "Délivrer une Redite rend 12 points de vie au lieu de 6.", cost = 3, branch = 5, tier = 4, side = -1, needs = [&"vepres"]},
	&"litanie": {name = "Litanie", text = "Les Redites étourdies le restent encore moitié plus longtemps.", cost = 3, branch = 5, tier = 4, side = 1, needs = [&"vepres"]},
}


## The skills of a branch, from the centre of the rose outwards (the fork left then right).
static func in_branch(branch: int) -> Array:
	var ids := ALL.keys().filter(func(id: StringName) -> bool: return ALL[id].branch == branch)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		return ALL[a].tier * 3 + ALL[a].side < ALL[b].tier * 3 + ALL[b].side)
	return ids


## Total Cire the whole rose costs.
static func total_cost() -> int:
	return ALL.values().reduce(func(sum: int, skill: Dictionary) -> int: return sum + skill.cost, 0)
