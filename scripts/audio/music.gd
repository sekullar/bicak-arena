class_name Music
extends Node
## Plays the player's own songs, or the built-in tracks when there are none.

const BUILT_IN := {
	&"menu": "res://audio/music/menu.ogg",
	&"battle": "res://audio/music/battle.ogg",
	&"final": "res://audio/music/final.ogg",
}
const BUS := &"Music"
const FINAL_SECONDS := 60.0
const FADE_SECONDS := 0.8

## How far the music steps back while the announcer speaks.
const DUCK_DB := -9.0

@export var match_: Match
@export var announcer: Announcer

## 0 is silent, 1 is full volume.
var volume := 0.5:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		var bus := AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_mute(bus, volume < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.01)) + _duck)

var mood := &""
var now_playing := ""

var _duck := 0.0
var _player := AudioStreamPlayer.new()
var _menu_songs := PackedStringArray()
var _songs := PackedStringArray()
var _wanted := ""
var _loading := -1
var _loaded: AudioStream
var _loaded_path := ""


func _ready() -> void:
	OwnAudio.make_bus(BUS)
	OwnAudio.prepare()
	_player.bus = BUS
	_player.finished.connect(_play_next)
	add_child(_player)
	for song in OwnAudio.files(OwnAudio.MUSIC):
		if song.get_file().to_lower().begins_with("menu"):
			_menu_songs.append(song)
		else:
			_songs.append(song)
	var settings := ConfigFile.new()
	settings.load(VoiceLines.SETTINGS_PATH)
	volume = float(settings.get_value("ses", "muzik", volume))


func _exit_tree() -> void:
	if _loading >= 0:
		WorkerThreadPool.wait_for_task_completion(_loading)


func save() -> void:
	var settings := ConfigFile.new()
	settings.load(VoiceLines.SETTINGS_PATH)
	settings.set_value("ses", "muzik", volume)
	settings.save(VoiceLines.SETTINGS_PATH)


func current_mood() -> StringName:
	if match_.local_fighter() == null:
		return &"menu"
	if not match_.warmup and not match_.over and match_.time_left < FINAL_SECONDS:
		return &"final"
	return &"battle"


func _process(delta: float) -> void:
	var duck := DUCK_DB if announcer.remaining() > 0.0 else 0.0
	if duck != _duck:
		_duck = move_toward(_duck, duck, (90.0 if duck < _duck else 20.0) * delta)
		volume = volume
	var next := current_mood()
	if next != mood:
		var before := mood
		mood = next
		# An own song simply goes on into the last minute.
		if before in [&"", &"menu"] or next == &"menu" or _songs.is_empty():
			_play_next()
	_finish_loading()
	if _loaded != null:
		if _player.playing and _player.volume_db > -30.0:
			_player.volume_db -= 36.0 * delta / FADE_SECONDS
			return
		_player.stream = _loaded
		_player.volume_db = 0.0
		_player.play()
		now_playing = _loaded_path
		_loaded = null


func _choices() -> PackedStringArray:
	if mood == &"menu":
		return _menu_songs
	return _songs


func _play_next() -> void:
	var songs := Array(_choices())
	if songs.size() > 1:
		songs.erase(now_playing)
	_wanted = BUILT_IN[mood] if songs.is_empty() else songs.pick_random()
	_loaded = null


## Long songs are read beside the game, so that nothing stutters.
func _finish_loading() -> void:
	if _loading >= 0:
		if not WorkerThreadPool.is_task_completed(_loading):
			return
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
		if _wanted.is_empty():
			if _loaded == null:
				_forget(_loaded_path)
		else:
			# Something else was asked for in the meantime.
			_loaded = null
	if _wanted.is_empty():
		return
	_loaded_path = _wanted
	_wanted = ""
	if _loaded_path.begins_with("res://"):
		var track: AudioStreamOggVorbis = load(_loaded_path)
		track.loop = true
		_loaded = track
	else:
		_loading = WorkerThreadPool.add_task(func() -> void: _loaded = OwnAudio.read(_loaded_path))


## A broken file is not tried again.
func _forget(path: String) -> void:
	push_warning("cannot play %s" % path.get_file())
	_menu_songs = _without(_menu_songs, path)
	_songs = _without(_songs, path)
	_play_next()


func _without(songs: PackedStringArray, path: String) -> PackedStringArray:
	return PackedStringArray(Array(songs).filter(func(song: String) -> bool: return song != path))
