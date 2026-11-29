extends RefCounted
## Nothing appears out of thin air: a room's treasure waits in a chest, struck open; bronze lies in
## jars, broken once and for good.

const ROOM := "res://scenes/rooms/chateau_01.tscn"

var t


func _children(game: Game, type: Variant) -> Array:
	return game.room.get_children().filter(func(node: Node) -> bool: return is_instance_of(node, type))


func test_a_chest_struck_open_gives_its_treasure_and_stays_open() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room(ROOM, &"start")
	await t.physics_frames(2)
	t.eq(_children(game, Pickup).size(), 0, "no treasure lies in the open")
	var chest: Chest = _children(game, Chest)[0]
	chest.take_hit(10, 0.0)
	var treasure: Array = _children(game, Pickup)
	t.eq(treasure.size(), 1, "struck, the chest lets its treasure out")
	t.eq(treasure[0].id, chest.id, "the treasure is the chest's own")
	chest.take_hit(10, 0.0)
	t.eq(_children(game, Pickup).size(), 1, "an open chest gives nothing more")
	await t.physics_frames(50)
	game.player.global_position = chest.global_position
	await t.physics_frames(2)
	t.ok(chest.id in game.player.arsenal.found, "she takes it")
	game.load_room(ROOM, &"start")
	await t.physics_frames(2)
	var again: Chest = _children(game, Chest)[0]
	t.eq(again._sprite.texture, Chest.OPEN, "the chest stays open and empty")
	again.take_hit(10, 0.0)
	t.eq(_children(game, Pickup).size(), 0, "and holds nothing")
	game.queue_free()
	SaveGame.erase()


func test_a_jar_breaks_into_bronze_once() -> void:
	SaveGame.erase()
	var game: Game = load("res://scenes/game.tscn").instantiate()
	t.root.add_child(game)
	await t.process_frame
	game.load_room(ROOM, &"start")
	await t.physics_frames(2)
	var jars: Array = _children(game, Jar)
	t.ok(jars.size() > 0, "jars stand about")
	jars[0].take_hit(10, 0.0)
	await t.process_frame
	t.eq(_children(game, BronzeCoin).size(), Jar.BRONZE, "it breaks into bronze")
	game.load_room(ROOM, &"start")
	await t.physics_frames(2)
	t.eq(_children(game, Jar).size(), jars.size() - 1, "broken for good")
	game.queue_free()
	SaveGame.erase()
