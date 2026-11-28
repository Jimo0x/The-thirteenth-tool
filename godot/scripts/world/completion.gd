class_name Completion
extends RefCounted
## How much of the night Ysolde has seen, as the Livre shows it. 100 % is Sainte-Vesprée: every
## boss and champion, every Larme, Cœur, Cire, altar, relic, quest item and memory in its rooms,
## every ware sold once, every quest settled. The far shore (rooms rive_*, Ombeline's quests) is
## worth a hidden HIDDEN % more: it only counts, and only shows, once the night is over.

const HIDDEN := 12.0
const FAR_SHORE := "rive_"
const FAR_GIVERS := [&"ombeline"]
const ROOMS_DIR := "res://scenes/rooms/"
const WEAPONS := {"a": &"bow", "m": &"axe", "y": &"lacot"}

## {base: [ids], hidden: [ids]}: what counts, found once from the rooms.
static var _targets := {}


static func targets() -> Dictionary:
	if _targets.is_empty():
		_targets = {base = [], hidden = []}
		for file in DirAccess.get_files_at(ROOMS_DIR):
			file = file.trim_suffix(".remap")
			if file.ends_with(".tscn"):
				_add_room(file.get_basename())
		for counter: StringName in Shop.WARES:
			for ware: Dictionary in Shop.WARES[counter]:
				if ware.id != "":
					_targets.base.append(ware.id)
		for quest: StringName in Quests.ALL:
			(_targets.hidden if Quests.ALL[quest].giver in FAR_GIVERS else _targets.base).append("quest_done:%s" % quest)
	return _targets


static func _add_room(room_id: String) -> void:
	var room: Room = load(ROOMS_DIR + room_id + ".tscn").instantiate()
	var into: Array = _targets.hidden if room_id.begins_with(FAR_SHORE) else _targets.base
	for entity: Array in RoomLayout.parse(room.layout).entities:
		var glyph: String = entity[0]
		var cell: Vector2i = entity[1]
		if Room.PICKUPS.has(glyph):
			into.append("%s:%s:%d:%d" % [Room.PICKUPS[glyph], room_id, cell.x, cell.y])
		elif glyph == "&":
			into.append("%s:%s:%d:%d" % [Quests.ITEMS_BY_ROOM[StringName(room_id)], room_id, cell.x, cell.y])
		elif glyph == "c":
			into.append("altar:%s:%d:%d" % [room_id, cell.x, cell.y])
		elif glyph == "e":
			into.append("souvenir:%s" % room_id)
		elif Champion.ALL.has(glyph):
			into.append("champion:%s" % glyph)
		elif glyph in Room.BOSS_GLYPHS:
			var boss: Boss = Room.ENTITIES[glyph].instantiate()
			into.append("boss:%s" % boss.bestiary_id())
			boss.free()
		elif WEAPONS.has(glyph):
			into.append("weapon:%s" % WEAPONS[glyph])
	room.free()


## What Ysolde has of `ids`; a weapon counts once it is in her hands.
static func _have(ids: Array, arsenal: Arsenal) -> int:
	return ids.filter(func(id: String) -> bool: return arsenal.levels.has(StringName(id.trim_prefix("weapon:"))) if id.begins_with("weapon:") else id in arsenal.found).size()


## Sainte-Vesprée out of 100, plus the far shore out of HIDDEN once the night is over.
static func percent(arsenal: Arsenal) -> float:
	var base: Array = targets().base
	var score := 100.0 * _have(base, arsenal) / maxi(1, base.size())
	if not Ferry.open(arsenal):
		return score
	var hidden: Array = targets().hidden
	return score + HIDDEN * _have(hidden, arsenal) / maxi(1, hidden.size())


## As the Livre writes it: "87 %", or "112 %".
static func label(arsenal: Arsenal) -> String:
	return "%d %%" % floori(percent(arsenal) + 0.0001)
