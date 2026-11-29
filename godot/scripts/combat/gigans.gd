class_name Gigans
extends RefCounted
## Charms cast from the bronze of the Veuve. Each costs notches; effects are read where they act.
## A Gigan changes how a rule plays (the plain "+X %" bonuses are the rose's, see Skills).
## Ysolde gets them in this order, one at a time, from altars, felled champions and bosses, and
## settled quests (Arsenal.give_next_gigan).

const ALL := {
	&"corde_longue": {name = "Gigan de la Corde longue", cost = 1, text = "Harpon : +30 % de portée."},
	&"aube_pale": {name = "Gigan de l'Aube pâle", cost = 2, text = "+25 points de vie maximum."},
	&"aimant": {name = "Gigan de l'Aimant", cost = 1, text = "Le Bronze accourt de trois fois plus loin, et les Redites abattues en laissent moitié plus."},
	&"gorgee_vive": {name = "Gigan de la Gorgée vive", cost = 1, text = "Ysolde boit à la gourde deux fois plus vite."},
	&"meche": {name = "Gigan de la Mèche", cost = 2, text = "Tous les coups brûlent."},
	&"riposte": {name = "Gigan de la Riposte", cost = 2, text = "La riposte après une parade triple les dégâts."},
	&"empenne": {name = "Gigan de l'Empenne", cost = 2, text = "Arc : une flèche de plus par tir."},
	&"sang_bronze": {name = "Gigan du Sang de bronze", cost = 2, text = "Chaque Redite vaincue rend 4 PV."},
	&"echo": {name = "Gigan de l'Écho", cost = 2, text = "Délivrer une Redite rend une gorgée à la gourde."},
	&"epine": {name = "Gigan de l'Épine", cost = 2, text = "Qui frappe Ysolde se blesse : 12 dégâts en retour."},
	&"tocsin": {name = "Gigan du Tocsin", cost = 3, text = "Une parade sonne une onde qui étourdit les Redites autour."},
	&"cloche_felee": {name = "Gigan de la Cloche fêlée", cost = 3, text = "Sous 30 % de vie : +40 % de dégâts."},
}


## The Gigan's own word, for its medallion: "Gigan de la Corde longue" -> "Corde longue".
static func short(id: StringName) -> String:
	var name: String = ALL[id].name.trim_prefix("Gigan ")
	for article in ["du ", "de la ", "de l'", "des ", "de "]:
		if name.begins_with(article):
			return name.trim_prefix(article)
	return name
