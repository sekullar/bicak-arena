extends RefCounted
## Reads the poses of a recorded clip from a .glb outside the project, turned into directions that any of our
## characters can take over.

const BONES := {
	"hips": ["pelvis", "DEF-hips", "hips"], "torso": ["spine_03", "DEF-spine.003", "chest"], "head": ["Head", "DEF-head", "head"],
	"arm_l": ["upperarm_l", "DEF-upper_arm.L", "upperarm.l"], "forearm_l": ["lowerarm_l", "DEF-forearm.L", "lowerarm.l"], "hand_l": ["hand_l", "DEF-hand.L", "hand.l"],
	"arm_r": ["upperarm_r", "DEF-upper_arm.R", "upperarm.r"], "forearm_r": ["lowerarm_r", "DEF-forearm.R", "lowerarm.r"], "hand_r": ["hand_r", "DEF-hand.R", "hand.r"],
	"leg_l": ["thigh_l", "DEF-thigh.L", "upperleg.l"], "shin_l": ["calf_l", "DEF-shin.L", "lowerleg.l"], "foot_l": ["foot_l", "DEF-foot.L", "foot.l"],
	"leg_r": ["thigh_r", "DEF-thigh.R", "upperleg.r"], "shin_r": ["calf_r", "DEF-shin.R", "lowerleg.r"], "foot_r": ["foot_r", "DEF-foot.R", "foot.r"],
	"index_r": ["index_01_r", "DEF-f_index.01.R", "handslot.r"], "pinky_r": ["pinky_01_r", "DEF-f_pinky.01.R", "handslot.r"],
	"index_l": ["index_01_l", "DEF-f_index.01.L", "handslot.l"], "pinky_l": ["pinky_01_l", "DEF-f_pinky.01.L", "handslot.l"],
}
const NEXT := {"arm_l": "forearm_l", "forearm_l": "hand_l", "arm_r": "forearm_r", "forearm_r": "hand_r", "leg_l": "shin_l", "shin_l": "foot_l", "leg_r": "shin_r", "shin_r": "foot_r"}
## Their characters look along +Z, ours along -Z.
const TURN := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))

var player: AnimationPlayer
var skeleton: Skeleton3D
var root: Node3D
var _index := {}
var _rest := {}
var _grip := {}
var _peaks := {}
var _edges := {}
## Whether the weapon has a joint of its own.
var slotted := false


func _init(path: String, parent: Node) -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert(document.append_from_file(path, state) == OK)
	root = document.generate_scene(state)
	root.visible = false
	parent.add_child(root)
	player = root.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = root.find_children("*", "Skeleton3D", true, false)[0]
	for part: String in BONES:
		for bone: String in BONES[part]:
			for name_: String in [bone, bone.replace(".", "_"), bone.replace(".", "")]:
				if skeleton.find_bone(name_) >= 0:
					_index[part] = skeleton.find_bone(name_)
		if not _index.has(part):
			print("MISSING ", part)
			for i in skeleton.get_bone_count():
				print(skeleton.get_bone_name(i))
			return
		_rest[part] = _lead() * skeleton.get_bone_global_rest(_index[part])
	slotted = _index.index_r == _index.pinky_r
	for s: String in ["_l", "_r"]:
		if slotted:
			# This skeleton has a joint for the weapon, which stands along its Y.
			_grip[s] = (_rest["index" + s].basis as Basis).orthonormalized()
			continue
		var hand: Vector3 = _rest["hand" + s].origin
		var up: Vector3 = (_rest["index" + s].origin - _rest["pinky" + s].origin).normalized()
		var reach: Vector3 = (_rest["index" + s].origin + _rest["pinky" + s].origin) * 0.5 - hand
		reach = (reach - up * reach.dot(up)).normalized()
		# Blade along Y, edge along -Z, away from the knuckles.
		_grip[s] = Basis(up.cross(-reach), up, -reach)


