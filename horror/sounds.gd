class_name HorrorSounds
extends RefCounted
## The sounds of the first slice, computed instead of recorded.

const RATE := 22050

static var _made: Dictionary = {}


static func get_sound(sound: StringName) -> AudioStreamWAV:
	if not _made.has(sound):
		_made[sound] = _make(sound)
	return _made[sound]


static func _make(sound: StringName) -> AudioStreamWAV:
	var random := RandomNumberGenerator.new()
	random.seed = hash(sound)
	match sound:
		&"chain":
			# Struck iron: a few partials that do not fit together.
			return _wave(0.9, func(t: float) -> float:
				return exp(-t * 6.0) * (sin(TAU * 820.0 * t) + sin(TAU * 1370.0 * t) * 0.7 + sin(TAU * 2210.0 * t) * 0.5) * 0.32)
		&"ring":
			return _wave(2.2, func(t: float) -> float:
				return exp(-t * 2.0) * (sin(TAU * 1180.0 * t) + sin(TAU * 1760.0 * t) * 0.8 + sin(TAU * 3020.0 * t) * 0.4) * 0.42)
		&"growl":
			return _wave(0.7, func(t: float) -> float:
				return sin(PI * t / 0.7) * (fmod(t * 62.0, 1.0) - 0.5) * (0.7 + 0.3 * sin(TAU * 23.0 * t)) * 0.9 + random.randf_range(-0.06, 0.06))
		&"scream":
			return _wave(1.3, func(t: float) -> float:
				var pitch := 640.0 - t * 180.0 + sin(TAU * 11.0 * t) * 40.0
				return sin(PI * t / 1.3) * (sin(TAU * pitch * t) * 0.35 + random.randf_range(-0.2, 0.2)))
		&"stinger":
			return _wave(1.0, func(t: float) -> float:
				return exp(-t * 3.0) * (sin(TAU * 233.0 * t) + sin(TAU * 247.0 * t) + random.randf_range(-0.8, 0.8)) * 0.3)
		&"heart":
			return _wave(1.0, func(t: float) -> float:
				var first := exp(-t * 22.0)
				var second := exp(-(t - 0.28) * 22.0) if t > 0.28 else 0.0
				return (first + second * 0.7) * sin(TAU * 52.0 * t) * 0.9)
		&"step":
			return _wave(0.16, func(t: float) -> float:
				return exp(-t * 34.0) * random.randf_range(-0.5, 0.5))
		&"swing":
			return _wave(0.22, func(t: float) -> float:
				return sin(PI * t / 0.22) * random.randf_range(-0.22, 0.22))
		&"siren":
			return _wave(3.0, func(t: float) -> float:
				return sin(TAU * (520.0 * t - 46.0 * cos(TAU * t / 1.5))) * 0.4)
		&"drone":
			return _wave(4.0, func(t: float) -> float:
				return (sin(TAU * 41.0 * t) + sin(TAU * 43.25 * t)) * 0.16 + random.randf_range(-0.012, 0.012), true)
	return _wave(0.1, func(_t: float) -> float: return 0.0)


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
