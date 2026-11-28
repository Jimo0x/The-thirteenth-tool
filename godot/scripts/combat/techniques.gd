class_name Techniques
extends RefCounted
## Special techniques: one is equipped at a time and costs a third of the Ferveur gauge, which
## blows fill. Each is learnt once in the adventure: from the boss named in `boss`, or a scroll.

const COST := 33.0
const FERVOUR_MAX := 99.0
const ALL := {
	&"glas": {name = "Glas", text = "Ysolde frappe le sol comme une cloche : une onde blesse et étourdit tout autour.", where = "La Bête de Cierge", boss = &"hell_beast", color = Color(2.2, 1.7, 0.8)},
	&"gravite": {name = "Puits de gravité", text = "Un astre noir aspire les ennemis proches, puis les écrase.", where = "La Jument de Minuit", boss = &"nightmare", color = Color(1.1, 0.7, 2.2)},
	&"tourbillon": {name = "Chaîne tourbillon", text = "La chaîne du harpon tournoie autour d'Ysolde, fouette et ramène les ennemis vers elle.", where = "Un parchemin caché dans les ruelles", boss = &"", color = Color(1.6, 1.3, 0.8)},
}
