class_name SkinnedBody
extends Skeleton3D
## A sculpted body over the joints of a character model, only with the realistic look. The model keeps moving its
## joints as before; every bone copies one of them. Positions of the joints in the sculpture come from the bones of
## the file, see tools/models/rig_model.py.

const FOLDER := "res://art/characters/skins"
const SHADER: Shader = preload("res://art/high/body.gdshader")
const SIDES: Array[String] = ["_l", "_r"]
## Farthest turn of a hand against its forearm.
const WRIST := 1.15
const STEP := 1.0 / 60.0
## Weight of the cloth, more than it has in the world, so that it soon comes to rest.
const HEAVY := 14.0
## Push of the air by the speed of the body, and the most of it: a run lifts a cape by about 25 degrees, and nothing
## by more than 40.
const DRAG := 0.95
const MOST_DRAG := 11.0
## Share of a change of speed that the cloth feels.
const LAG := 0.20
## Share of a turn that the cloth stays behind.
const LATE := 0.35
## Share of its own speed that the cloth keeps in every step.
const LOOSE := 0.92
## Least fall of a piece of cloth, as the downward share of its length. On a bent back it may lie flatter.
const LEAST_FALL := 0.64

## For measurements.
static var enabled := true

var model: CharacterModel
## Joints of the model by bone.
var joints: Dictionary[String, Node3D] = {}
var lower_arm := 0.285
var thigh_length := 0.42
var shin_length := 0.42
## Height of the ankles over the ground.
var ankle := 0.05
var material: ShaderMaterial
var mesh: MeshInstance3D

var _bones: Dictionary[String, int] = {}
var _grip_axis := Vector3.FORWARD
## Per side: turn from the sculpture into the forearm, and the frame of the closed hand in the sculpture.
var _fore_turn: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _hand_frame: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
## Steps from one joint of the tail to the next, the first one from the hips.
var _tail := PackedVector3Array()
var _apron := Vector3.ZERO
var _moved: Array[Array] = []
## Parts of the old body and the joints they belong to. Out of the scene, so that no joint has to move them along.
var _hidden: Array[MeshInstance3D] = []
var _homes: Array[Node] = []

var _columns := 0
var _rows := 0
## Places of the cape relative to the chest, column by column.
var _rest := PackedVector3Array()
## Per column: where cloth escapes from the body, relative to the chest.
var _escape := PackedVector3Array()
## Lengths of the cloth: to the place above, to the column beside, and to the second place above.
var _long := PackedFloat32Array()
var _wide := PackedFloat32Array()
var _two := PackedFloat32Array()
## The joint that carries the cloth.
var _held_by := "torso"
## The cloth below this node, so that it goes along with the body by itself, now and one step ago.
var _points := PackedVector3Array()
var _last := PackedVector3Array()
## Per place: how close it may come to the trunk.
var _near := PackedFloat32Array()
## Where the body was, its speed, and what the cloth feels of them.
var _was := Transform3D.IDENTITY
var _pace := Vector3.ZERO
var _air := Vector3.ZERO
var _down := Vector3.DOWN
var _time_left := 0.0
var _clock := 0.0
var _bodies := PackedVector3Array()
var _thick := PackedFloat32Array()


static func path_of(key: String) -> String:
	return "%s/%s/%s.glb" % [FOLDER, key, key]


static func exists(key: String) -> bool:
	return enabled and key != "" and ResourceLoader.exists(path_of(key))


## Everything a skin needs, for loading in the background.
static func files_of(key: String) -> PackedStringArray:
	var base := "%s/%s/%s" % [FOLDER, key, key]
	return PackedStringArray([base + ".glb", base + "_color.webp", base + "_normal.webp", base + "_kind.webp"])


