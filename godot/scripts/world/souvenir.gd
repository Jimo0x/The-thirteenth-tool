class_name Souvenir
extends Node2D
## A Souvenir: a pale light where something happened the night Aubin drowned. Up beside it and
## Ysolde remembers (the words show in the SpeechBox). The first reading is kept in the save; the
## light dims after, but can be read again. What each one holds is set by its room (TEXTS), since
## the layout glyph `e` only says where.

const RANGE := 22.0
const COLOR := Color(1.3, 1.5, 2.0)
const TEXTS := {
	&"catacombes": "Une niche vide sous l'autel, et dans la poussière la forme d'un clou. Le Clou de Vesprée dormait ici depuis des siècles. Ton père l'a emporté une nuit de fonte ; le Père Anselme a fait semblant de dormir.",
	&"chateau_01": "Le registre du Bailli, ouvert à ce soir-là : « Portes closes à la nuit. Nul ne sort, nul n'entre. » La signature est nette. Aubin était encore dehors.",
	&"ville_03": "L'écurie du croque-mort, verrou tiré. La Jument de Minuit a hurlé derrière la porte toute la nuit ; personne n'a ouvert, à cause de l'ordre. Le corbillard est parti trop tard.",
	&"douves_02": "Le lavoir d'Héloïse. Aubin est passé ici en courant, sans lanterne. Il ne descendait pas au marais : il prenait le raccourci du beffroi. C'est toi qu'il cherchait.",
	&"crypte_02": "Les cierges de la chapelle, fondus en flaques. Le sacristain les a laissés brûler pour courir aux cris du marais, et la chapelle a flambé derrière lui. Sa honte l'a changé en Bête de Cierge.",
	&"nef_01": "Dans le vitrail, un Ange tient un sablier. Le Père Anselme disait qu'il compte les coups de chaque nuit. Il compte depuis le soir où tu as sonné, et n'a jamais dépassé douze.",
	&"maison_fondeur": "Deux bols sur la table, un seul lavé. Le lit d'Aubin n'a jamais été défait. Tu lui avais promis de rentrer avant la nuit.",
	&"atelier_fondeur": "Le moule de la Veuve, fendu en deux. Ton père y a versé le bronze du Clou volé à la chapelle. Il disait qu'une cloche assez forte ramènerait les égarés.",
	&"marais_01": "La lanterne du Cocher passait ici chaque soir, au ras de l'eau. Ce soir-là, il est arrivé trop tard. Il arrive toujours trop tard. Toi aussi.",
	&"nef_03": "Derrière la rosace, l'escalier du beffroi. La porte est scellée de cire noire. Ce soir-là, tu l'as montée en courant. Tu ne l'as jamais redescendue.",
	&"beffroi_01": "L'escalier. Tes mains se souviennent de la corde avant toi : rêche, mouillée, tiède. Ton père criait d'en bas. Tu as tiré quand même, une fois de trop.",
	&"rive_01": "Un débarcadère que personne n'a construit. Sur l'affiche clouée au poteau : « Ce soir, la Nuit d'Aubin. Tous les rôles par la troupe du Clown. » Ton nom est en petit, tout en bas.",
	&"rive_03": "Sous le Chapiteau, des gradins vides, et une seule place réservée, au premier rang : celle d'Aubin. On y a posé sa lanterne, encore chaude.",
	&"marais_02": "Le ponton. Aubin te cherchait. Sa voix courait sur l'eau : « Ysolde ! Tu avais promis de me montrer la cloche ! » Tu étais là-haut, à la corde. Tu n'es pas descendue.",
}

## The story they tell, in the order of that night (the Livre's Mémoire lists them so): room -> title.
const TITLES := {
	&"atelier_fondeur": "Le moule fendu",
	&"catacombes": "Le reliquaire vide",
	&"maison_fondeur": "Deux bols",
	&"chateau_01": "Le registre du Bailli",
	&"ville_03": "L'écurie close",
	&"douves_02": "Le lavoir",
	&"crypte_02": "Les cierges",
	&"marais_01": "La lanterne du Cocher",
	&"marais_02": "Le ponton",
	&"nef_01": "Le sablier de l'Ange",
	&"nef_03": "L'escalier scellé",
	&"beffroi_01": "La corde",
	&"rive_01": "L'affiche",
	&"rive_03": "La place réservée",
}

## "souvenir:room_id", set by Room.
var id := ""
var text := ""
var _time := 0.0
var _prompt := Label.new()


func _ready() -> void:
	var glow := PointLight2D.new()
	glow.texture = Ambience.light_texture()
	glow.texture_scale = 0.4
	glow.color = COLOR / 2.0
	add_child(glow)
	_prompt.text = Lang.t("Haut : se souvenir")
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-38, -30)
	_prompt.modulate = COLOR
	add_child(_prompt)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and not player.is_dead() and player.global_position.distance_to(global_position) <= RANGE
	_prompt.visible = near
	if near and Input.is_action_just_pressed(&"move_up"):
		remember(player.arsenal)


func remember(arsenal: Arsenal) -> void:
	if id not in arsenal.found:
		arsenal.found.append(id)
		GameFeel.hit_stop(0.08)
		Sound.play(&"bell", 0.0, -6.0)
	SpeechBox.say(get_tree(), "Souvenir", text)


func _draw() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var read := player != null and id in player.arsenal.found
	var bob := Vector2(0, sin(_time * 1.8) * 2.0 - 4.0)
	var strength := 0.45 if read else 0.9
	draw_circle(bob, 5.0 + sin(_time * 3.0), Color(COLOR, 0.25 * strength))
	draw_circle(bob, 2.5, Color(COLOR, strength))
