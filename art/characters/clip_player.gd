class_name ClipPlayer
extends RefCounted
## Loads the CC0 recorded animation clips from art/animations/ and turns them into relative joint turns
## that any ActingModel character can wear for idle, running, and basic attacks.

const PACKS := [
	"res://art/animations/ual1.glb",
	"res://art/animations/ual2.glb",
	"res://art/animations/kaykit.glb",
]
const BONES := {
	"hips": ["pelvis", "DEF-hips", "hips"], "torso": ["spine_03", "DEF-spine.003", "chest"], "head": ["Head", "DEF-head", "head"],
	"arm_l": ["upperarm_l", "DEF-upper_arm.L", "upperarm.l"], "forearm_l": ["lowerarm_l", "DEF-forearm.L", "lowerarm.l"], "hand_l": ["hand_l", "DEF-hand.L", "hand.l"],
	"arm_r": ["upperarm_r", "DEF-upper_arm.R", "upperarm.r"], "forearm_r": ["lowerarm_r", "DEF-forearm.R", "lowerarm.r"], "hand_r": ["hand_r", "DEF-hand.R", "hand.r"],
	"leg_l": ["thigh_l", "DEF-thigh.L", "upperleg.l"], "shin_l": ["calf_l", "DEF-shin.L", "lowerleg.l"], "foot_l": ["foot_l", "DEF-foot.L", "foot.l"],
	"leg_r": ["thigh_r", "DEF-thigh.R", "upperleg.r"], "shin_r": ["calf_r", "DEF-shin.R", "lowerleg.r"], "foot_r": ["foot_r", "DEF-foot.R", "foot.r"],
	"index_r": ["index_01_r", "DEF-f_index.01.R", "handslot.r"], "pinky_r": ["pinky_01_r", "DEF-f_pinky.01.R", "handslot.r"],
	"index_l": ["index_01_l", "DEF-f_index.01.L", "handslot.l"], "pinky_l": ["pinky_01_l", "DEF-f_pinky.01.L", "handslot.l"],
}
const NEXT := {
	"arm_l": "forearm_l", "forearm_l": "hand_l", "arm_r": "forearm_r", "forearm_r": "hand_r",
	"leg_l": "shin_l", "shin_l": "foot_l", "leg_r": "shin_r", "shin_r": "foot_r",
}
## Their characters look along +Z, ours along -Z.
const TURN := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
## Stance (optional mixture: [clip, weight]) and blows: [clip, speed, mirrored, heavy].
## `keep`: right arm rests as the character code poses it (e.g. axe on shoulder).
## `both`: left hand holds the right weapon too. `front`: that weapon is kept before the chest.
## `level`: how strongly the head stays upright, 0 to 1.
const CAST := {
	"windy": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "blows": [["Sword_Regular_A", 1.5, false, false], ["Sword_Regular_A", 1.5, true, false], ["Sword_Regular_C", 1.6, false, true]]},
	"bulli": {"stance": "Idle_Loop", "keep": true, "both": true, "blows": [["2H_Melee_Attack_Chop", 1.0, false, false], ["TreeChopping_Loop", 1.0, false, false], ["2H_Melee_Attack_Spin", 1.0, false, true]]},
	"foxi": {"hook": true, "stance": "Sword_Idle", "blows": [["Sword_Regular_B", 1.3, false, false], ["Melee_Hook", 1.2, false, false], ["OverhandThrow", 1.25, false, true]]},
	"fismo": {"stance": "Sword_Idle", "both": true, "front": true, "level": 0.85, "blows": [["2H_Melee_Attack_Slice", 1.15, false, false], ["Sword_Regular_B", 1.1, false, false], ["2H_Melee_Attack_Spinning", 1.1, false, true]]},
	"morvi": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "blows": [["Punch_Cross", 1.4, false, false], ["Punch_Cross", 1.4, true, false], ["Sword_Attack", 1.4, true, true]]},
	"drak": {"stance": "Zombie_Idle_Loop", "mix": ["Idle_Loop", 0.7], "blows": [["Melee_Hook", 1.1, false, false], ["Melee_Hook", 1.1, true, false], ["Zombie_Scratch", 1.2, false, true]]},
	"zappi": {"stance": "Sword_Idle", "blows": [["OverhandThrow", 1.5, false, false], ["Punch_Cross", 1.3, false, false], ["Sword_Regular_C", 1.4, false, true]]},
	"hanz": {"stance": "Sword_Idle", "blows": [["Sword_Regular_A", 1.3, false, false], ["Sword_Regular_B", 1.3, false, false], ["Sword_Attack", 1.3, false, true]]},
	"shad": {"stance": "Crouch_Idle_Loop", "mix": ["Sword_Idle", 0.72], "level": 0.85, "blows": [["Sword_Regular_B", 1.4, true, false], ["Sword_Regular_A", 1.4, true, false], ["Sword_Dash_RM", 1.3, false, true]]},
}

const FADE := 0.14

static var _holder: Node3D
static var _sources: Array[ClipPlayer] = []
static var _loaded := false