## Call it with the model in its place; `keep` are nodes whose parts stay visible, such as weapons.
func wear(on: CharacterModel, key: String, keep: Array[Node3D], look: Dictionary) -> void:
	model = on
	name = "SkinnedBody"
	var files := files_of(key)
	var source: Node = (load(files[0]) as PackedScene).instantiate()
	var rig: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var body: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var at: Dictionary[String, Vector3] = {}
	for i in rig.get_bone_count():
		at[rig.get_bone_name(i)] = rig.get_bone_global_rest(i).origin
	for part in model._meshes:
		var kept := false
		for node in keep:
			kept = kept or node != null and (node == part or node.is_ancestor_of(part))
		if not kept:
			_hidden.append(part)
			_homes.append(part.get_parent())
			part.visible = false
			part.get_parent().remove_child(part)
	model._hips.get_parent().add_child(self)
	_find_joints()
	var binds := _bind(at)
	_lay_cape(at, binds)
	var skin := Skin.new()
	for i in body.skin.get_bind_count():
		var bone: String = body.skin.get_bind_name(i)
		if bone == "":
			bone = rig.get_bone_name(body.skin.get_bind_bone(i))
		if not _bones.has(bone):
			_bones[bone] = add_bone(bone)
		skin.add_bind(_bones[bone], binds.get(bone, Transform3D.IDENTITY))
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("color_map", load(files[1]))
	material.set_shader_parameter("normal_map", load(files[2]))
	material.set_shader_parameter("kind_map", load(files[3]))
	material.set_shader_parameter("glow_color", model.light_color())
	material.set_shader_parameter("rim_color", model.light_color().lerp(Color.WHITE, 0.6))
	for setting: String in look:
		material.set_shader_parameter(setting, look[setting])
	mesh = MeshInstance3D.new()
	mesh.name = "Body"
	mesh.mesh = body.mesh
	mesh.skin = skin
	mesh.material_override = material
	mesh.custom_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 4.0, 4.0))
	add_child(mesh)
	mesh.skeleton = mesh.get_path_to(self)
	source.free()
	follow(0.0)


## Shows the old body again.
func take_off() -> void:
	for i in _hidden.size():
		_homes[i].add_child(_hidden[i])
		_hidden[i].visible = true
	_hidden.clear()
	for entry in _moved:
		(entry[0] as Node3D).position = entry[1]
	get_parent().remove_child(self)
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for part in _hidden:
			if is_instance_valid(part):
				part.free()


## A copy that stays in the pose of this moment.
func frozen(cover: Material) -> Skeleton3D:
	var copy := Skeleton3D.new()
	for i in get_bone_count():
		copy.add_bone(get_bone_name(i))
		copy.set_bone_pose(i, get_bone_pose(i))
	var shape := MeshInstance3D.new()
	shape.mesh = mesh.mesh
	shape.skin = mesh.skin
	shape.material_override = cover
	shape.custom_aabb = mesh.custom_aabb
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.add_child(shape)
	shape.skeleton = shape.get_path_to(copy)
	return copy


func _find_joints() -> void:
	var names := {"hips": "_hips", "torso": "_torso", "head": "_head",
			"arm_l": "_left_arm", "arm_r": "_right_arm", "forearm_l": "_left_forearm", "forearm_r": "_right_forearm",
			"leg_l": "_left_leg", "leg_r": "_right_leg", "shin_l": "_left_shin", "shin_r": "_right_shin",
			"foot_l": "_left_foot", "foot_r": "_right_foot"}
	for bone: String in names:
		var node: Variant = model.get(names[bone])
		if node != null:
			joints[bone] = node


## From the sculpture into each joint. Limbs are stretched to the length that the model moves with.
func _bind(at: Dictionary[String, Vector3]) -> Dictionary[String, Transform3D]:
	var binds: Dictionary[String, Transform3D] = {}
	for bone: String in ["hips", "torso", "head"]:
		binds[bone] = Transform3D(Basis.IDENTITY, -at[bone])
	_measure(at)
	_move(joints["torso"], at["torso"] - at["hips"])
	_move(joints["head"], at["head"] - at["torso"])
	for i in 2:
		var s := SIDES[i]
		_move(joints["arm" + s], at["arm" + s] - at["torso"])
		_move(joints["leg" + s], at["leg" + s] - at["hips"])
		binds["arm" + s] = _limb(at["arm" + s], at["forearm" + s], joints["forearm" + s].position.length())
		binds["forearm" + s] = _limb(at["forearm" + s], at["hand" + s], lower_arm)
		binds["leg" + s] = _limb(at["leg" + s], at["shin" + s], thigh_length)
		binds["shin" + s] = _limb(at["shin" + s], at["foot" + s], shin_length)
		binds["foot" + s] = Transform3D(Basis.IDENTITY, -at["foot" + s])
		var way := (at["hand" + s] - at["forearm" + s]).normalized()
		_fore_turn[i] = Basis(Quaternion(way, Vector3.DOWN))
		_hand_frame[i] = _frame(_grip_axis, way)
		binds["hand" + s] = Transform3D(Basis.IDENTITY, -at["hand" + s])
	if at.has("apron"):
		_apron = at["apron"] - at["hips"]
		binds["apron"] = Transform3D(Basis.IDENTITY, -at["apron"])
	while at.has("tail_%d" % _tail.size()):
		var bone := "tail_%d" % _tail.size()
		_tail.append(at[bone] - (at["hips"] if _tail.is_empty() else at["tail_%d" % (_tail.size() - 1)]))
		binds[bone] = Transform3D(Basis.IDENTITY, -at[bone])
	return binds


