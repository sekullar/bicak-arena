class_name HorrorSounds
extends RefCounted
## The sounds of the mode, mixed from recordings by tools/make_horror_sounds.py and make_fiend_sounds.py; only the siren is computed.

const RATE := 22050

static var _made: Dictionary = {}

## How many takes of each recorded sound there are.
const TAKES := {"step": 5, "paw": 4, "growl": 3, "roar": 3, "bite": 4, "howl": 2, "breath": 1, "scream": 3,
		"swing": 3, "crystal": 4, "shatter": 2, "chain": 3, "ring": 1, "heart": 1, "drone": 1, "stinger": 1,
		"whisper": 2, "hiss": 2, "shriek": 2, "creak": 2, "snap": 4, "click": 1, "gasp": 2, "gate": 1, "hum": 1, "gurgle": 2, "squeal": 2, "flesh": 2, "splat": 3}
const LOOPS := ["breath", "heart", "drone", "hum"]
const HALL := &"Horror Hall"
const GUARD := "Horror Guard"


## The bus of everything that sounds in the building: bare tiled corridors.
static func hall() -> StringName:
	if AudioServer.get_bus_index(HALL) < 0:
		OwnAudio.make_bus(HALL)
		var echo := AudioEffectReverb.new()
		echo.room_size = 0.62
		echo.damping = 0.55
		echo.spread = 0.8
		echo.hipass = 0.12
		echo.predelay_msec = 28.0
		echo.dry = 1.0
		echo.wet = 0.2
		AudioServer.add_bus_effect(AudioServer.get_bus_index(HALL), echo)
	return HALL


## Between everything of the mode and the ears: screams, bites and music fall together in a catch, and on headphones
## that crackles and hurts. Only while the mode is open.
static func guard(on: bool) -> void:
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i).resource_name == GUARD:
			AudioServer.remove_bus_effect(0, i)
	if not on:
		return
	var press := AudioEffectCompressor.new()
	press.resource_name = GUARD
	# It presses about twice as hard as its ratio says: with 3 a catch became quieter than a walk.
	press.threshold = -12.0
	press.ratio = 1.2
	press.attack_us = 1500.0
	press.release_ms = 220.0
	AudioServer.add_bus_effect(0, press)
	var end := AudioEffectHardLimiter.new()
	end.resource_name = GUARD
	end.ceiling_db = -1.5
	AudioServer.add_bus_effect(0, end)


static func get_sound(sound: StringName) -> AudioStream:
	if not _made.has(sound):
		var name := String(sound)
		if LOOPS.has(name):
			_made[sound] = _loop(name)
		elif TAKES.has(name):
			_made[sound] = _recorded(name, TAKES[name])
		else:
			_made[sound] = _siren()
	return _made[sound]


## Loads everything once, so that nothing stalls the game in the middle of a hunt.
static func warm_up() -> void:
	for name: String in TAKES:
		get_sound(StringName(name))
	get_sound(&"siren")


static func _siren() -> AudioStreamWAV:
	return _wave(3.0, func(t: float) -> float:
		return sin(TAU * (520.0 * t - 46.0 * cos(TAU * t / 1.5))) * 0.4)


static func _loop(prefix: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load("res://horror/audio/%s_1.wav" % prefix).duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


## One of several takes each time, never quite at the same pitch and volume.
static func _recorded(prefix: String, count: int) -> AudioStreamRandomizer:
	var stream := AudioStreamRandomizer.new()
	stream.random_pitch = 1.08
	stream.random_volume_offset_db = 2.0
	for i in count:
		stream.add_stream(i, load("res://horror/audio/%s_%d.wav" % [prefix, i + 1]))
	return stream


static func _wave(seconds: float, sample: Callable, loop := false) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(sample.call(float(i) / RATE), -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream
