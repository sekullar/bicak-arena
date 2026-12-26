class_name ViewHand
extends Node3D
## First-person hand with a palm, four fingers of three joints and a thumb.
## Fingers point along -Z, the back of the hand is +Y, the thumb is at -side * X.
## The origin is the middle of the palm.

const LENGTHS: Array[float] = [0.95, 1.06, 1.0, 0.82]
const BONES: Array[float] = [0.041, 0.028, 0.023]
## Bend of each joint in a fist.
const BENDS: Array[float] = [1.20, 1.55, 0.95]
## Farthest bend of each joint around a thin handle.
const REACH: Array[float] = [1.65, 1.75, 1.20]
const WRIST := Vector3(0.0, -0.002, 0.050)

var side := 1.0
var palm := Node3D.new()
## Fingertips from index to little finger, to fasten claws to.
var tips: Array[Node3D] = []
## Where the hand was when the last motion began, and how far off the weapon.
var from_pose := Transform3D.IDENTITY
var from_freedom := 0.0
## The weapon in the space of this hand, now and when the last motion began.
var carried := Transform3D.IDENTITY
var from_carried := Transform3D.IDENTITY
## Where the hand and its weapon turned to in the last frame of a change, see `towards`.
var _turned_to: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _turning: Array[bool] = [false, false]
var freedom := 0.0
var _joints: Array = []
var _thumb: Array[Node3D] = []
## Bend of the thumb and the four fingers, 0 open to 1 fist, with its speed.
var _curl := PackedFloat32Array([0.5, 0.5, 0.5, 0.5, 0.5])
var _curl_speed := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _goal := PackedFloat32Array([0.5, 0.5, 0.5, 0.5, 0.5])
## How far each finger joint can bend before it touches the held handle.
var _limits: Array[Vector3] = []
var _thumb_limit := 1.0
var _held_at := Vector3.ZERO
var _held_along := Vector3.ZERO
var _held_radius := -1.0
var _loose := 1.0
var _spread := 0.0
## One smooth skin over all joints, instead of the round parts while the realistic look is on.
var _skin: Skeleton3D
var _shape: HandShape
var _parts: Array[MeshInstance3D] = []
var _spread_goal := 0.0


## `add` is `ViewmodelBase._add_part`. With `claws` the last joint is left bare.
func build(hand_side: float, add: Callable, palm_material: Material, finger_material: Material,
		tip_material: Material, claws := false) -> void:
	side = hand_side
	name = "LeftHand" if side < 0.0 else "RightHand"
	add_child(palm)
	var part := func(parent: Node3D, mesh: Mesh, material: Material, part_name: String, at := Vector3.ZERO) -> void:
		_parts.append(add.call(parent, mesh, material, part_name, at))
	part.call(palm, ToonMesh.beveled_box(Vector3(0.090, 0.040, 0.088), 0.030), palm_material, "Palm")
	# Ball of the thumb and heel of the hand.
	part.call(palm, _ball(0.021), palm_material, "ThumbBall", Vector3(-side * 0.029, -0.010, 0.012))
	part.call(palm, _ball(0.018), palm_material, "Heel", Vector3(side * 0.024, -0.009, 0.020))
	part.call(palm, _ball(0.027), palm_material, "Wrist", Vector3(0.0, 0.0, 0.044))
	for i in 4:
		var joints: Array[Node3D] = []
		var parent: Node3D = self
		var at := Vector3(side * (float(i) - 1.5) * 0.0215, 0.004 - 0.003 * absf(float(i) - 1.2), -0.038 + 0.004 * absf(float(i) - 1.0))
		for bone in 3:
			var joint := Node3D.new()
			joint.position = at
			parent.add_child(joint)
			joints.append(joint)
			var length := BONES[bone] * LENGTHS[i]
			at = Vector3(0.0, 0.0, -length)
			parent = joint
			if bone == 2 and claws:
				break
			var radius := 0.0122 - 0.0012 * bone - (0.0012 if i == 3 else 0.0)
			part.call(joint, _bone(length, radius), tip_material if bone == 2 else finger_material, "Bone")
		tips.append(joints[2])
		_joints.append(joints)
	var base := self as Node3D
	var at_thumb := Vector3(-side * 0.036, -0.008, 0.004)
	for bone in 2:
		var joint := Node3D.new()
		joint.position = at_thumb
		base.add_child(joint)
		_thumb.append(joint)
		var length := 0.040 if bone == 0 else 0.032
		part.call(joint, _bone(length, 0.0138 - 0.0014 * bone), finger_material if bone == 0 else tip_material, "ThumbBone")
		at_thumb = Vector3(0.0, 0.0, -length)
		base = joint
	_build_skin(add, [palm_material, finger_material, tip_material], claws)
	_bend()


