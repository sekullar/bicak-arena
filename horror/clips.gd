class_name HorrorClips
extends RefCounted
## Ready-made movements laid over the pose the code gives a skeleton. The clips come from
## tools/models/retarget.py and carry no mesh: only how each bone turns, by name.
## Several files may be given; a later one replaces the clips it shares a name with.
## Every clip has a weight that eases towards what is wanted; what the weights leave over stays with
## the code's own pose, so one hands over to the other without a seam.

## Share of a cycle a foot is down, to turn the reach of a stride into ground covered.
const DOWN := {"walk": 0.6, "jog": 0.4, "sprint": 0.32, "crouch_walk": 0.6, "gallop": 0.3, "run": 0.35}
## Clips that run once and stay on their last pose.
const ONCE := ["hit", "hit_gut", "death", "leap", "swipe", "punch", "pounce", "maul", "mauled", "lifted", "embraced", "embrace", "slash", "slash_left"]
## Clips whose rise the game already gives the body.
const AIRBORNE := ["leap", "pounce"]

var _skeleton: Skeleton3D
var _animations: Dictionary = {}
## name -> {bone index -> track}, one for turns and one for places.
var _turns: Dictionary = {}
var _places: Dictionary = {}
var _strides: Dictionary = {}
var _weights: Dictionary = {}
var _phase := 0.0
var _clock := 0.0


func _init(skeleton: Skeleton3D, paths: Array, size: float) -> void:
	_skeleton = skeleton
	for path: String in paths:
		_read(path)
	for name: String in DOWN:
		# The witch has no feet to measure by.
		if _animations.has(name) and skeleton.find_bone("foot_L") >= 0:
			_strides[name] = _measure(name, size)


func _read(path: String) -> void:
	var scene: Node = (load(path) as PackedScene).instantiate()
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for name: String in player.get_animation_list():
		var animation := player.get_animation(name)
		_animations[name] = animation
		_turns[name] = {}
		_places[name] = {}
		for track in animation.get_track_count():
			var at := animation.track_get_path(track)
			var bone := _skeleton.find_bone(at.get_concatenated_subnames() if at.get_subname_count() > 0
					else at.get_name(at.get_name_count() - 1))
			if bone < 0:
				continue
			if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				_turns[name][bone] = track
			elif animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
				_places[name][bone] = track
	scene.free()


func has(name: String) -> bool:
	return _animations.has(name)


## One clip and nothing else, from this frame on.
func begin(name: String) -> void:
	for other: String in _animations:
		_weights[other] = 1.0 if other == name else 0.0


func length(name: String) -> float:
	return _animations[name].length


## Ground one cycle covers, from how far a foot travels in it.
func _measure(name: String, size: float) -> float:
	var foot := _skeleton.find_bone("foot_L")
	var near := 1e9
	var far := -1e9
	var length: float = _animations[name].length
	for i in 24:
		_skeleton.reset_bone_poses()
		_lay(name, length * i / 24.0)
		var z := _skeleton.get_bone_global_pose(foot).origin.z
		near = minf(near, z)
		far = maxf(far, z)
	_skeleton.reset_bone_poses()
	return maxf((far - near) * size / DOWN[name], 0.6)


## Eases the weights towards `wanted` (clip -> 0..1) and lays the mix over the current pose.
## `once` gives the time, 0..1, of clips that do not cycle. Returns how much the clips rule.
func apply(wanted: Dictionary, speed: float, once: Dictionary, delta: float) -> float:
	_clock += delta
	var stride := 0.0
	var moving := 0.0
	for name: String in _animations:
		var goal: float = wanted.get(name, 0.0)
		var now: float = lerpf(_weights.get(name, 0.0), goal, 1.0 - exp(-(20.0 if name in ONCE else 9.0) * delta))
		_weights[name] = now
		if _strides.has(name):
			stride += _strides[name] * now
			moving += now
	if moving > 0.01:
		_phase = fposmod(_phase + delta * speed / (stride / moving), 1.0)

	var total := 0.0
	for name: String in _animations:
		var weight: float = _weights[name]
		if weight < 0.01:
			continue
		total += weight
	if total < 0.01:
		return 0.0
	# The mix first, then over the code's pose by how much it amounts to.
	var turns: Dictionary = {}
	var places: Dictionary = {}
	var so_far := 0.0
	for name: String in _animations:
		var weight: float = _weights[name]
		if weight < 0.01:
			continue
		var animation: Animation = _animations[name]
		var time: float
		if once.has(name):
			time = clampf(once[name], 0.0, 0.999) * animation.length
		elif _strides.has(name):
			time = _phase * animation.length
		else:
			time = fmod(_clock, animation.length)
		so_far += weight
		var share := weight / so_far
		for bone in _skeleton.get_bone_count():
			# Fingers are the code's: the clips know nothing of them.
			if _skeleton.get_bone_name(bone).begins_with("finger"):
				continue
			var turn := _turn_at(name, bone, time)
			turns[bone] = turn if not turns.has(bone) else (turns[bone] as Quaternion).slerp(turn, share)
			if _places[name].has(bone):
				var place := animation.position_track_interpolate(_places[name][bone], time)
				if name in AIRBORNE:
					# The game already lifts the whole body along its arc. Mixamo's pounce sets off from a
					# crouch, so it may rise no higher than it starts.
					var ceiling := _skeleton.get_bone_rest(bone).origin.y
					if name == "pounce":
						ceiling = animation.position_track_interpolate(_places[name][bone], 0.0).y
					place.y = minf(place.y, ceiling)
				places[bone] = place if not places.has(bone) else (places[bone] as Vector3).lerp(place, share)
	var rule := minf(total, 1.0)
	for bone: int in turns:
		_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(turns[bone], rule))
	for bone: int in places:
		_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_pose_position(bone).lerp(places[bone], rule))
	return rule


func _turn_at(name: String, bone: int, time: float) -> Quaternion:
	if _turns[name].has(bone):
		return (_animations[name] as Animation).rotation_track_interpolate(_turns[name][bone], time)
	return _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()


func _lay(name: String, time: float) -> void:
	for bone: int in _turns[name]:
		_skeleton.set_bone_pose_rotation(bone, _turn_at(name, bone, time))
	for bone: int in _places[name]:
		_skeleton.set_bone_pose_position(bone, (_animations[name] as Animation).position_track_interpolate(_places[name][bone], time))
