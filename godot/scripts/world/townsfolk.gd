class_name Townsfolk
extends Node2D
## One of the four lucid townsfolk (see the spec, 8.9). Up beside them to talk: each press says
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
	&"catacombes": &"anselme",
	&"ville_01": &"corentin",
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
		confide = "C'est toi qui as sonné, Ysolde. Je t'ai vue à la corde, la nuit où Aubin est mort. Tu as demandé que la nuit ne finisse pas. Il faudra un coup de plus pour la finir — le treizième.",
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
	add_child(_sprite)
	_prompt.text = "Haut : parler"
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


## The next line for this Ysolde: their quest first (see Quests), then what they confide, once, as soon as she has earned it (kept in
## the save), otherwise their lines for her Fêlure in turn.
func say(arsenal: Arsenal) -> String:
	var person: Dictionary = PEOPLE[who]
	var confided := "confided:%s" % who
	var text := Quests.talk(who, arsenal)
	if text == "" and arsenal.delivered >= TRUST and arsenal.felure_ratio() < 1.0 / 3.0 and confided not in arsenal.found:
		arsenal.found.append(confided)
		text = person.confide
	elif text == "":
		var tier: Array = person.lines[mini(int(arsenal.felure_ratio() * 3.0), 2)]
		text = tier[_line % tier.size()]
		_line += 1
	if "%d" in text:
		text = text % arsenal.delivered
	SpeechBox.say(get_tree(), person.name, text)
	Sound.play(&"menu_move", 0.1, -6.0)
	return text