func _build_skin(add: Callable, materials: Array[Material], claws: bool) -> void:
	_shape = load("res://art/weapons/hands/%s_%s.res" % ["claws" if claws else "plain", "left" if side < 0.0 else "right"])
	_skin = Skeleton3D.new()
	_skin.name = "Skin"
	add_child(_skin)
	var binds := Skin.new()
	for i in _shape.rests.size():
		_skin.add_bone("bone_%d" % i)
		binds.add_bind(i, _shape.rests[i].affine_inverse())
	for i in _shape.meshes.size():
		var mesh: MeshInstance3D = add.call(_skin, _shape.meshes[i], materials[i], "Skin%d" % i)
		mesh.skin = binds
		mesh.skeleton = NodePath("..")
	Graphics.changed.connect(_choose_look)
	_choose_look()


func _choose_look() -> void:
	_skin.visible = Graphics.high
	for mesh in _parts:
		mesh.visible = not Graphics.high
	_bend()


## A finger bone from the origin along -Z, round at both joints.
static func _bone(length: float, radius: float) -> ArrayMesh:
	return ToonSculpt.cached("view_bone_%.4f_%.4f" % [length, radius], func() -> ArrayMesh:
		var profile := PackedVector2Array()
		for i in 5:
			var a := -PI * 0.5 + PI * 0.5 * i / 4.0
			profile.append(Vector2(cos(a), sin(a)) * radius)
		profile.append(Vector2(radius * 0.93, length * 0.5))
		for i in 5:
			var a := PI * 0.5 * i / 4.0
			profile.append(Vector2(0.0, length) + Vector2(cos(a), sin(a)) * radius * 0.96)
		return _lay_down(ToonMesh.lathe(profile, 10)))


static func _ball(radius: float) -> ArrayMesh:
	return ToonSculpt.cached("view_ball_%.4f" % radius, func() -> ArrayMesh:
		var profile := PackedVector2Array()
		for i in 9:
			var a := -PI * 0.5 + PI * i / 8.0
			profile.append(Vector2(cos(a), sin(a)) * radius)
		return ToonMesh.lathe(profile, 12))


