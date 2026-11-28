extends RefCounted
## Every room and every phase of every boss has its own looping track.

var t


func _looping(track: StringName) -> bool:
	var path := Sound.MUSIC_DIR + track + ".ogg"
	if not ResourceLoader.exists(path):
		return false
	var stream: AudioStreamOggVorbis = load(path)
	return stream.loop


func test_every_room_plays_a_looping_track() -> void:
	for file in DirAccess.get_files_at("res://scenes/rooms"):
		if not file.ends_with(".tscn"):
			continue
		var room: Room = load("res://scenes/rooms/" + file).instantiate()
		t.ok(_looping(room.music), "%s: music \"%s\" exists and loops" % [file, room.music])
		room.free()


func test_every_boss_phase_plays_a_looping_track() -> void:
	for glyph: String in Room.ENTITIES:
		var node: Node = Room.ENTITIES[glyph].instantiate()
		var boss := node as Boss
		if boss == null:
			node.free()
			continue
		for phase in range(1, boss.phases + 1):
			boss.phase = phase
			t.ok(_looping(Game.boss_track(boss)), "%s has a looping track for phase %d" % [boss.bestiary_id(), phase])
		boss.free()
