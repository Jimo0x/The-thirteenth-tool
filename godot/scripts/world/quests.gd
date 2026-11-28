class_name Quests
extends RefCounted
## What the lucid townsfolk ask of Ysolde on the side. Talking to the giver offers the quest; once
## its goal is met, talking to them again settles it and pays (its reward and a Gigan). A quest may wait on another one of
## the same giver. Kept in Arsenal.found: "quest:id" once offered, "quest_done:id" once settled.
## A goal counts found entries starting with a prefix (an item, a felled champion) or Redites
## delivered.

const ALL := {
	&"echarpe": {
		name = "L'écharpe d'Aubin", giver = &"heloise", after = &"",
		ask = "Aubin avait une écharpe rouge, celle que je lui avais tricotée. Le marais l'a prise. Si tu la trouves… rapporte-la-moi. Je la laverai. Une fois.",
		done = "C'est bien elle. Elle sent encore la vase et lui. Tiens, prends ça. Moi, j'ai ce qu'il me faut.",
		goal = {found = "echarpe:", count = 1}, hint = "Dans le marais, quelque part sous les saules.", reward = &"coeur",
	},
	&"chien": {
		name = "Le chien qui n'a pas aboyé", giver = &"heloise", after = &"echarpe",
		ask = "Le chien du guet dort devant les portes de la ville. Cette nuit-là, il n'a pas aboyé, et Aubin est passé seul. Fais-le taire pour de bon.",
		done = "Il ne gardera plus rien. Ni les portes, ni nos remords. Merci.",
		goal = {found = "champion:4", count = 1}, hint = "Le Chien du Guet, aux portes de la ville.", reward = &"cire",
	},
	&"brule": {
		name = "Celui qui chantait", giver = &"gaspard", after = &"",
		ask = "Il y a un homme qui brûle dans les catacombes. Il chantait à la chapelle quand le toit est tombé. Il garde le reste du Clou, j'en suis sûr. Délivre-le de son feu.",
		done = "Le feu s'est éteint ? Alors il reste un peu de bronze qui ne crie plus. Prends, et fais-en bon usage.",
		goal = {found = "champion:3", count = 1}, hint = "Le Brûlé de la Chapelle, dans les catacombes.", reward = &"cire",
	},
	&"battants": {
		name = "Les cloches muettes", giver = &"anselme", after = &"",
		ask = "Les trois petites cloches de ma chapelle ont perdu leur battant. On les a jetés aux quatre coins de la ville pour qu'elles se taisent. Rapporte-les : une cloche muette ne peut pas prier.",
		done = "Trois battants. Elles sonneront de nouveau, à leur heure, pas contre elle. Que Dieu te le rende — moi, je te rends ceci.",
		goal = {found = "battant:", count = 3}, hint = "Trois battants de bronze : aux douves, en ville, au château.", reward = &"tear",
	},
	&"registre": {
		name = "Le registre des morts", giver = &"corentin", after = &"",
		ask = "Mon registre déborde. Délivre quinze Redites, une main sur l'épaule plutôt qu'une lame dans le dos, et j'aurai quinze trous de moins à creuser.",
		done = "Quinze. Je les ai rayés à l'encre rouge, pour une fois. Tiens, c'était dans la poche d'un client. Il n'en a plus besoin.",
		goal = {delivered = 15}, hint = "Délivre des Redites étourdies (Haut, près d'elles).", reward = &"tear",
	},
	&"fossoyeur": {
		name = "Le Fossoyeur", giver = &"corentin", after = &"registre",
		ask = "Quelqu'un creuse dans les douves. Pas moi. Il creuse la fosse d'Aubin avant qu'on ait retrouvé le corps, et chaque nuit il la recommence. C'est mon métier, pas le sien.",
		done = "Plus personne ne creuse à ma place. La concurrence est morte, deux fois. Prends ça, c'est la maison qui offre.",
		goal = {found = "champion:1", count = 1}, hint = "Le Fossoyeur, au fond des douves.", reward = &"coeur",
	},
	&"masques": {
		name = "Les masques volés", giver = &"ombeline", after = &"",
		ask = "Le Clown m'a pris mes trois masques, ceux que je portais sur la corde. Il les a semés dans la foire pour que je ne remonte jamais. Tu me les rapportes ?",
		done = "Les trois ! Sans eux, je n'osais plus regarder le vide. Tiens. Ce n'est pas grand-chose, mais là-haut, tout pèse.",
		goal = {found = "masque:", count = 3}, hint = "Trois masques, haut perchés dans la Foire aux Masques.", reward = &"coeur",
	},
	&"rideau": {
		name = "Le baisser de rideau", giver = &"ombeline", after = &"masques",
		ask = "Il reste un rôle que personne ne lui a jamais pris : le sien. Fais tomber le Clown, sonneuse. Qu'on puisse enfin éteindre les lampions.",
		done = "Le rideau est tombé. Écoute : plus de musique. Pour la première fois, j'entends l'eau.",
		goal = {found = "boss:clown", count = 1}, hint = "Le Clown, sous le Chapiteau.", reward = &"tear",
	},
	&"soupe": {
		name = "Le bol d'Aubin", giver = &"margot", after = &"",
		ask = "Le Grand Chantre tient sa note depuis neuf heures, au fond de la Nef. Plus personne ne dort, même mes clients. Fais-le taire, et je t'offre mieux qu'une soupe.",
		done = "Le silence… Tu entends ? Même le Cierge a l'air soulagé. Prends ça. Et reviens manger.",
		goal = {found = "champion:6", count = 1}, hint = "Le Grand Chantre, dans la Nef.", reward = &"cire",
	},
	&"fileuse": {
		name = "La soie de la Fileuse", giver = &"bastien", after = &"",
		ask = "La Fileuse tend sous l'eau noire des fils plus solides que du bronze. Une bête comme ça, c'est un marché. Abats-la, je saurai quoi faire de sa soie.",
		done = "De la soie de Redite… Je n'ai jamais rien vendu d'aussi cher. Ta part. Ne dis à personne d'où elle vient.",
		goal = {found = "champion:2", count = 1}, hint = "La Fileuse, dans le marais.", reward = &"tear",
	},
}
## Where each quest item lies, per room (the layout glyph `&` says where in it).
const ITEMS_BY_ROOM := {
	&"marais_03": &"echarpe",
	&"douves_04": &"battant",
	&"ville_05": &"battant",
	&"chateau_04": &"battant",
	&"rive_02": &"masque",
}


