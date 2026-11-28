extends Node
## Sound effects and music. Effects are fire-and-forget players on the Sfx bus; music
## cross-fades between two players on the Music bus.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const FADE := 1.2
const MAX_VOICES := 24
const SILENT_DB := -60.0

var _cache := {}
var _music: Array[AudioStreamPlayer] = []
var _current := 0
var _track := &""
## The fade running on each music player: a new one replaces it, so a fade-out started a moment
## ago cannot stop a track that has since come back on that player.
var _fades: Array[Tween] = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [&"Music", &"Sfx"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_music.append(player)


## `volume` from 0 to 1 for each bus.
func set_volumes(music: float, sfx: float) -> void:
	for pair in [[&"Music", music], [&"Sfx", sfx]]:
		var index := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(pair[1], 0.0001)))
		AudioServer.set_bus_mute(index, pair[1] <= 0.0)


## Plays res://assets/audio/sfx/<sound>.(ogg|wav), its pitch nudged a little so repeats differ.
func play(sound: StringName, pitch_spread := 0.08, volume_db := 0.0) -> void:
	if get_child_count() - _music.size() >= MAX_VOICES:
		return
	var stream := _stream(sound)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.bus = &"Sfx"
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## Fades to res://assets/audio/music/<track>.ogg (looping); &"" fades to silence.
func music(track: StringName) -> void:
	if track == _track:
		return
	_track = track
	_fade(_current, SILENT_DB)
	_current = 1 - _current
	if track == &"":
		return
	var path := MUSIC_DIR + track + ".ogg"
	if not ResourceLoader.exists(path):
		push_error("Sound: no music \"%s\". Add %s or fix the name." % [track, path])
		return
	var new := _music[_current]
	new.stream = load(path)
	new.volume_db = SILENT_DB
	new.play()
	_fade(_current, 0.0)


## Fades music player `index` to `volume_db`; faded out, it stops.
func _fade(index: int, volume_db: float) -> void:
	if _fades[index] != null:
		_fades[index].kill()
	var player := _music[index]
	_fades[index] = create_tween()
	_fades[index].tween_property(player, "volume_db", volume_db, FADE)
	if volume_db <= SILENT_DB:
		_fades[index].tween_callback(player.stop)


func current_track() -> StringName:
	return _track


func _stream(sound: StringName) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	for extension in [".ogg", ".wav"]:
		if ResourceLoader.exists(SFX_DIR + sound + extension):
			_cache[sound] = load(SFX_DIR + sound + extension)
			return _cache[sound]
	push_error("Sound: no effect \"%s\" in %s. Add it to tools/assets/manifest.tsv or fix the name." % [sound, SFX_DIR])
	_cache[sound] = null
	return null
