class_name Arsenal
extends RefCounted
## What Ysolde owns, wears and knows: weapons with their levels, the two equipped slots, Gigans
## and notches, Bronze and Cire, skills, techniques, the gourd, the Redites she has faced, and
## her map: the rooms she has walked and the pins she has set on it.

signal changed

const START_NOTCHES := 3
## The rim of the rose (twelve skills, all costing 3) was taken out on 2026-11-29: a save that
## still holds them gets the Cire back.
const RETIRED_SKILL_COST := 3
## Sips in the gourd at the start; each Larme de cierge found adds one, up to FLASK_MAX.
const FLASK_BASE := 2
const FLASK_MAX := 6
## La Fêlure, the bronze crack climbing Ysolde's arm (see the spec, 8.9): every Redite cut down
## widens it, every one delivered closes it a little. Full, it adds FELURE_POWER to her blows and
## takes as much off a sip of the gourd.
const FELURE_MAX := 100
const FELURE_KILL := 1
const FELURE_BOSS := 5
const FELURE_MERCY := 3
const FELURE_POWER := 0.4
## Blows landed on Redites fill the gourd back up: this many make one sip.
const FLASK_HITS := 10
## Life one Cœur de bronze adds to Ysolde's.
const HEART_HP := 10
## Abilities Ysolde tears from a fallen boss (see BossRemains), kept in `found`.
const ABILITY_LIGHT := "lanterne"
const ABILITY_ELAN := "corne"
const ABILITY_CLAWS := "griffes:cauchemar"
const ABILITY_WINGS := "ailes"
const ABILITY_HEAVY_FALL := "boulet"
const SLOTS := 2

## weapon id -> level
## An empty hand: Ysolde starts with the sword alone.
const NONE := &""

var levels := {&"sword": 1}
var slots: Array[StringName] = [&"sword", NONE]
## Ysolde's level: 1, plus one per boss brought down (Game keeps it). Weapon stands stay sealed
## below a weapon's `unlock` level.
var rank := 1
var active := 0
var gigans_owned: Array[StringName] = []
var gigans_worn: Array[StringName] = []
var notches := START_NOTCHES
var bronze := 0
var flask_sips := FLASK_BASE
## Blows landed towards the next sip, 0..FLASK_HITS.
var flask_hits := 0
## Cire: drops of votive wax that buy skills (see Skills).
var cire := 0
var felure := 0
## Redites delivered rather than killed, over the whole game.
var delivered := 0
var skills: Array[StringName] = []
## Techniques learnt, and the one held ready (see Techniques).
var techniques: Array[StringName] = []
var technique := &""
## Redites faced at least once, for the Bestiaire.
var seen: Array[StringName] = []
## Pickups taken for good, as "kind:room:x:y" (see Pickup).
var found: Array[String] = []
## Room scene paths walked at least once (see WorldMap).
var rooms_seen: Array[String] = []
## Pins on the Carte: {x, y (world tiles), kind (index of Book.PINS)}.
var pins: Array[Dictionary] = []


func to_dict() -> Dictionary:
	return {levels = levels, slots = slots, active = active, gigans_owned = gigans_owned, gigans_worn = gigans_worn, notches = notches, bronze = bronze, cire = cire, skills = skills, techniques = techniques, technique = technique, seen = seen, found = found, rooms_seen = rooms_seen, pins = pins, felure = felure, delivered = delivered}