static func offered(id: StringName, arsenal: Arsenal) -> bool:
	return "quest:%s" % id in arsenal.found


static func settled(id: StringName, arsenal: Arsenal) -> bool:
	return "quest_done:%s" % id in arsenal.found


## How far along the goal is: [done, needed].
static func progress(id: StringName, arsenal: Arsenal) -> Array:
	var goal: Dictionary = ALL[id].goal
	if goal.has("delivered"):
		return [mini(arsenal.delivered, goal.delivered), goal.delivered]
	var count := arsenal.found.filter(func(entry: String) -> bool: return entry.begins_with(goal.found)).size()
	return [mini(count, goal.count), goal.count]


static func met(id: StringName, arsenal: Arsenal) -> bool:
	var done: Array = progress(id, arsenal)
	return done[0] >= done[1]


## What `who` has to say about their quests right now, settling or offering one; "" when they have
## nothing to ask or to give.
static func talk(who: StringName, arsenal: Arsenal) -> String:
	for id: StringName in ALL:
		var quest: Dictionary = ALL[id]
		if quest.giver != who or settled(id, arsenal):
			continue
		if quest.after != &"" and not settled(quest.after, arsenal):
			continue
		if not offered(id, arsenal):
			arsenal.found.append("quest:%s" % id)
			return quest.ask
		if met(id, arsenal):
			arsenal.found.append("quest_done:%s" % id)
			arsenal.collect("%s:quest:%s" % [quest.reward, id])
			arsenal.give_next_gigan()
			return quest.done
		return ""
	return ""