## Lengths of the limbs that the model moves with. Unless it plants its feet itself, the shins reach the ground.
func _measure(at: Dictionary[String, Vector3]) -> void:
	lower_arm = model.lower_arm()
	ankle = at["foot_l"].y
	var knees := joints.has("shin_l") and not model.has_stiff_legs()
	if knees:
		thigh_length = joints["shin_l"].position.length()
	var stand := model.skin_stand()
	if stand <= 0.0:
		return
	var leg := stand + at["leg_l"].y - at["hips"].y - at["foot_l"].y
	if not knees:
		thigh_length = leg * at["leg_l"].distance_to(at["shin_l"]) / (at["leg_l"].distance_to(at["shin_l"]) + at["shin_l"].distance_to(at["foot_l"]))
	shin_length = leg - thigh_length
	if not knees and joints.has("shin_l"):
		for s in SIDES:
			_move(joints["shin" + s], Vector3(0.0, -thigh_length, 0.0))


func _move(node: Node3D, to: Vector3) -> void:
	_moved.append([node, node.position])
	node.position = to


static func _limb(from: Vector3, to: Vector3, length: float) -> Transform3D:
	var way := to - from
	var turn := Basis(Quaternion(way.normalized(), Vector3.DOWN))
	return Transform3D(Basis.from_scale(Vector3(1.0, length / way.length(), 1.0)) * turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -from)


## Y along the hilt, Z towards the fingertips of a straight hand.
static func _frame(axis: Vector3, reach: Vector3) -> Basis:
	var on := reach - axis * reach.dot(axis)
	on = on.normalized() if on.length() > 0.05 else axis.cross(Vector3.RIGHT).normalized()
	return Basis(axis.cross(on), axis, on)


## Copies the pose of the model. Call it once the joints stand.
func follow(delta: float) -> void:
	var hips := _place("hips", Transform3D.IDENTITY)
	var torso := _place("torso", hips)
	_put("hips", hips)
	_put("torso", torso)
	var head := _place("head", torso)
	_put("head", Transform3D(head.basis.orthonormalized(), head.origin))
	for i in 2:
		var s := SIDES[i]
		var arm := _place("arm" + s, torso)
		_put("arm" + s, arm)
		_bend_wrist(i, arm, _place("forearm" + s, arm))
		var leg := _place("leg" + s, hips)
		_put("leg" + s, leg)
		var shin := _place("shin" + s, leg) if joints.has("shin" + s) else leg * Transform3D(Basis.IDENTITY, Vector3(0.0, -thigh_length, 0.0))
		_put("shin" + s, shin)
		_put("foot" + s, _place("foot" + s, shin) if joints.has("foot" + s) else shin * Transform3D(Basis.IDENTITY, Vector3(0.0, -shin_length, 0.0)))
	if _apron != Vector3.ZERO:
		# The knee in front pushes the cloth up.
		var lift := maxf(maxf(joints["leg_l"].rotation.x, joints["leg_r"].rotation.x), 0.0)
		_put("apron", hips * Transform3D(Basis(Vector3.RIGHT, lift * 0.95), _apron))
	if not _tail.is_empty():
		var bends := model.tail_bends(_tail.size())
		var pose := hips
		for i in _tail.size():
			pose = pose * Transform3D(bends[i], _tail[i])
			_put("tail_%d" % i, pose)
	if _columns > 0:
		_hang(delta, hips, torso)