## Restores a saved Arsenal, dropping anything the game no longer has (a renamed Gigan, say).
func load_dict(data: Dictionary) -> void:
	var saved_levels: Dictionary = data.get("levels", {})
	levels = {}
	for id: StringName in saved_levels:
		if Weapons.ALL.has(id):
			levels[id] = clampi(saved_levels[id], 1, Weapons.MAX_LEVEL)
	if not levels.has(&"sword"):
		levels[&"sword"] = 1
	var saved_slots: Array = data.get("slots", [])
	if saved_slots.size() == SLOTS and saved_slots.all(func(id: StringName) -> bool: return id == NONE or levels.has(id)) and saved_slots[0] != saved_slots[1] and saved_slots[0] != NONE:
		slots.assign(saved_slots)
	else:
		var others: Array = levels.keys().filter(func(id: StringName) -> bool: return id != &"sword")
		slots.assign([&"sword", others[0] if not others.is_empty() else NONE])
	active = clampi(data.get("active", 0), 0, SLOTS - 1)
	if slots[active] == NONE:
		active = 0
	gigans_owned.assign(data.get("gigans_owned", []).filter(func(id: StringName) -> bool: return Gigans.ALL.has(id)))
	notches = maxi(START_NOTCHES, data.get("notches", START_NOTCHES))
	gigans_worn.clear()
	for id: StringName in data.get("gigans_worn", []):
		if id in gigans_owned and notches_used() + Gigans.ALL[id].cost <= notches:
			gigans_worn.append(id)
	bronze = maxi(0, data.get("bronze", 0))
	cire = maxi(0, data.get("cire", 0))
	felure = clampi(data.get("felure", 0), 0, FELURE_MAX)
	delivered = maxi(0, data.get("delivered", 0))
	var saved_skills: Array = data.get("skills", [])
	skills.assign(saved_skills.filter(func(id: StringName) -> bool: return Skills.ALL.has(id)))
	cire += RETIRED_SKILL_COST * (saved_skills.size() - skills.size())
	techniques.assign(data.get("techniques", []).filter(func(id: StringName) -> bool: return Techniques.ALL.has(id)))
	technique = data.get("technique", &"") if data.get("technique", &"") in techniques else &""
	seen.assign(data.get("seen", []).filter(func(id: StringName) -> bool: return Bestiary.ALL.has(id)))
	found.assign(data.get("found", []))
	rooms_seen.assign(data.get("rooms_seen", []))
	pins.assign(data.get("pins", []))
	flask_sips = flask_capacity()
	changed.emit()


func hearts() -> int:
	return found.filter(func(id: String) -> bool: return id.begins_with("coeur:")).size()


## The Cocher's lantern: the rings of light answer it.
func has_light() -> bool:
	return ABILITY_LIGHT in found


## The Bête's horn: she charges through the air, through cracked walls.
func has_elan() -> bool:
	return ABILITY_ELAN in found


## The Jument's spiked shoes: she grips walls and jumps from one to the other.
func has_claws() -> bool:
	return found.any(func(id: String) -> bool: return id.begins_with("griffes:"))


## The Bailli's iron ball: she plunges, and cracked slabs give way under her.
func has_heavy_fall() -> bool:
	return ABILITY_HEAVY_FALL in found


## The Ange's wings: a second jump in mid-air.
func has_wings() -> bool:
	return ABILITY_WINGS in found


func flask_capacity() -> int:
	var tears := found.filter(func(id: String) -> bool: return id.begins_with("tear:")).size()
	return mini(FLASK_BASE + tears, FLASK_MAX) + (1 if has_skill(&"gourde_large") else 0)


func refill_flask() -> void:
	flask_sips = flask_capacity()
	flask_hits = 0
	changed.emit()


## One landed blow's worth of the next sip; a full gourd takes nothing.
func fill_flask() -> void:
	if flask_sips >= flask_capacity():
		flask_hits = 0
		return
	flask_hits += 1
	if flask_hits < FLASK_HITS:
		return
	flask_hits = 0
	flask_sips += 1
	changed.emit()


## Takes a Pickup for good and gives what it holds; false if it was already taken. Hearts and the
## Griffes are read back from `found` (hearts(), has_claws()).
func collect(id: String) -> bool:
	if id in found:
		return false
	found.append(id)
	match id.get_slice(":", 0):
		"tear":
			flask_sips = mini(flask_sips + 1, flask_capacity())
		"cire":
			cire += 1
		var kind when Techniques.ALL.has(StringName(kind)):
			learn_technique(StringName(kind))
	changed.emit()
	return true


func can_learn(id: StringName) -> bool:
	var skill: Dictionary = Skills.ALL[id]
	return id not in skills and cire >= skill.cost and (skill.needs.is_empty() or skill.needs.any(func(need: StringName) -> bool: return need in skills))


## Spends Cire on a skill; false if it is known, too dear, or no skill leading to it is known.
func learn(id: StringName) -> bool:
	if not can_learn(id):
		return false
	cire -= Skills.ALL[id].cost
	skills.append(id)
	changed.emit()
	return true


func has_skill(id: StringName) -> bool:
	return id in skills


## The first technique learnt is held ready at once.
func learn_technique(id: StringName) -> void:
	if not Techniques.ALL.has(id):
		push_error("Arsenal.learn_technique: no technique '%s' in Techniques.ALL." % id)
		return
	if id in techniques:
		return
	techniques.append(id)
	if technique == &"":
		technique = id
	changed.emit()


func equip_technique(id: StringName) -> bool:
	if id not in techniques:
		return false
	technique = id
	changed.emit()
	return true


func visit(room_path: String) -> void:
	if room_path not in rooms_seen:
		rooms_seen.append(room_path)


