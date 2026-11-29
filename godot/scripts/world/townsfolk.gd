class_name Townsfolk
extends Node2D
## One of the lucid townsfolk (see the spec, 8.9). Up beside them to talk: each press says
## the next line of what they have to say to the Ysolde in front of them — trusting while her
## Fêlure is low, wary as it climbs, afraid near the end. Who stands in a room is set by the room
## (WHO_BY_ROOM), since the layout glyph `n` only says where.

const FOLK := "res://assets/gothicvania/town/folk/"
const RANGE := 30.0
const BODY_HEIGHT := 40.0
const NAME_COLOR := Color(1.6, 1.3, 0.8)
## Delivered Redites from which a townsperson says what they were keeping back.
const TRUST := 6
const WHO_BY_ROOM := {
	&"douves_01": &"heloise",
	&"crypte_01": &"gaspard",
	&"ville_01": &"corentin",
	&"eglise": &"anselme",
	&"auberge": &"margot",
	&"boutique": &"bastien",
	&"rive_01": &"ombeline",
}
## Per townsperson: sprite strip and frame count, then lines for a low, middle and high Fêlure,
## and what they confide once Ysolde has delivered TRUST Redites with a low Fêlure.
const PEOPLE := {
	&"heloise": {
		name = "Héloïse Marne, lavandière", strip = "woman.png", frames = 7,
		lines = [
			["Toi aussi tu te souviens ? Alors on est deux. Ça fait moins froid.", "Je rince le même drap depuis trois cents soirs. Il ne sèche jamais.", "Ton frère est passé par ici, ce soir-là. Il avait l'air pressé."],
			["Tu as du sang de bronze sur la main, Ysolde. Ça ne part pas au lavoir.", "Ne t'approche pas trop. Je dis ça pour toi."],
			["Recule. Tu sonnes comme elle, maintenant. Comme la cloche.", "Je ne te dirai rien de plus. Va-t'en."],
		],
		confide = "Aubin ne partait pas pêcher. Il allait au beffroi te chercher, parce que tu n'étais pas rentrée. Je l'ai laissé passer. Voilà. C'est dit.",
	},
	&"gaspard": {
		name = "Gaspard Lourdel, compagnon fondeur", strip = "bearded.png", frames = 5,
		lines = [
			["La forge tient chaud. C'est tout ce qui tient, ici.", "Ton père coulait le bronze comme on prie. Moi, je tenais le moule.", "Apporte-moi du Bronze, je redresse tes lames."],
			["Ta main… Ne me la montre pas. J'ai vu ce métal-là une fois, au fond du creuset.", "Frappe moins, petite. Chaque coup te coule un peu plus."],
			["Tu es devenue ce qu'on a fondu. Je ne peux plus rien redresser.", "La forge est froide pour toi, maintenant."],
		],
		confide = "On a jeté le Clou de Vesprée dans la fonte. La relique de la chapelle. C'est ton père qui l'a volée, et c'est moi qui ai tenu la louche. Voilà pourquoi la Veuve t'a écoutée.",
	},
	&"anselme": {
		name = "Le Père Anselme", strip = "oldman.png", frames = 8,
		lines = [
			["Ma chapelle brûle chaque soir à neuf heures. Je n'y vais plus.", "Une cloche sonnée contre l'heure répond à celui qui la sonne. C'est écrit quelque part. Je ne sais plus où.", "Prie si tu veux. Moi, je compte les coups."],
			["Celui qui a sonné la Veuve porte sa fêlure. Je la vois sur toi, mon enfant.", "Les Redites ne sont pas des démons. Ce sont mes paroissiens. Pense à eux en frappant."],
			["Je te bénirais bien, mais je crois que la bénédiction glisserait sur toi comme sur du métal.", "Va. Que Dieu te garde, s'il le peut encore."],
		],
		wares = &"eglise",
		confide = "C'est toi qui as sonné, Ysolde. Je t'ai vue à la corde, la nuit où Aubin est mort. Tu as demandé que la nuit ne finisse pas. Il faudra un coup de plus pour la finir — le treizième.",
	},
	&"margot": {
		name = "Margot Lanier, aubergiste", strip = "woman.png", frames = 7, tint = Color(1.15, 0.9, 0.8),
		lines = [
			["Entre, sonneuse. Ici, les Redites n'osent pas : le Cierge du comptoir les tient dehors.", "La soupe est la même tous les soirs. Elle est chaude tous les soirs aussi. Ce n'est pas rien.", "Repose-toi près du Cierge. Les nuits se ressemblent, mais on y voit mieux reposée."],
			["Tu bois la soupe comme on boit du métal fondu. Doucement.", "On me demande si tu es encore des nôtres. Je réponds oui. Pour l'instant."],
			["Je te sers. Je sers tout le monde. Mais ne reste pas trop.", "Le Cierge vacille quand tu entres. Ça ne lui arrivait jamais."],
		],
		wares = &"auberge",
		confide = "Ton frère dînait ici le soir de sa mort. Il a laissé son bol à moitié plein, il disait qu'il reviendrait le finir avec toi. Je le garde, au chaud.",
	},
	&"bastien": {
		name = "Bastien Grelot, colporteur", strip = "hat_man.png", frames = 4, tint = Color(0.85, 0.95, 1.15),
		lines = [
			["Larmes de cierge, cœurs de bronze, cire bénie. Tout se paie en Bronze, rien ne se rend.", "J'achète ce que les Redites laissent tomber, je revends ce qu'elles n'ont pas pris. Le commerce, sonneuse.", "Trois cents nuits que je fais l'inventaire. Rien ne manque jamais. C'est bien le problème."],
			["Je te fais un prix. Pas parce que je t'aime bien : parce que j'ai peur.", "Tu as la main lourde. Paie avec l'autre."],
			["Prends ce que tu veux et va-t'en. Gratuitement, presque.", "Je ferme bientôt. Pour toi, je ferme maintenant."],
		],
		wares = &"boutique",
		confide = "Le Bailli m'a acheté le dernier lot de bronze de la fonderie, la veille. Je savais à quoi il servirait. J'ai pris l'argent quand même.",
	},
	&"ombeline": {
		name = "Ombeline, funambule", strip = "woman.png", frames = 7, tint = Color(1.2, 0.85, 1.3),
		lines = [
			["Tu as passé l'eau ? Alors la nuit est finie, là-bas. Ici, elle se joue encore. Tous les soirs, même heure.", "Le Chapiteau est au bout de la foire. Le Clown y tient tous les rôles. Il les a appris en vous regardant.", "Sur la corde, je ne tombe jamais. C'est en bas que je ne tiens pas debout."],
			["Tu as la démarche de ceux qui jouent un rôle trop longtemps. Fais attention à toi.", "Il t'attend. Il a gardé ton rôle pour la fin."],
			["Ne monte pas sous le chapiteau comme ça. Il te prendrait pour un de ses masques.", "Tu ressembles à l'affiche. Ce n'est pas un compliment."],
		],
		confide = "J'étais là, la nuit d'Aubin. Sur la corde, au-dessus de la place. Je l'ai vu courir vers le marais, et je n'ai pas crié : le Clown m'avait dit que c'était le meilleur moment du spectacle.",
	},
	&"corentin": {
		name = "Corentin Vasse, croque-mort", strip = "hat_man.png", frames = 4,
		lines = [
			["Je tiens le registre des morts. Délivrés : %d. Les autres, je les remets en terre chaque nuit.", "Ma jument est partie sans moi. Elle tire encore le corbillard, à ce qu'on dit. Sans mort dedans.", "Si tu vois une Redite assommée, pose-lui la main dessus. Ça m'économise une pelletée."],
			["Délivrés : %d. Pour le reste, ma pelle s'use plus vite que ta lame.", "Tu as la main lourde, ces temps-ci. Je dis ça pour la comptabilité."],
			["Délivrés : %d. Et une place réservée au beffroi, à ton nom. Je n'invente rien, c'est dans le registre.", "Je prends tes mesures, à tout hasard. Ne le prends pas mal."],
		],
		confide = "Délivrés : %d. Tu sais quoi ? Pour la première fois en trois cents nuits, j'ai un trou de moins à creuser. Merci, sonneuse.",
	},
}

