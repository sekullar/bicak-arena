class_name VoiceLines
extends Node
## Short dry remarks of the characters. The host picks the line, so that everybody hears the same one.

const NAMES: PackedStringArray = ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]
## Characters without recordings yet.
const SILENT: PackedInt32Array = [7, 8]
const TAKES := {&"ult": 4, &"kill": 7, &"death": 3, &"pick": 1}
## One fighter speaks at most this often.
const PAUSE_SECONDS := 6.0
const MAX_VOICES := 3
## A remark about a kill is dropped when the announcer talks longer than this.
const LONGEST_WAIT := 3.0
## After a kill either the killer or the victim has the last word.
const KILLER_SPEAKS := 0.65
const BUS := &"Voice"
const SETTINGS_PATH := "user://ses.cfg"

@export var match_: Match
@export var abilities: Abilities
@export var announcer: Announcer

## 0 is silent, 1 is full volume.
var volume := 1.0:
	set(value):
		volume = clampf(value, 0.0, 1.0)
		var bus := AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_mute(bus, volume < 0.01)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.01)))

## Host: time of the last remark by fighter id, and the last take by character and occasion.
var _spoke_at: Dictionary[int, float] = {}
var _last_take: Dictionary[String, int] = {}
var _playing: Array[Node] = []
var _own_character := -1
## Every line, loaded once so that nothing stutters during a fight.
var _streams: Dictionary[String, AudioStream] = {}


func _ready() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	for character in NAMES.size():
		if character in SILENT:
			continue
		for occasion: StringName in TAKES:
			for take: int in TAKES[occasion]:
				var path := path_of(character, occasion, take + 1)
				_streams[path] = load(path)
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	volume = float(settings.get_value("ses", "laflar", 1.0))
	abilities.ultimate_used.connect(func(fighter: Fighter) -> void: _remark(fighter, &"ult"))
	match_.fighter_died.connect(_on_died)
	match_.fighter_respawned.connect(_greet)
	match_.registered.connect(func() -> void: _greet(match_.local_fighter()))
	match_.session_reset.connect(_forget)


func save() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	settings.set_value("ses", "laflar", volume)
	settings.save(SETTINGS_PATH)


func _forget() -> void:
	_spoke_at.clear()
	_own_character = -1


## Only the player hears who was picked.
func _greet(fighter: Fighter) -> void:
	if fighter == null or fighter != match_.local_fighter() or fighter.character == _own_character:
		return
	_own_character = fighter.character
	_play(fighter, &"pick", 1, true)


func _on_died(victim: Fighter, attacker: Fighter) -> void:
	if not multiplayer.is_server():
		return
	if attacker != null and attacker != victim and randf() < KILLER_SPEAKS and _remark(attacker, &"kill", victim):
		return
	_remark(victim, &"death")


## Host: false when the fighter spoke a moment ago. With a `listener` only the two of them hear it.
func _remark(fighter: Fighter, occasion: StringName, listener: Fighter = null) -> bool:
	if fighter.character in SILENT or not multiplayer.is_server() or match_.clock() < _spoke_at.get(fighter.id, -INF) + PAUSE_SECONDS:
		return false
	_spoke_at[fighter.id] = match_.clock()
	var take := _next_take(fighter.character, occasion)
	if listener == null:
		_say.rpc(fighter.id, occasion, take, false)
		return true
	for hearer: Fighter in [fighter, listener]:
		if hearer.id == 1:
			_say(fighter.id, occasion, take, true)
		elif hearer.id > 1:
			_say.rpc_id(hearer.id, fighter.id, occasion, take, true)
	return true


## Never the same line twice in a row.
func _next_take(character: int, occasion: StringName) -> int:
	var key := "%d%s" % [character, occasion]
	var count: int = TAKES[occasion]
	var last: int = _last_take.get(key, 0)
	var take := randi_range(1, count)
	if take == last:
		take = take % count + 1
	_last_take[key] = take
	return take


@rpc("authority", "call_local", "reliable")
func _say(id: int, occasion: StringName, take: int, close: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or take < 1 or take > TAKES.get(occasion, 0):
		return
	if occasion == &"kill" and fighter == match_.local_fighter():
		# The announcer speaks first; the death itself is known a moment later.
		await get_tree().process_frame
		var wait := announcer.remaining()
		if wait > LONGEST_WAIT:
			return
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
	if is_instance_valid(fighter) and match_.fighters.get(id) == fighter:
		_play(fighter, occasion, take, close or fighter == match_.local_fighter())


static func path_of(character: int, occasion: StringName, take: int) -> String:
	return "res://audio/voice/%s_%s%d.ogg" % [NAMES[character], occasion, take]


## `close` remarks sound the same everywhere, the others come from the speaker.
func _play(fighter: Fighter, occasion: StringName, take: int, close: bool) -> void:
	_playing = _playing.filter(func(node: Variant) -> bool: return is_instance_valid(node))
	if volume < 0.01 or _playing.size() >= MAX_VOICES or fighter.character in SILENT:
		return
	var stream := _streams[path_of(fighter.character, occasion, take)]
	var player: Node
	if close:
		var flat := AudioStreamPlayer.new()
		flat.volume_db = -3.0
		player = flat
	else:
		var placed := AudioStreamPlayer3D.new()
		placed.unit_size = 14.0
		placed.max_db = 0.0
		placed.max_distance = 60.0
		player = placed
	player.stream = stream
	player.bus = BUS
	player.finished.connect(player.queue_free)
	match_.add_child(player)
	if player is AudioStreamPlayer3D:
		player.global_position = (fighter.visual.global_position if fighter.visual != null else fighter.global_position) + Vector3.UP * 1.6
	player.play()
	_playing.append(player)