var player: AnimationPlayer
var skeleton: Skeleton3D
var root: Node3D
var _index := {}
var _rest := {}
var _grip := {}
var _peaks := {}
var _paces := {}
var slotted := false


static func has_cast(key: String) -> bool:
	return CAST.has(key)


static func ensure_loaded() -> bool:
	if _loaded and is_instance_valid(_holder) and _holder.is_inside_tree():
		return not _sources.is_empty()
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return false
	if not is_instance_valid(_holder):
		_holder = Node3D.new()
		_holder.name = "ClipPlayerHolder"
		_holder.visible = false
		loop.root.add_child.call_deferred(_holder)
		return false
	if not _holder.is_inside_tree():
		return false
	_loaded = true
	_sources.clear()
	for path: String in PACKS:
		if not ResourceLoader.exists(path):
			continue
		var packed := ResourceLoader.load(path) as PackedScene
		if packed == null:
			continue
		var src := ClipPlayer.new(packed, _holder)
		if src.player != null and src.skeleton != null:
			_sources.append(src)
	return not _sources.is_empty()


static func source_for(clip: String) -> ClipPlayer:
	if not ensure_loaded():
		return null
	for src in _sources:
		if src.player.has_animation(clip):
			return src
	return null


static func mix(a: Dictionary, b: Dictionary, weight: float) -> Dictionary:
	if a.is_empty():
		return b
	if b.is_empty():
		return a
	var result := {}
	for part: String in a:
		result[part] = lerp(a[part], b[part], weight) if part in ["at", "floor"] else (a[part] as Quaternion).slerp(b[part], weight)
	return result


static func sample_stance(key: String, idle_time: float) -> Dictionary:
	var cast: Dictionary = CAST[key]
	var clip: String = cast.stance
	var src := source_for(clip)
	if src == null:
		return {}
	var anim := src.player.get_animation(clip)
	var pose := src.pose(clip, fposmod(idle_time, anim.length), false)
	if cast.has("mix"):
		var mix_clip: String = cast.mix[0]
		var other := source_for(mix_clip)
		if other != null:
			var other_anim := other.player.get_animation(mix_clip)
			pose = mix(pose, other.pose(mix_clip, fposmod(idle_time, other_anim.length), false), cast.mix[1])
	return pose


static func sample_run(speed: float, phase_time: float) -> Dictionary:
	var clip := "Sprint_Loop" if speed > 10.5 else "Jog_Fwd_Loop"
	var src := source_for(clip)
	if src == null:
		return {}
	var anim := src.player.get_animation(clip)
	var rate := clampf(speed / maxf(src.pace(clip), 0.1), 0.7, 1.7)
	return src.pose(clip, fposmod(phase_time * rate, anim.length), false)


## The strike meets `impact_time`; what is left of the clip fills the rest of `duration`, so that no blow ends halfway.
static func sample_attack(key: String, blow_index: int, attack_time: float, impact_time: float, duration: float) -> Dictionary:
	var cast: Dictionary = CAST[key]
	var blow: Array = cast.blows[clampi(blow_index, 0, cast.blows.size() - 1)]
	var clip: String = blow[0]
	var src := source_for(clip)
	if src == null:
		return {}
	var speed: float = blow[1]
	var mirrored: bool = blow[2]
	var heavy: bool = blow[3]
	var anim := src.player.get_animation(clip)
	var peak := src.peak(clip)
	var lead := minf(peak / speed, impact_time)
	var at := peak - (impact_time - attack_time) * speed
	if at < peak - lead * speed:
		at = peak - lead * speed
	if attack_time > impact_time:
		# Some recordings stop at the end of the strike; the way back is a clip of its own.
		var back := clip + "_Rec"
		var tail := src.player.get_animation(back).length if src.player.has_animation(back) else 0.0
		var last := peak + anim.length * 0.6 if clip.ends_with("Loop") else anim.length + tail
		var share := clampf((attack_time - impact_time) / maxf(duration - impact_time, 0.01), 0.0, 1.0)
		# Leaves the strike at the pace it arrived with and settles towards the end.
		var start_rate := clampf(speed * (duration - impact_time) / maxf(last - peak, 0.01), 1.0, 3.0)
		var eased := ((start_rate - 2.0) * share * share + (3.0 - 2.0 * start_rate) * share + start_rate) * share
		at = lerpf(peak, last, clampf(eased, 0.0, 1.0))
		if tail > 0.0 and at > anim.length:
			return src.pose(back, at - anim.length, mirrored)
	at = fposmod(at, anim.length) if clip.ends_with("Loop") else clampf(at, 0.0, anim.length)
	return src.pose(clip, at, mirrored)