func _place(bone: String, parent: Transform3D) -> Transform3D:
	return parent * joints[bone].transform


func _put(bone: String, pose: Transform3D) -> void:
	if _bones.has(bone):
		set_bone_pose(_bones[bone], pose)


## The closed hand lies around the hilt; the forearm takes over half of its roll.
func _bend_wrist(side: int, _arm: Transform3D, forearm: Transform3D) -> void:
	var s := SIDES[side]
	var end := forearm * (Vector3(0.0, -lower_arm, 0.0) + model.hilt_offset(side))
	var straight := forearm.basis.orthonormalized() * _fore_turn[side]
	var blade := model.held_axis(side)
	if blade == Vector3.ZERO:
		_put("forearm" + s, forearm)
		_put("hand" + s, Transform3D(straight, end))
		return
	var way := -forearm.basis.y.normalized()
	var turn := Quaternion((_frame(blade, way) * _hand_frame[side].inverse() * straight.inverse()).orthonormalized())
	if turn.w < 0.0:
		turn = -turn
	var roll := 2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(way), turn.w)
	var rolled := Quaternion(way, roll)
	var bend := turn * rolled.inverse()
	var angle := bend.get_angle()
	if angle > WRIST:
		bend = Quaternion.IDENTITY.slerp(bend, WRIST / angle)
	_put("forearm" + s, Transform3D(Basis(Quaternion(way, roll * 0.5)) * forearm.basis, forearm.origin))
	_put("hand" + s, Transform3D(Basis(bend * rolled) * straight, end))


#region Cape

func _lay_cape(at: Dictionary[String, Vector3], binds: Dictionary[String, Transform3D]) -> void:
	while at.has("capeend_%d" % _columns):
		_columns += 1
	if _columns == 0:
		return
	while at.has("cape_0_%d" % _rows):
		_rows += 1
	_rows += 1
	_held_by = "hips" if at.has("belt") else "torso"
	for c in _columns:
		for r in _rows:
			_rest.append((at["cape_%d_%d" % [c, r]] if r < _rows - 1 else at["capeend_%d" % c]) - at[_held_by])
	for i in _rest.size():
		var r := i % _rows
		_long.append(_rest[i].distance_to(_rest[i - 1]) if r > 0 else 0.0)
		_wide.append(_rest[i].distance_to(_rest[i - _rows]) if i >= _rows else 0.0)
		_two.append(_rest[i].distance_to(_rest[i - 2]) * 0.86 if r > 1 else 0.0)
		var inside := Vector3(0.0, clampf(_rest[i].y, -0.08, 0.32), 0.0)
		_near.append(minf(model.skin_width() * 0.95, _rest[i].distance_to(inside)))
	for c in _columns:
		var out := Vector3.BACK
		if at.has("skirt"):
			out = (at["cape_%d_0" % c] - at["skirt"]) * Vector3(1.0, 0.0, 1.0)
		_escape.append(out.normalized())
		for r in _rows - 1:
			var frame := _cloth_frame(_rest, c, r)
			binds["cape_%d_%d" % [c, r]] = frame.affine_inverse() * Transform3D(Basis.IDENTITY, -at[_held_by])


func _cloth_frame(points: PackedVector3Array, c: int, r: int) -> Transform3D:
	var here := c * _rows + r
	var down := (points[here + 1] - points[here]).normalized()
	# How the cloth lies from its left to its right edge, in the middle of this piece.
	var from := maxi(c - 1, 0) * _rows + r
	var to := mini(c + 1, _columns - 1) * _rows + r
	var aside := points[to] + points[to + 1] - points[from] - points[from + 1]
	aside = (aside - down * aside.dot(down)).normalized()
	return Transform3D(Basis(aside, -down, aside.cross(-down)), points[here])


