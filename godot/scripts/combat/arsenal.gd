class_name Arsenal
extends RefCounted
## What Ysolde owns and wears: weapons with their levels, the two equipped slots, Gigans and
## notches, and Bronze.

signal changed

const START_NOTCHES := 3
## Sips in the gourd at the start; each Larme de cierge found adds one, up to FLASK_MAX.
const FLASK_BASE := 2
const FLASK_MAX := 6
const SLOTS := 2

## weapon id -> level
var levels := {&"sword": 1, &"lacot": 1}
var slots: Array[StringName] = [&"sword", &"lacot"]
var active := 0
var gigans_owned: Array[StringName] = []
var gigans_worn: Array[StringName] = []
var notches := START_NOTCHES
var bronze := 0
## Ids of the Larmes de cierge found (see Tear).
var tears: Array[String] = []
var flask_sips := FLASK_BASE


func to_dict() -> Dictionary:
	return {levels = levels, slots = slots, active = active, gigans_owned = gigans_owned, gigans_worn = gigans_worn, notches = notches, bronze = bronze, tears = tears}


## Restores a saved Arsenal, dropping anything the game no longer has (a renamed Gigan, say).
func load_dict(data: Dictionary) -> void:
	var saved_levels: Dictionary = data.get("levels", {})
	levels = {}
	for id: StringName in saved_levels:
		if Weapons.ALL.has(id):
			levels[id] = clampi(saved_levels[id], 1, Weapons.MAX_LEVEL)
	for id in [&"sword", &"lacot"]:
		if not levels.has(id):
			levels[id] = 1
	var saved_slots: Array = data.get("slots", [])
	if saved_slots.size() == SLOTS and saved_slots.all(func(id: StringName) -> bool: return levels.has(id)) and saved_slots[0] != saved_slots[1]:
		slots.assign(saved_slots)
	active = clampi(data.get("active", 0), 0, SLOTS - 1)
	gigans_owned.assign(data.get("gigans_owned", []).filter(func(id: StringName) -> bool: return Gigans.ALL.has(id)))
	notches = maxi(START_NOTCHES, data.get("notches", START_NOTCHES))
	gigans_worn.clear()
	for id: StringName in data.get("gigans_worn", []):
		if id in gigans_owned and notches_used() + Gigans.ALL[id].cost <= notches:
			gigans_worn.append(id)
	bronze = maxi(0, data.get("bronze", 0))
	tears.assign(data.get("tears", []))
	flask_sips = flask_capacity()
	changed.emit()


func flask_capacity() -> int:
	return mini(FLASK_BASE + tears.size(), FLASK_MAX)


func refill_flask() -> void:
	flask_sips = flask_capacity()
	changed.emit()


## A new Larme de cierge: one sip more, poured in at once.
func add_tear(id: String) -> void:
	if id in tears:
		return
	tears.append(id)
	flask_sips = mini(flask_sips + 1, flask_capacity())
	changed.emit()


func weapon() -> StringName:
	return slots[active]


func level(weapon_id: StringName) -> int:
	return levels.get(weapon_id, 0)


func swap() -> void:
	active = (active + 1) % SLOTS
	changed.emit()


func give_weapon(weapon_id: StringName) -> void:
	if levels.has(weapon_id):
		return
	levels[weapon_id] = 1
	changed.emit()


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
	if weapon_id == &"sword" and wears(&"battant"):
		multiplier *= 1.15
	if weapon_id == &"gauntlets" and wears(&"poing_bronze"):
		multiplier *= 1.2
	if health_ratio < 0.3 and wears(&"cloche_felee"):
		multiplier *= 1.4
	return multiplier