## Sets a pin of `kind` at a world point, or lifts the pin already within `reach` of it.
func toggle_pin(at: Vector2, kind: int, reach: float) -> void:
	for pin in pins:
		if Vector2(pin.x, pin.y).distance_to(at) <= reach:
			pins.erase(pin)
			return
	pins.append({x = at.x, y = at.y, kind = kind})


func see(id: StringName) -> void:
	if Bestiary.ALL.has(id) and id not in seen:
		seen.append(id)


func weapon() -> StringName:
	return slots[active]


func level(weapon_id: StringName) -> int:
	return levels.get(weapon_id, 0)


## Draws the other hand's weapon; nothing happens while that hand is empty.
func swap() -> void:
	if slots[1 - active] == NONE:
		return
	active = 1 - active
	changed.emit()


## A new weapon goes to an empty hand if there is one.
func give_weapon(weapon_id: StringName) -> void:
	if levels.has(weapon_id):
		return
	levels[weapon_id] = 1
	var empty := slots.find(NONE)
	if empty != -1:
		slots[empty] = weapon_id
	changed.emit()


func unlocked(weapon_id: StringName) -> bool:
	return rank >= Weapons.ALL[weapon_id].unlock


## Puts an owned weapon in a slot; if it already sits in the other one, the two trade places.
func equip(weapon_id: StringName, slot: int) -> bool:
	if not levels.has(weapon_id):
		push_error("Arsenal.equip: '%s' is not owned; give it first." % weapon_id)
		return false
	var other := slots.find(weapon_id)
	if other != -1 and other != slot:
		slots[other] = slots[slot]
	slots[slot] = weapon_id
	changed.emit()
	return true


func upgrade_cost(weapon_id: StringName) -> int:
	var next := level(weapon_id) + 1
	return Weapons.UPGRADE_COST[next - 1] if next <= Weapons.MAX_LEVEL else -1


## Spends Bronze at the Forge; false when maxed or too poor.
func upgrade(weapon_id: StringName) -> bool:
	var cost := upgrade_cost(weapon_id)
	if cost < 0 or bronze < cost:
		return false
	bronze -= cost
	levels[weapon_id] += 1
	changed.emit()
	return true


func give_gigan(id: StringName) -> void:
	if not Gigans.ALL.has(id):
		push_error("Arsenal.give_gigan: no Gigan '%s' in Gigans.ALL." % id)
		return
	if id not in gigans_owned:
		gigans_owned.append(id)
		changed.emit()


## The next Gigan in Gigans.ALL that she does not own, given to her; &"" once she has them all.
func give_next_gigan() -> StringName:
	for id: StringName in Gigans.ALL:
		if id not in gigans_owned:
			give_gigan(id)
			return id
	return &""


## What a felled boss or champion leaves: the next Gigan, and from a boss a notch more (notches stay
## scarce so that wearing one Gigan means leaving another). Returns what to say.
func reward_gigan(notch := true) -> String:
	if notch:
		notches += 1
	var id := give_next_gigan()
	changed.emit()
	var said: Array[String] = []
	if id != &"":
		said.append(Gigans.ALL[id].name)
	if notch:
		said.append("+1 cran")
	return " · ".join(said)


func notches_used() -> int:
	return gigans_worn.reduce(func(sum: int, id: StringName) -> int: return sum + Gigans.ALL[id].cost, 0)


## Wears or removes a Gigan; wearing fails when the notches are full.
func toggle_gigan(id: StringName) -> bool:
	if id in gigans_worn:
		gigans_worn.erase(id)
	elif id in gigans_owned and notches_used() + Gigans.ALL[id].cost <= notches:
		gigans_worn.append(id)
	else:
		return false
	changed.emit()
	return true


func wears(id: StringName) -> bool:
	return id in gigans_worn


## Multiplier on a hit of `weapon_id` for a wielder at `health_ratio` of their life.
func damage_multiplier(weapon_id: StringName, health_ratio: float) -> float:
	var multiplier := 1.0
	if weapon_id != &"technique" and has_skill(&"tranchant"):
		multiplier *= 1.1
	if health_ratio < 0.3 and wears(&"cloche_felee"):
		multiplier *= 1.4
	return multiplier * (1.0 + felure_ratio() * FELURE_POWER)


## 0..1.
func felure_ratio() -> float:
	return float(felure) / FELURE_MAX


## A Redite cut down (or a boss), or one delivered.
func mark(amount: int) -> void:
	felure = clampi(felure + amount, 0, FELURE_MAX)
	changed.emit()


## A Redite delivered: the Fêlure closes (twice as much with Absolution) and its wax is Ysolde's.
func deliver() -> void:
	delivered += 1
	cire += 1
	mark(-FELURE_MERCY * (2 if has_skill(&"absolution") else 1))