## Cloth from a few points: it lags behind, hangs down and stays off the body.
func _hang(delta: float, hips: Transform3D, torso: Transform3D) -> void:
	var here := global_transform.orthonormalized() if is_inside_tree() else Transform3D.IDENTITY
	var chest := hips if _held_by == "hips" else torso
	var count := _rest.size()
	if _points.size() != count:
		_points.resize(count)
		for i in count:
			_points[i] = chest * _rest[i]
		_last = _points.duplicate()
		_was = here
	_feel(delta, here)
	_collect_bodies(hips, torso)
	_time_left = minf(_time_left + delta, STEP * 3.0)
	while _time_left >= STEP:
		_time_left -= STEP
		_swing(chest)
	var seen := PackedVector3Array()
	# Between two steps the cloth goes on with the body.
	var middle := _rows * (_columns / 2)
	var shift := chest * _rest[middle] - _points[middle]
	for i in count:
		seen.append(chest * _rest[i] if i % _rows == 0 else _points[i] + shift)
	for c in _columns:
		for r in _rows - 1:
			_put("cape_%d_%d" % [c, r], _cloth_frame(seen, c, r))


## What the cloth notices of the way of the body through the world.
func _feel(delta: float, here: Transform3D) -> void:
	_down = Vector3.DOWN * here.basis
	if delta <= 0.0:
		return
	var moved := here.origin - _was.origin
	var before := _pace
	if moved.length() > 1.5:
		# Put down somewhere else.
		_pace = Vector3.ZERO
		before = Vector3.ZERO
	else:
		_pace = _pace.lerp(moved / delta, 1.0 - exp(-10.0 * delta))
	_air = (-_pace * DRAG - (_pace - before) / delta * LAG).limit_length(MOST_DRAG) * here.basis
	var turned := wrapf(here.basis.get_euler().y - _was.basis.get_euler().y, -PI, PI)
	_was = here
	if absf(turned) > 0.001:
		var late := Basis(Vector3.UP, clampf(-turned * LATE, -0.3, 0.3))
		for i in _points.size():
			if i % _rows > 0:
				_points[i] = late * _points[i]
				_last[i] = late * _last[i]


