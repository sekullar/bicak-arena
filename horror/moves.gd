class_name HorrorMoves
extends RefCounted
## The hand-set poses of the attacks, run through a smooth curve so that every move winds up, lands
## and follows through, and the bend of the wolf's fingers.

## Seconds a claw strike lasts, and when in it the claws arrive.
const STRIKE := 0.75
const CONTACT := 0.26
const BEAT := 3.0


## A smooth curve through keys [time, value]; values are floats or Vector3. `loop` is the length of
## a cycle whose last key leads back into the first, 0 for a move that happens once.
static func along(keys: Array, at: float, loop := 0.0) -> Variant:
	var count := keys.size()
	var i := 0
	while i < count - 1 and at >= keys[i + 1][0]:
		i += 1
	var from: Array = keys[i]
	if loop <= 0.0 and i == count - 1:
		return from[1]
	var to_time: float = keys[i + 1][0] if i + 1 < count else loop
	var t := clampf((at - from[0]) / maxf(to_time - from[0], 0.001), 0.0, 1.0)
	var p1: Variant = from[1]
	var p2: Variant = keys[(i + 1) % count][1]
	var p0: Variant = keys[(i - 1 + count) % count][1] if loop > 0.0 or i > 0 else p1
	var p3: Variant = keys[(i + 2) % count][1] if loop > 0.0 or i + 2 < count else p2
	var m1: Variant = (p2 - p0) * 0.42
	var m2: Variant = (p3 - p1) * 0.42
	var t2 := t * t
	var t3 := t2 * t
	return p1 * (2.0 * t3 - 3.0 * t2 + 1.0) + m1 * (t3 - 2.0 * t2 + t) + p2 * (-2.0 * t3 + 3.0 * t2) + m2 * (t3 - t2)


## Bends the fingers named finger<1..5><a|b><suffix>: `curl` 1 is a fist, below 0 bent back and tense,
## `spread` fans them out. `wriggle` sets each a little apart in time, so they never move as one.
static func fingers(skeleton: Skeleton3D, suffix: String, curl: float, spread: float, time: float, wriggle := 0.08) -> void:
	for i in 5:
		var base := skeleton.find_bone("finger%da%s" % [i + 1, suffix])
		var tip := skeleton.find_bone("finger%db%s" % [i + 1, suffix])
		if base < 0 or tip < 0:
			continue
		var rest := skeleton.get_bone_global_rest(base)
		# Which side of the hand it sits on, seen along its own sideways axis.
		var middle := skeleton.get_bone_global_rest(skeleton.get_bone_parent(base)).origin
		var aside := clampf((rest.origin - middle).dot(rest.basis.x.normalized()) * 30.0, -1.0, 1.0)
		var own := curl + sin(time * 5.3 + i * 1.9) * wriggle
		var fan := Quaternion(Vector3.BACK, -aside * spread * 0.32)
		skeleton.set_bone_pose_rotation(base,
				skeleton.get_bone_rest(base).basis.get_rotation_quaternion() * fan * Quaternion(Vector3.RIGHT, own * 0.8))
		skeleton.set_bone_pose_rotation(tip,
				skeleton.get_bone_rest(tip).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, own * 1.15))


## Bends one finger on top of what it does: 0 leaves it, 1 clenches it.
static func close_finger(skeleton: Skeleton3D, suffix: String, finger: int, much: float) -> void:
	for part: Array in [["a", 1.0], ["b", 1.5]]:
		var bone := skeleton.find_bone("finger%d%s%s" % [finger + 1, part[0], suffix])
		if bone >= 0:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, much * part[1]))
