class_name Gigans
extends RefCounted
## Charms cast from the bronze of the Veuve. Each costs notches; effects are read where they act.
## Ysolde gets them in this order, one at a time, from altars, felled champions and bosses, and
## settled quests (Arsenal.give_next_gigan).

const ALL := {
	&"battant": {name = "Gigan du Battant", cost = 1, text = "Épée : +15 % de dégâts."},
	&"corde_longue": {name = "Gigan de la Corde longue", cost = 1, text = "Harpon : +30 % de portée."},
	&"pelerin": {name = "Gigan du Pèlerin", cost = 1, text = "Course 10 % plus rapide."},
	&"glas_juste": {name = "Gigan du Glas juste", cost = 1, text = "Fenêtre de parade plus large."},
	&"roulade": {name = "Gigan de la Roulade", cost = 1, text = "La roulade revient plus vite."},
	&"aube_pale": {name = "Gigan de l'Aube pâle", cost = 2, text = "+25 points de vie maximum."},
	&"aimant": {name = "Gigan de l'Aimant", cost = 1, text = "Le Bronze accourt de trois fois plus loin."},
	&"meche": {name = "Gigan de la Mèche", cost = 2, text = "Tous les coups brûlent."},
	&"gorgee_vive": {name = "Gigan de la Gorgée vive", cost = 1, text = "Ysolde boit à la gourde deux fois plus vite."},
	&"riposte": {name = "Gigan de la Riposte", cost = 2, text = "La riposte après une parade triple les dégâts."},
	&"chaine": {name = "Gigan de la Chaîne", cost = 1, text = "Un élan de plus en l'air."},
	&"sang_bronze": {name = "Gigan du Sang de bronze", cost = 2, text = "Chaque Redite vaincue rend 4 PV."},
	&"chandelle": {name = "Gigan de la Chandelle", cost = 1, text = "Les Redites abattues laissent moitié plus de Bronze."},
	&"empenne": {name = "Gigan de l'Empenne", cost = 2, text = "Arc : une flèche de plus par tir."},
	&"lune_creuse": {name = "Gigan de la Lune creuse", cost = 2, text = "Chaque coup porté remplit la Ferveur moitié plus vite."},
	&"poing_bronze": {name = "Gigan du Fer de bronze", cost = 1, text = "Hache : +20 % de dégâts."},
	&"pardon": {name = "Gigan du Pardon", cost = 2, text = "Les Redites étourdies le restent deux fois plus longtemps."},
	&"plume": {name = "Gigan de la Plume", cost = 2, text = "Un saut de plus en l'air."},
	&"epine": {name = "Gigan de l'Épine", cost = 2, text = "Qui frappe Ysolde se blesse : 12 dégâts en retour."},
	&"echo": {name = "Gigan de l'Écho", cost = 2, text = "Délivrer une Redite rend une gorgée à la gourde."},
	&"ombre": {name = "Gigan de l'Ombre", cost = 2, text = "La roulade rend invulnérable moitié plus longtemps."},
	&"fonte": {name = "Gigan de la Fonte", cost = 2, text = "Toutes les armes : +10 % de dégâts."},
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
