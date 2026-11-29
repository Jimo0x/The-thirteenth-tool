class_name Bestiary
extends RefCounted
## The Redites Ysolde has faced, as the Livre lists them: a name, what they were, how they fight.

const ALL := {
	&"hound": {name = "Chien de ronde", lore = "Le chien du guet. Il fait encore sa ronde, chaque nuit, le long des douves.", tip = "Il s'accroupit avant de charger : roule au travers ou pare.", sprite = "res://assets/gothicvania/hound/idle.png", frames = 6},
	&"ghost": {name = "Spectre", lore = "Une veuve qui attend sur le rempart un mari qui ne rentre pas.", tip = "Il traverse les murs. Frappe-le quand il se dévoile.", sprite = "res://assets/gothicvania/ghost/idle.png", frames = 7},
	&"fire_skull": {name = "Crâne de feu", lore = "Ce qui reste des sonneurs avant Ysolde, brûlés par leur propre cierge.", tip = "Il crache des braises : l'arc le règle de loin.", sprite = "res://assets/gothicvania/fire_skull/fly.png", frames = 8},
	&"wolf": {name = "Loup pâle", lore = "Descendu des montagnes la première nuit. Il n'a jamais retrouvé le chemin.", tip = "Il se tasse, puis bondit : esquive sous lui.", sprite = "res://assets/gothicvania/wolf/run.png", frames = 7},
	&"skeleton": {name = "Enterré", lore = "Un mort du cimetière des douves que la terre ne garde plus. Il remonte chaque nuit, chaque nuit un peu moins.", tip = "Sous la terre, rien ne le touche. Attends qu'il se lève, il est lent.", sprite = "res://assets/gothicvania/skeleton/walk.png", frames = 8},
	&"burning_ghoul": {name = "Goule ardente", lore = "Un paroissien resté dans la chapelle quand elle a brûlé. Il brûle encore, et il court toujours vers la sortie.", tip = "Plus il court, plus il va vite. Un coup lui coupe l'élan.", sprite = "res://assets/gothicvania/burning_ghoul/walk.png", frames = 8},
	&"spider": {name = "Araignée du saule", lore = "Elle tisse dans le saule du ponton. Elle a vu Aubin glisser, et n'a rien pu faire.", tip = "Elle tombe quand tu passes dessous : lève les yeux.", sprite = "res://assets/gothicvania/spider/walk.png", frames = 4},
	&"hell_beast": {name = "La Bête de Cierge", lore = "Le sacristain qui laissa brûler la chapelle et garda la flamme trois cents nuits.", tip = "Feu soufflé, colonnes de flammes : ne reste pas où il regarde.", sprite = "res://assets/gothicvania/hell_beast/idle.png", frames = 6},
	&"chantre": {name = "Chantre", lore = "Il chantait la messe de neuf heures quand la chapelle a brûlé. Il chante encore, et ses notes prennent feu.", tip = "Ses boules de feu passent par-dessus les murets. Approche vite : il disparaît, mais il ne se défend pas.", sprite = "res://assets/gothicvania/wizard/idle.png", frames = 5},
	&"angel": {name = "L'Ange du Vitrail", lore = "Elle veillait sur la corde de la cloche depuis le vitrail et frappait les heures. Depuis la nuit d'Aubin, elle compte les coups pour que la nuit ne finisse pas.", tip = "La lumière monte là où tu te tiens : ne reste pas sur la marque d'or.", sprite = "res://assets/gothicvania/angel/idle.png", frames = 8},
	&"cocher": {name = "Le Cocher", lore = "Il menait le corbillard la nuit où Aubin s'est noyé. Il est arrivé trop tard, et revient chaque nuit, trop tard encore.", tip = "Sa tête s'embrase avant le souffle : passe derrière lui. Quand il monte, il va plonger là où tu es.", sprite = "res://assets/gothicvania/cocher/idle.png", frames = 6},
	&"prieur": {name = "Le Prieur Ailé", lore = "Bertrand Fondeur, le père d'Ysolde. Il a coulé la Veuve avec le Clou volé à la chapelle, et garde la cloche de sa fille depuis trois cents nuits.", tip = "Il lève la main avant de verser le bronze : avance sous lui. Aux douze coups, compte, et cours à l'opposé de la coulée.", sprite = "res://assets/gothicvania/cocher/idle.png", frames = 6},
	&"bailli": {name = "Le Bailli", lore = "Le juge de la ville. La nuit d'Aubin, il a fait fermer les portes. Sa tête brûle dans sa salle ; son corps tient encore audience.", tip = "Le boulet tourne avant de tomber : recule. Quand l'astre noir s'ouvre, cours contre lui.", sprite = "res://assets/bailli/idle.png", frames = 4},
	&"nightmare": {name = "La Jument de Minuit", lore = "La jument du corbillard. Elle ramène Aubin du marais, chaque nuit.", tip = "Elle se cabre puis galope jusqu'au mur : frappe-la quand elle s'y assomme.", sprite = "res://assets/gothicvania/nightmare/idle.png", frames = 4},
}


## The first frame of an enemy's strip, for its portrait in the Livre.
static func portrait(id: StringName) -> AtlasTexture:
	var data: Dictionary = ALL[id]
	var strip: Texture2D = load(data.sprite)
	var frame := AtlasTexture.new()
	frame.atlas = strip
	frame.region = Rect2(0, 0, strip.get_width() / data.frames, strip.get_height())
	return frame