func _lead() -> Transform3D:
	return Transform3D(TURN, Vector3.ZERO) * (root.global_transform.affine_inverse() * skeleton.global_transform)


## Pose at `time`: turns of the joints against their parents, place of the hips in shares of their height, and the
## weapon against the forearm.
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


## Moment at which the right hand is fastest.
func peak(clip: String) -> float:
	if not _peaks.has(clip):
		var best := 0.0
		var before := Vector3.ZERO
		_peaks[clip] = 0.0
		for i in range(2, floori(player.get_animation(clip).length * 30.0)):
			player.play(clip)
			player.seek(i / 30.0, true)
			var hand := _lead() * skeleton.get_bone_global_pose(_index.hand_r)
			var turn: Basis = hand.basis.orthonormalized() * (_rest.hand_r.basis as Basis).orthonormalized().inverse() * _grip["_r"]
			var tip := hand.origin + turn.y * 0.5
			if i > 2 and tip.distance_to(before) > best:
				best = tip.distance_to(before)
				_peaks[clip] = (i - 0.5) / 30.0
			before = tip
	return _peaks[clip]


func _change(at: Dictionary, part: String) -> Basis:
	return (at[part].basis as Basis).orthonormalized() * (_rest[part].basis as Basis).orthonormalized().inverse()


static func _q(basis: Basis) -> Quaternion:
	return basis.orthonormalized().get_rotation_quaternion()


static func mix(a: Dictionary, b: Dictionary, weight: float) -> Dictionary:
	var result := {}
	for part: String in a:
		result[part] = lerp(a[part], b[part], weight) if part in ["at", "floor"] else (a[part] as Quaternion).slerp(b[part], weight)
	return result


## Ground covered by one second of a running clip, from the foot that stands.
func pace(clip: String) -> float:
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
	return best / _rest.hips.origin.y * 0.918


## The weapon of the right hand as the eyes see it that look ahead: blade along Y, edge along -Z. `follow` is how
## much the eyes turn with the chest. Also gives how the chest is turned.
func blade(clip: String, time: float, follow := 0.0) -> Dictionary:
	if slotted:
		_edge(clip)
	player.play(clip)
	player.seek(clampf(time, 0.0, player.get_animation(clip).length), true)
	var at := {}
	for part: String in ["hand_r", "index_r", "pinky_r", "head", "torso"]:
		at[part] = _lead() * skeleton.get_bone_global_pose(_index[part])
	var chest := _change(at, "torso")
	var front := chest * Vector3.FORWARD
	var yaw := atan2(-front.x, -front.z)
	var eyes: Vector3 = at.head.origin + Vector3(0.0, 0.10, 0.0) + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, -0.08)
	var look := Basis(Vector3.UP, yaw * follow).inverse()
	var palm: Vector3 = at.hand_r.origin.lerp((at.index_r.origin + at.pinky_r.origin) * 0.5, 0.8)
	var held: Basis = _change(at, "hand_r") * _grip["_r"]
	if slotted:
		held = (at.index_r.basis as Basis).orthonormalized() * Basis(Vector3.UP, _edge(clip))
		palm = at.index_r.origin
	return {"blade": Transform3D(look * held, look * (palm - eyes)), "yaw": yaw, "lean": chest.get_euler()}


## How the blade is turned in the hand so that its edge goes ahead at the fastest moment.
func _edge(clip: String) -> float:
	if not _edges.has(clip):
		var tips: Array[Vector3] = []
		var basis: Basis
		var hit := peak(clip)
		for i in 2:
			player.play(clip)
			player.seek(hit + (i - 0.5) / 30.0, true)
			var at: Transform3D = _lead() * skeleton.get_bone_global_pose(_index.index_r)
			basis = at.basis.orthonormalized()
			tips.append(at.origin + basis.y * 0.7)
		var way: Vector3 = basis.inverse() * (tips[1] - tips[0])
		_edges[clip] = atan2(-way.x, -way.z)
		player.seek(hit, true)
	return _edges[clip]
