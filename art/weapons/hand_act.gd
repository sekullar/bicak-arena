class_name HandAct
## Movements led by the hand instead of the weapon. A hand is posed like a real one: where the wrist is, and how
## far it bends, leans and turns against the forearm behind it. The weapon follows from how the hand carries it:
## in the fist, hanging on a finger, or for a moment in nobody's hand.

const HOLD := true
## Index finger that carries a ring, in the space of a right hand: its root and its direction.
const FINGER_ROOT := Vector3(-0.032, 0.0005, -0.037)
const FINGER_WAY := Vector3(-0.156, -0.119, -0.981)


## Pose of a hand from keys of [time, wrist, Vector3(bend, lean, roll), HOLD], for a right hand, in degrees.
## Bend is towards the back of the hand, lean towards the thumb. Roll 0 has the palm down, 90 the thumb up,
## 180 the palm up. The arm leads and the wrist follows.
static func hand(keys: Array, time: float, side: float, size: float, arm: ViewmodelBase.Arm, shoulder: Vector3,
		elbow_hint: Vector3, drag := 0.022) -> Transform3D:
	var pose := ViewmodelBase.act_keys(keys, time, drag)
	var wrist: Vector3 = pose[0] * Vector3(side, 1.0, 1.0)
	var fore := forearm(arm, wrist, shoulder, elbow_hint)
	var turn: Vector3 = pose[1] * (PI / 180.0)
	var basis := fore * Basis(Vector3.BACK, -side * turn.z) * Basis(Vector3.RIGHT, turn.x) * Basis(Vector3.UP, side * turn.y)
	return Transform3D(basis, wrist - basis * ViewHand.WRIST * size)


## Direction of a forearm with the palm down: +Z runs to the elbow, +Y is the back of the hand.
static func forearm(arm: ViewmodelBase.Arm, wrist: Vector3, shoulder: Vector3, elbow_hint: Vector3) -> Basis:
	var z := (arm.elbow(wrist, shoulder, elbow_hint) - wrist).normalized()
	var up := Vector3(0.0, 1.0, 0.6)
	var y := (up - z * up.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


## The weapon in a closed fist, in the space of the hand. It stands along +Y with its edge to -Z; `grip` is the point
## of the handle in the middle of the palm. `lean` tips the blade from the thumb towards the knuckles. Backwards
## the blade leaves the fist at the little finger.
static func in_fist(side: float, size: float, radius: float, grip: Vector3, lean := 0.5, backwards := false) -> Transform3D:
	var out := side if backwards else -side
	var along := Vector3(out * cos(lean), 0.0, -sin(lean))
	var back := Vector3(out * sin(lean), 0.0, cos(lean))
	var basis := Basis(along.cross(back), along, back)
	return Transform3D(basis, Vector3(0.0, -0.022, -0.030) * size - Vector3(0.0, radius, 0.0) - basis * grip)


## The weapon hanging by its ring on the index finger. Angle 0 has the blade on the side of the thumb, PI on the
## side of the little finger; positive angles pass over the back of the hand first.
static func on_ring(side: float, size: float, ring: Vector3, angle: float, along_finger := 0.046) -> Transform3D:
	var mirror := Vector3(side, 1.0, 1.0)
	var way := (FINGER_WAY * mirror).normalized()
	# The ring is wider than the finger: it wobbles as the weight runs around.
	var axis := (way + Vector3(sin(angle) * 0.10, cos(angle) * 0.07, 0.0)).normalized()
	var start := Vector3(-side, 0.0, 0.0)
	start = (start - axis * start.dot(axis)).normalized()
	var y := start.rotated(axis, side * angle)
	var x := -axis * side
	var basis := Basis(x, y, x.cross(y))
	return Transform3D(basis, (FINGER_ROOT * mirror + way * along_finger) * size - basis * ring)


## The weapon turning loosely around a point of its handle that lies between thumb and index finger.
static func in_fork(side: float, size: float, grip: Vector3, angle: float) -> Transform3D:
	var axis := Vector3(0.0, -1.0, -0.25).normalized()
	var y := Vector3(-side, 0.0, 0.0).rotated(axis, side * angle)
	var x := -axis * side
	var basis := Basis(x, y, x.cross(y))
	return Transform3D(basis, Vector3(-side * 0.026, -0.026, -0.030) * size - basis * grip)


## Where a hand is that holds a handle at `at`: `thumb` is the way its thumb points along the handle, `knuckles`
## the way the fist looks. Unlike `ViewHand.grip_pose` it leaves nothing to chance.
static func holding(side: float, size: float, radius: float, at: Vector3, thumb: Vector3, knuckles: Vector3) -> Transform3D:
	var x := thumb.normalized() * -side
	var z := -(knuckles - x * knuckles.dot(x)).normalized()
	var basis := Basis(x, z.cross(x), z)
	return Transform3D(basis, at - basis * (Vector3(0.0, -0.022, -0.030) * size - Vector3(0.0, radius, 0.0)))


## A flat hand on a surface: `at` lies on it, `out` points away from it, and `fingers` is where the fingers look.
static func laid_on(size: float, at: Vector3, out: Vector3, fingers: Vector3, gap := 0.0) -> Transform3D:
	var y := out.normalized()
	var z := -(fingers - y * fingers.dot(y)).normalized()
	var basis := Basis(y.cross(z), y, z)
	return Transform3D(basis, at + y * (0.026 * size + gap) - basis * Vector3(0.0, 0.0, -0.040) * size)


## A thrown weapon on its way from one hand pose to another. It turns `turns` times around its own X axis and its
## centre of mass `middle` flies a curve that is `rise` higher in the middle.
static func thrown(from: Transform3D, to: Transform3D, middle: Vector3, part: float, rise: Vector3, turns: float) -> Transform3D:
	var u := clampf(part, 0.0, 1.0)
	var a := from.basis.orthonormalized().get_rotation_quaternion()
	var b := to.basis.orthonormalized().get_rotation_quaternion()
	var basis := Basis(a.slerp(b, u)) * Basis(Vector3.RIGHT, TAU * turns * u)
	var at := (from * middle).lerp(to * middle, u) + rise * 4.0 * u * (1.0 - u)
	return Transform3D(basis, at - basis * middle)


## Number that runs smoothly through keys of [time, value, HOLD].
static func value(keys: Array, time: float) -> float:
	var wide: Array = []
	for key: Array in keys:
		wide.append([key[0], Vector3(key[1], 0.0, 0.0), Vector3.ZERO] + ([HOLD] if key.size() > 2 else []))
	return ViewmodelBase.sample_keys(wide, time)[0].x


## Bend of thumb, index, middle, ring and little finger from keys of [time, [five numbers]].
static func fingers(keys: Array, time: float) -> PackedFloat32Array:
	var i := 1
	while i < keys.size() - 1 and time > keys[i][0]:
		i += 1
	var u := smoothstep(keys[i - 1][0], keys[i][0], time)
	var bend := PackedFloat32Array()
	for f in 5:
		bend.append(lerpf(keys[i - 1][1][f], keys[i][1][f], u))
	return bend