func _swing(chest: Transform3D) -> void:
	# Copies, as reading a field of the object again and again is slow.
	var points := _points
	var last := _last
	var rows := _rows
	var count := points.size()
	var skirt := _held_by == "hips"
	var near := _near
	var wind := 0.8 + 0.25 * _air.length()
	_clock += STEP * (0.8 + 0.12 * _air.length())
	var push := (_down * HEAVY + _air + Vector3(sin(_clock * 1.7) * 0.4, 0.0, 0.3 + 0.4 * sin(_clock * 2.6)) * wind) * STEP * STEP
	var aside := Vector3.RIGHT * 0.5 * wind * STEP * STEP
	# The shape that it was sewn in, below the shoulders but upright.
	var sewn := chest.basis if skirt else _upright(chest.basis)
	var stiff := 0.06 if skirt else 0.03
	for i in count:
		if i % rows == 0:
			points[i] = chest * _rest[i]
			last[i] = points[i]
			continue
		var at := points[i]
		var pace := ((at - last[i]) * LOOSE).limit_length(0.08)
		last[i] = at
		var top := i - i % rows
		points[i] = (at + pace + push + aside * sin(_clock * 3.1 + i * 1.7)).lerp(points[top] + sewn * (_rest[i] - _rest[top]), stiff)
	var capsules := _thick.size()
	var from := PackedVector3Array()
	var line := PackedVector3Array()
	for b in capsules:
		var along := _bodies[b * 2 + 1] - _bodies[b * 2]
		from.append(_bodies[b * 2])
		# Divided by the square of its length, so that the product is the share of the way.
		line.append(along)
		line.append(along / along.length_squared())
	# Per column and part of the body: the way out, backwards or outwards from a skirt, straight off that part.
	var ways := PackedVector3Array()
	for c in _columns:
		for b in capsules:
			var way := chest.basis * _escape[c]
			if not skirt:
				way = sewn.z if b == 0 else (sewn.z + Vector3.BACK).normalized()
			var axis := line[b * 2].normalized()
			var off := way - axis * way.dot(axis)
			ways.append(off.normalized() if off.length() > 0.15 else way)
	for round in 3:
		for i in count:
			var r := i % rows
			if r == 0:
				continue
			var above := points[i - 1]
			var at := above + (points[i] - above).normalized() * _long[i]
			if i >= rows:
				var other := i - rows
				var gap := at - points[other]
				var wanted := _wide[i]
				var length := maxf(gap.length(), 0.001)
				# Cloth does not stretch, and folds together only a little.
				var fix := gap * ((length - wanted) / length * (0.5 if length > wanted else 0.25))
				at -= fix
				points[other] += fix
				if not skirt and i >= rows * 2:
					# Nor does one half swing over the other.
					var flat := sewn * (_rest[i] - _rest[i - rows * 2])
					var wide := flat.length()
					var near_by := (at - points[i - rows * 2]).dot(flat) / wide
					if near_by < wide * 0.8:
						var apart := flat * ((wide * 0.8 - near_by) * 0.35 / wide)
						at += apart
						points[i - rows * 2] -= apart
			# Heavy cloth does not fold back onto itself.
			if r > 1:
				var bow := at - points[i - 2]
				var length := bow.length()
				if length < _two[i]:
					at += bow.normalized() * ((_two[i] - length) * 0.8)
			points[i] = at
		for i in count:
			if i % rows == 0:
				continue
			var at := points[i]
			var first := i / rows * capsules
			for b in capsules:
				var on := from[b] + line[b * 2] * clampf((at - from[b]).dot(line[b * 2 + 1]), 0.0, 1.0)
				var out := at - on
				var thick := near[i] if b == 0 else _thick[b]
				var far := out.length_squared()
				if far >= thick * thick * 6.0:
					continue
				var way := ways[first + b]
				var side := out.dot(way)
				var beside := far - side * side
				if beside >= thick * thick:
					continue
				var depth := sqrt(thick * thick - beside)
				if side < depth:
					at += way * (depth - side)
			# The body moves the cloth out of its way, but does not throw it.
			last[i] += at - points[i]
			points[i] = at
	# The way around the body must not pull the cloth apart, and nothing may throw it up. From the top down, so that
	# each piece follows the one above where that one ended up.
	var bent := LEAST_FALL if skirt else clampf(-chest.basis.y.normalized().dot(_down) - 0.12, 0.0, LEAST_FALL)
	for i in count:
		var r := i % rows
		if r == 0:
			continue
		var piece := (points[i] - points[i - 1]).limit_length(_long[i] * 1.1)
		var length := piece.length()
		var held := points[i - 1] + piece
		var least := lerpf(bent, LEAST_FALL, float(r - 1) / maxi(rows - 2, 1))
		if not skirt and piece.dot(_down) < length * least:
			var flat := piece - _down * piece.dot(_down)
			flat = flat.normalized() if flat.length() > 0.01 else sewn.z
			held = points[i - 1] + (flat * sqrt(1.0 - least * least) + _down * least) * length
		# Without speed of its own, or it would swing right back.
		last[i] += held - points[i]
		points[i] = held
	_points = points
	_last = last


## Turned like the shoulders, but standing almost upright.
func _upright(shoulders: Basis) -> Basis:
	var side := shoulders.x - _down * shoulders.x.dot(_down)
	if side.length() < 0.2:
		return shoulders.orthonormalized()
	side = side.normalized()
	return Basis(side, -_down, side.cross(-_down)).slerp(shoulders.orthonormalized(), 0.3)


## Trunk, legs and upper arms as capsules below this node.
func _collect_bodies(hips: Transform3D, torso: Transform3D) -> void:
	_bodies.clear()
	_thick.clear()
	_bodies.append_array([hips.origin, torso * Vector3(0.0, 0.32, 0.0)])
	_thick.append(model.skin_width() * 0.95)
	for s in SIDES:
		var leg := get_bone_pose(_bones["leg" + s])
		var shin := get_bone_pose(_bones["shin" + s])
		var foot := get_bone_pose(_bones["foot" + s])
		_bodies.append_array([leg.origin, shin.origin, shin.origin, foot.origin])
		_thick.append_array([model.skin_width() * 0.80, model.skin_width() * 0.55])
	if _held_by == "torso":
		for s in SIDES:
			var arm := get_bone_pose(_bones["arm" + s])
			var elbow := get_bone_pose(_bones["forearm" + s])
			_bodies.append_array([arm.origin, elbow.origin])
			_thick.append(model.skin_width() * 0.55)

#endregion
