extends "res://art/weapons/windy_viewmodel.gd"
## Windy's own cuts on a slower clock: drawn back in sight, held for a moment, thrown through in a few frames, held
## at the end and brought home. The way of the hands stays the same. For comparison only.

## Keys of [seconds, moment of the original motion]. The original quick cut is drawn back at 0.028, hits at 0.06 and
## ends at 0.50; the heavy one is drawn back at 0.155, hits at 0.22 and ends at 0.90.
const PACES := {
	"b": {
		"quick": [[0.0, 0.0], [0.075, 0.024], [0.118, 0.031], [0.15, 0.06], [0.183, 0.105], [0.235, 0.152], [0.33, 0.178], [0.62, 0.50]],
		"heavy": [[0.0, 0.0], [0.17, 0.13], [0.305, 0.162], [0.38, 0.22], [0.43, 0.29], [0.53, 0.39], [0.66, 0.43], [1.25, 0.90]],
	},
	"c": {
		"quick": [[0.0, 0.0], [0.13, 0.024], [0.215, 0.031], [0.25, 0.06], [0.285, 0.105], [0.35, 0.154], [0.54, 0.182], [1.0, 0.50]],
		"heavy": [[0.0, 0.0], [0.23, 0.13], [0.42, 0.162], [0.50, 0.22], [0.55, 0.29], [0.67, 0.39], [0.86, 0.43], [1.6, 0.90]],
	},
}

var pace := "b"
var _clock := 0.0


func _keys() -> Array:
	return PACES[pace]["heavy" if _attack_heavy else "quick"]


## Seconds until the blow lands.
func hit_after(heavy: bool) -> float:
	return PACES[pace]["heavy" if heavy else "quick"][3][0]


## Moment of the original motion at `seconds`. The speed never jumps and never turns back.
func _moment(seconds: float) -> float:
	var keys := _keys()
	var last := keys.size() - 1
	if seconds >= keys[last][0]:
		return keys[last][1] + seconds - keys[last][0]
	var i := 1
	while seconds > keys[i][0]:
		i += 1
	var length: float = keys[i][0] - keys[i - 1][0]
	var x: float = (seconds - keys[i - 1][0]) / length
	var x2 := x * x
	var x3 := x2 * x
	return keys[i - 1][1] * (2.0 * x3 - 3.0 * x2 + 1.0) + keys[i][1] * (3.0 * x2 - 2.0 * x3) \
			+ length * (_speed_at(keys, i - 1) * (x3 - 2.0 * x2 + x) + _speed_at(keys, i) * (x3 - x2))


func _speed_at(keys: Array, i: int) -> float:
	if i == 0:
		return (keys[1][1] - keys[0][1]) / (keys[1][0] - keys[0][0])
	if i == keys.size() - 1:
		return 0.6
	var before: float = (keys[i][1] - keys[i - 1][1]) / (keys[i][0] - keys[i - 1][0])
	var after: float = (keys[i + 1][1] - keys[i][1]) / (keys[i + 1][0] - keys[i][0])
	return 2.0 * before * after / (before + after)


func play_attack(heavy: bool) -> void:
	super(heavy)
	_clock = 0.0
	_settle_length = hit_after(heavy) * 0.6


func play_impact(freeze_seconds: float) -> void:
	super(freeze_seconds)
	if _attack_active:
		_clock = hit_after(_attack_heavy)


func _process(delta: float) -> void:
	if _attack_active and _freeze_left <= 0.0:
		_clock += delta
		_attack_time = _moment(_clock) - delta
	super(delta)


## Bell around the moment the hands are drawn back.
func _drawn(time: float) -> float:
	var hit := _get_impact_time(_attack_heavy)
	return sin(PI * clampf(time / hit, 0.0, 1.0))


func _cut_hand(side: float, time: float) -> Transform3D:
	var pose := super(side, time)
	# Drawn back in sight: a little away from the eye, inside the picture. The cut carries further through.
	var back := _drawn(time)
	var through := smoothstep(0.06, 0.15, time) * (1.0 - smoothstep(0.17, 0.32, time))
	var way := (super(side, 0.105).origin - super(side, 0.028).origin).normalized()
	var at := pose.origin + Vector3(0.0, 0.0, -0.11)
	at.x = clampf(at.x, at.z * 0.98, -at.z * 0.98)
	at.y = clampf(at.y, at.z * 0.62, -at.z * 0.55)
	pose.origin = pose.origin.lerp(at, minf(back * 1.25, 1.0)) + way * 0.035 * through
	return pose


func _camera_pose(time: float) -> Vector3:
	# The body leans away before it throws itself into the cut.
	var usual := super(time) * 1.5
	var into := super(0.24 if _attack_heavy else 0.08)
	return usual - into * 0.7 * _drawn(time) * (1.0 - smoothstep(0.75, 1.0, time / _get_impact_time(_attack_heavy)))