## Turns a lathe from +Y to -Z.
static func _lay_down(mesh: ArrayMesh) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.append_from(mesh, 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	return tool.commit()


func open_to(amount: float, spread := 0.0) -> void:
	set_goal(PackedFloat32Array([amount, amount, amount, amount, amount]), spread)


## Bend of thumb, index, middle, ring and little finger.
func set_goal(goal: PackedFloat32Array, spread := 0.0) -> void:
	_goal = goal
	_spread_goal = spread


## Fingers have their own quickness, so they never move as one block.
func advance(delta: float, idle_time: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.008)
		for i in 5:
			# Now and then the grip is renewed, little finger first.
			var wave := fmod(idle_time + (1.9 if side < 0.0 else 0.0), 5.3) - 4.2 - (4 - i) * 0.085
			var renew := 0.34 * exp(-wave * wave * 90.0) if _goal[i] > 0.45 else 0.0
			var stiffness := 520.0 - 55.0 * i
			_curl_speed[i] += ((_goal[i] - renew - _curl[i]) * stiffness - _curl_speed[i] * 30.0) * step
			_curl[i] += _curl_speed[i] * step
		_spread += (_spread_goal - _spread) * (1.0 - exp(-16.0 * step))
		left -= step
	_bend()


func _bend() -> void:
	for i in 4:
		var curl := clampf(_curl[i + 1], -0.18, 1.08)
		var fan := -side * (float(i) - 1.5) * (0.05 + 0.16 * _spread) * (1.0 - clampf(curl, 0.0, 1.0) * 0.8)
		var shut := maxf(curl, 0.0)
		var bend := Vector3(BENDS[0] * curl, BENDS[1] * shut, BENDS[2] * shut)
		if _loose < 1.0:
			# Fully closed is where every joint touches the handle.
			bend = (_limits[i] * minf(curl / 0.98, 1.0)).lerp(bend, _loose)
		_joints[i][0].basis = Basis.from_euler(Vector3(-bend.x, fan, 0.0))
		_joints[i][1].basis = Basis(Vector3.RIGHT, -bend.y)
		_joints[i][2].basis = Basis(Vector3.RIGHT, -bend.z)
	_bend_thumb(minf(clampf(_curl[0], 0.0, 1.0), _thumb_limit + _loose if _loose < 1.0 else 1.0))
	if _skin != null and _skin.visible:
		for i in 4:
			var pose := Transform3D.IDENTITY
			for bone in 3:
				pose *= (_joints[i][bone] as Node3D).transform
				_skin.set_bone_pose(1 + i * 3 + bone, pose)
		_skin.set_bone_pose(13, _thumb[0].transform)
		_skin.set_bone_pose(14, _thumb[0].transform * _thumb[1].transform)


func _bend_thumb(grip: float) -> void:
	var open := Basis.looking_at(Vector3(-side * 0.62, -0.14, -0.76))
	var shut := Basis.looking_at(Vector3(side * 0.10, -0.80, -0.58), Vector3(-side, 0.0, 0.2))
	_thumb[0].basis = open.slerp(shut, grip)
	_thumb[1].basis = Basis(Vector3(0.0, side, 0.0) if grip < 0.3 else Vector3(0.0, side, 0.3).normalized(), -0.95 * grip)


## Tells the fingers which handle they close around, in the space of the hand's
## parent. `looseness` 1 is an empty hand.
func hold_on(at: Vector3, along: Vector3, radius: float, looseness: float) -> void:
	_loose = clampf(looseness, 0.0, 1.0)
	if _loose >= 1.0:
		return
	var inside := transform.affine_inverse()
	var local_at := inside * at
	var local_along := (inside.basis * along).normalized()
	var size := radius / scale.x
	if local_at.distance_to(_held_at) + local_along.distance_to(_held_along) * 0.04 + absf(size - _held_radius) < 0.0008:
		return
	_held_at = local_at
	_held_along = local_along
	_held_radius = size
	_limits.clear()
	for i in 4:
		var start: Vector3 = _joints[i][0].position
		var angle := 0.0
		var most := Vector3.ZERO
		for bone in 3:
			var length := BONES[bone] * LENGTHS[i]
			var room := size + 0.0122 - 0.0012 * bone - (0.0012 if i == 3 else 0.0)
			var end := start
			for step in 33:
				var bent := REACH[bone] * step / 32.0
				var way := Vector3(0.0, -sin(angle + bent), -cos(angle + bent))
				# Free as long as the whole bone stays outside, or moves out of it.
				if step > 0 and _nearest(start, start + way * length) < room:
					break
				most[bone] = bent
				end = start + way * length
			angle += most[bone]
			start = end
		_limits.append(most)
	_thumb_limit = 0.0
	for step in range(1, 17):
		_bend_thumb(step / 16.0)
		var joint := _thumb[0].position
		var middle := joint + _thumb[0].basis * Vector3(0.0, 0.0, -0.040)
		var tip := middle + _thumb[0].basis * _thumb[1].basis * Vector3(0.0, 0.0, -0.032)
		if minf(_nearest(joint.lerp(middle, 0.5), middle), _nearest(middle, tip)) < size + 0.012:
			break
		_thumb_limit = step / 16.0


## Smallest distance of a bone from the middle line of the handle.
func _nearest(from: Vector3, to: Vector3) -> float:
	var best := INF
	for i in 5:
		best = minf(best, (from.lerp(to, i / 4.0) - _held_at).cross(_held_along).length())
	return best


## How deep the fingers are inside the held handle; 0 or less is a clean grip.
func overlap() -> float:
	var worst := -INF
	for i in 4:
		var place := Transform3D.IDENTITY
		for bone in 3:
			place *= (_joints[i][bone] as Node3D).transform
			var room := _held_radius + 0.0122 - 0.0012 * bone - (0.0012 if i == 3 else 0.0)
			worst = maxf(worst, room - _nearest(place.origin, place * Vector3(0.0, 0.0, -BONES[bone] * LENGTHS[i])))
	return worst * scale.x


## Where the hand must be to hold a handle: `at` is a point of the handle, `along`
## points to the blade, `to_elbow` from the hand to the elbow.
func grip_pose(at: Vector3, along: Vector3, to_elbow: Vector3, radius: float) -> Transform3D:
	# The handle lies across the palm, at most this far from square.
	var wanted := to_elbow.normalized()
	var square := (wanted - along * wanted.dot(along))
	if square.length() < 0.05:
		square = Vector3.DOWN - along * Vector3.DOWN.dot(along)
	square = square.normalized()
	var lean := clampf(asin(clampf(wanted.dot(along), -1.0, 1.0)), -0.72, 0.25)
	var back := (square * cos(lean) + along * sin(lean)).normalized()
	var thumb := (along - back * along.dot(back)).normalized()
	var right := thumb * -side
	var turn := Basis(right, back.cross(right), back)
	var s := scale.x
	return Transform3D(turn, at - turn * (Vector3(0.0, -0.022, -0.030) * s - Vector3(0.0, radius, 0.0)))


func wrist() -> Vector3:
	return transform * WRIST


## A new change begins: `towards` may choose its way again.
func start_turning() -> void:
	_turning = [false, false]


## Between two poses while the second one moves. The way round is chosen once: a goal that comes past the opposite
## side would otherwise flip the wrist in one frame. `which`: 0 the hand, 1 its weapon.
func towards(which: int, from: Transform3D, to: Transform3D, weight: float) -> Transform3D:
	var start := from.basis.get_rotation_quaternion()
	var goal := to.basis.get_rotation_quaternion()
	if goal.dot(_turned_to[which] if _turning[which] else start) < 0.0:
		goal = -goal
	_turned_to[which] = goal
	_turning[which] = true
	var size := from.basis.get_scale().lerp(to.basis.get_scale(), weight)
	return Transform3D(Basis(start.slerpni(goal, weight)).scaled_local(size), from.origin.lerp(to.origin, weight))
