extends RefCounted
## Helpers for the trial cuts in first person. For comparison only.

const HOLD := true


## A resting key for `ViewmodelBase.sword_pose` out of a pose of the hand.
static func rest_key(time: float, pose: Array, held: Transform3D) -> Array:
	var weapon := Transform3D(Basis.from_euler(pose[1]), pose[0]) * held
	return [time, weapon.origin, weapon.basis.y.normalized(), -weapon.basis.z.normalized(), HOLD]


static func mirrored(pose: Array[Vector3], side: float) -> Array[Vector3]:
	return [pose[0] * Vector3(side, 1.0, 1.0), pose[1] * Vector3(1.0, side, side)]


## Leans away from the blow, is thrown into it, and shakes once. `way` is in degrees.
static func camera(time: float, impact: float, way: Vector3, jolt: float) -> Vector3:
	var past := time - impact
	var lean := -0.45 * smoothstep(0.0, impact * 0.7, time) if past < -impact * 0.25 \
			else lerpf(-0.45, 1.0, smoothstep(-impact * 0.25, impact * 0.3, past)) * exp(-maxf(past, 0.0) * 5.0)
	var shake := exp(-past * 9.0) * sin(past * 42.0) * jolt if past > 0.0 else 0.0
	return (way * lean + Vector3(-shake, 0.0, shake * 0.6)) * (PI / 180.0)