@export var who := &"heloise"

var _line := 0
var _sprite := AnimatedSprite2D.new()
var _prompt := Label.new()


func _ready() -> void:
	var person: Dictionary = PEOPLE[who]
	_sprite.sprite_frames = SpriteSheet.build([{name = &"idle", texture = load(FOLK + person.strip), count = person.frames, fps = 6.0, loop = true}], BODY_HEIGHT)
	_sprite.centered = false
	_sprite.offset = -Vector2(SpriteSheet.ANCHOR)
	_sprite.position = Vector2(0, Room.TILE / 2.0)
	_sprite.play(&"idle")
	_sprite.modulate = person.get("tint", Color.WHITE)
	add_child(_sprite)
	_prompt.text = Lang.t("Haut : parler")
	_prompt.add_theme_font_size_override(&"font_size", 9)
	_prompt.position = Vector2(-30, -48)
	_prompt.modulate = NAME_COLOR
	add_child(_prompt)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and not player.is_dead() and absf(player.global_position.x - global_position.x) < RANGE and absf(player.global_position.y - global_position.y) < 24.0
	if near:
		_sprite.flip_h = player.global_position.x < global_position.x
	var box := get_tree().get_first_node_in_group(&"speech_box") as SpeechBox
	_prompt.visible = near and (box == null or not box.is_showing())
	if near and Input.is_action_just_pressed(&"move_up"):
		say(player.arsenal)


## The next line for this Ysolde: their quest first (see Quests), then what they confide, once, as
## soon as she has earned it (kept in the save), otherwise their lines for her Fêlure in turn. A
## keeper with wares opens the counter (Shop) over that everyday line.
func say(arsenal: Arsenal) -> String:
	var person: Dictionary = PEOPLE[who]
	var confided := "confided:%s" % who
	var text := Quests.talk(who, arsenal)
	var everyday := text == ""
	if everyday and arsenal.delivered >= TRUST and arsenal.felure_ratio() < 1.0 / 3.0 and confided not in arsenal.found:
		arsenal.found.append(confided)
		text = person.confide
		everyday = false
	elif everyday:
		var tier: Array = person.lines[mini(int(arsenal.felure_ratio() * 3.0), 2)]
		text = tier[_line % tier.size()]
		_line += 1
	if "%d" in text:
		text = text % arsenal.delivered
	Sound.play(&"menu_move", 0.1, -6.0)
	var buyer: Array = get_tree().get_nodes_in_group(&"player").filter(func(player: Player) -> bool: return player.arsenal == arsenal)
	if everyday and person.has("wares") and not buyer.is_empty():
		Shop.open(buyer[0], person.wares, person.name, text)
	else:
		SpeechBox.say(get_tree(), person.name, text)
	return text