func _init(packed: PackedScene, parent: Node) -> void:
	root = packed.instantiate() as Node3D
	if root == null:
		return
	root.visible = false
	parent.add_child(root)
	var players := root.find_children("*", "AnimationPlayer", true, false)
	var skeletons := root.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or skeletons.is_empty():
		return
	player = players[0]
	skeleton = skeletons[0]
	for part: String in BONES:
		for bone: String in BONES[part]:
			for name_: String in [bone, bone.replace(".", "_"), bone.replace(".", "")]:
				var idx := skeleton.find_bone(name_)
				if idx >= 0:
					_index[part] = idx
		if not _index.has(part):
			player = null
			return
		_rest[part] = _lead() * skeleton.get_bone_global_rest(_index[part])
	slotted = _index.index_r == _index.pinky_r
	for s: String in ["_l", "_r"]:
		if slotted:
			_grip[s] = (_rest["index" + s].basis as Basis).orthonormalized()
			continue
		var hand: Vector3 = _rest["hand" + s].origin
		var up: Vector3 = (_rest["index" + s].origin - _rest["pinky" + s].origin).normalized()
		var reach: Vector3 = (_rest["index" + s].origin + _rest["pinky" + s].origin) * 0.5 - hand
		reach = (reach - up * reach.dot(up)).normalized()
		_grip[s] = Basis(up.cross(-reach), up, -reach)


func _lead() -> Transform3D:
	return Transform3D(TURN, Vector3.ZERO) * (root.global_transform.affine_inverse() * skeleton.global_transform)


func pose(clip: String, time: float, mirrored := false) -> Dictionary:
	var found := player.get_animation(clip)
	player.play(clip)
	player.seek(clampf(time, 0.0, found.length), true)
	var at := {}
	for part: String in _index:
		at[part] = _lead() * skeleton.get_bone_global_pose(_index[part])
	var turn := {}
	for part: String in ["hips", "torso", "head", "foot_l", "foot_r"]:
		turn[part] = _change(at, part)
	for part: String in NEXT:
		var way: Vector3 = (_rest[NEXT[part]].origin - _rest[part].origin).normalized()
		turn[part] = _change(at, part) * Basis(Quaternion(Vector3.DOWN, way))
	var result := {}
	result.hips = _q(turn.hips)
	result.torso = _q(turn.hips.inverse() * turn.torso)
	result.head = _q(turn.torso.inverse() * turn.head)
	for s: String in ["_l", "_r"]:
		result["arm" + s] = _q(turn.torso.inverse() * turn["arm" + s])
		result["forearm" + s] = _q(turn["arm" + s].inverse() * turn["forearm" + s])
		result["leg" + s] = _q(turn.hips.inverse() * turn["leg" + s])
		result["shin" + s] = _q(turn["leg" + s].inverse() * turn["shin" + s])
		result["foot" + s] = _q(turn["shin" + s].inverse() * turn["foot" + s])
		result["weapon" + s] = _q(turn["forearm" + s].inverse() * _change(at, "hand" + s) * _grip[s])
	result.at = (at.hips.origin as Vector3) / _rest.hips.origin.y
	result.floor = (minf(at.foot_l.origin.y, at.foot_r.origin.y) - _rest.foot_l.origin.y) / _rest.hips.origin.y
	if not mirrored:
		return result
	var other := {"floor": result.floor, "at": result.at * Vector3(-1.0, 1.0, 1.0)}
	for part: String in result:
		if result[part] is Quaternion:
			var q: Quaternion = result[part]
			var to := part
			if part.ends_with("_l"):
				to = part.trim_suffix("_l") + "_r"
			elif part.ends_with("_r"):
				to = part.trim_suffix("_r") + "_l"
			other[to] = Quaternion(q.x, -q.y, -q.z, q.w)
	return other


func peak(clip: String) -> float:
	if not _peaks.has(clip):
		var best := 0.0
		var before := Vector3.ZERO
		_peaks[clip] = 0.0
		for i in range(2, floori(player.get_animation(clip).length * 30.0)):
			player.play(clip)
			player.seek(i / 30.0, true)
			var hand := _lead() * skeleton.get_bone_global_pose(_index.foot_r if "Kick" in clip else _index.hand_r)
			var turn: Basis = hand.basis.orthonormalized() * (_rest.hand_r.basis as Basis).orthonormalized().inverse() * _grip["_r"]
			var tip := hand.origin + turn.y * 0.5
			if i > 2 and tip.distance_to(before) > best:
				best = tip.distance_to(before)
				_peaks[clip] = (i - 0.5) / 30.0
			before = tip
	return _peaks[clip]


func pace(clip: String) -> float:
	if not _paces.has(clip):
		var best := 0.0
		var before := Vector3.ZERO
		var length := player.get_animation(clip).length
		player.play(clip)
		for i in 60:
			player.seek(length * i / 60.0, true)
			var foot: Vector3 = (_lead() * skeleton.get_bone_global_pose(_index.foot_l)).origin
			if i > 0:
				best = maxf(best, (foot.z - before.z) / (length / 60.0))
			before = foot
		_paces[clip] = best / _rest.hips.origin.y * 0.918
	return _paces[clip]


func _change(at: Dictionary, part: String) -> Basis:
	return (at[part].basis as Basis).orthonormalized() * (_rest[part].basis as Basis).orthonormalized().inverse()


static func _q(basis: Basis) -> Quaternion:
	return basis.orthonormalized().get_rotation_quaternion()
