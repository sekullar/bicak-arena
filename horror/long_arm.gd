class_name HorrorLongArm
extends Node3D
## The witch's arm once it breaks out of its own length: forearm after forearm, each snapped the other way
## at a joint that was not there before. The joints ride with the hand, new ones push out at the shoulder's end.

## Metres of reach that every further joint adds, and how far the joints stand off the straight line.
const SPACING := 0.62
const BEND := 0.3
const MOST := 34
## How long the hand on its forearm is, from the last joint to the palm.
const PALM := 0.13
## Where the bare hand begins on the way from elbow to wrist.
const HAND_FROM := 0.92

static var _bit: ArrayMesh
static var _palm_mesh: ArrayMesh
static var _skin: Material
static var _bit_skin: Material
static var _knob: ArrayMesh
static var _shard: CylinderMesh

## 0: bent as it likes, 1: pulled nearly straight.
var tension := 0.0
## 0..1: how far the fingers have closed, one after the other.
var grip := 0.0
## How many joints are out.
var joints := 0

var _bits: Array[MeshInstance3D] = []
var _knobs: Array[MeshInstance3D] = []
var _hand: Node3D
var _fingers: Skeleton3D
var _long := 0.2
var _time := 0.0


func _init() -> void:
	# Laid anew every frame: smoothing between physics steps would tear the parts from each other.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var size: float = HorrorCreature.SIZES[HorrorRules.Kind.WITCH]
	var model := (load("res://horror/models/cadi_kollar.glb") as PackedScene).instantiate()
	var arm := model.find_child("arm_right", true, false) as MeshInstance3D
	_fingers = arm.get_parent() as Skeleton3D
	if _bit == null:
		_cut_out(arm, size)
		_joints_of(size)
	_long = _fingers.get_bone_global_rest(_fingers.find_bone("hand")).origin.length() * size
	var rig: Node = _fingers
	while rig.get_parent() != model:
		rig = rig.get_parent()
	model.remove_child(rig)
	rig.owner = null
	model.free()
	arm.mesh = _palm_mesh
	arm.set_surface_override_material(0, _skin)
	_hand = Node3D.new()
	(rig as Node3D).scale = Vector3.ONE * size
	_hand.add_child(rig)
	add_child(_hand)
	for i in MOST:
		var bit := MeshInstance3D.new()
		bit.mesh = _bit
		bit.material_override = _bit_skin
		add_child(bit)
		_bits.append(bit)
		var knob := MeshInstance3D.new()
		knob.mesh = _knob
		add_child(knob)
		var shard := MeshInstance3D.new()
		shard.mesh = _shard
		shard.position = Vector3(0.0, 0.045, 0.0)
		shard.rotation = Vector3(0.5, 0.0, 0.35)
		knob.add_child(shard)
		_knobs.append(knob)


## The bare hand without the rags of the sleeve, and the limb that is repeated behind it.
static func _cut_out(arm: MeshInstance3D, size: float) -> void:
	var skeleton := arm.get_parent() as Skeleton3D
	var wrist := skeleton.get_bone_global_rest(skeleton.find_bone("hand")).origin
	var turn := Basis.looking_at(wrist).inverse()
	var lie := skeleton.get_bone_global_rest(0) * arm.skin.get_bind_pose(0)
	var source := arm.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, index.size(), 3):
		var bare := true
		for k in 3:
			bare = bare and (turn * (lie * points[index[i + k]])).z < -wrist.length() * HAND_FROM
		if bare:
			for k in 3:
				kept.append(index[i + k])
	source[Mesh.ARRAY_INDEX] = kept
	_palm_mesh = ArrayMesh.new()
	HorrorHide.remember(source)
	_palm_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source, [], {}, HorrorHide.flags())
	_skin = HorrorHide.skin_of(arm.mesh.surface_get_material(0), HorrorRules.Kind.WITCH)
	_bit = _limb(size)
	var bare_skin := StandardMaterial3D.new()
	bare_skin.albedo_texture = load("res://horror/blood/limb.png")
	bare_skin.normal_enabled = true
	bare_skin.normal_texture = load("res://horror/blood/limb_normal.png")
	bare_skin.normal_scale = 1.2
	bare_skin.roughness_texture = load("res://horror/blood/limb_rough.png")
	_bit_skin = bare_skin


## Two bones under starved skin, one metre long along -Z: knuckled at both ends, sunken between them.
static func _limb(size: float) -> ArrayMesh:
	const ROUND := 20
	const ALONG := 22
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ALONG + 1:
		var v := float(j) / ALONG
		var knuckle := exp(-pow(v / 0.1, 2.0)) + exp(-pow((1.0 - v) / 0.09, 2.0))
		var thick := (0.0165 + 0.0085 * sin(PI * pow(v, 0.65)) + 0.0075 * knuckle) * size
		# Closed at the very ends.
		thick *= sqrt(clampf(minf(v, 1.0 - v) * 26.0, 0.0, 1.0))
		for i in ROUND + 1:
			var angle := TAU * i / ROUND
			var twist := angle + v * 0.9
			# Radius and ulna: a groove on either side.
			var wide := 1.0 + 0.2 * cos(2.0 * twist) + 0.07 * cos(5.0 * twist + v * 3.0) * sin(PI * v)
			tool.set_uv(Vector2(float(i) / ROUND, v))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(cos(angle) * thick * wide, sin(angle) * thick * wide, -v))
	for j in ALONG:
		for i in ROUND:
			var at := j * (ROUND + 1) + i
			for corner: int in [at, at + ROUND + 1, at + 1, at + 1, at + ROUND + 1, at + ROUND + 2]:
				tool.add_index(corner)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


static func _joints_of(size: float) -> void:
	# Raw flesh where a joint broke through, and the bone in it.
	var flesh := StandardMaterial3D.new()
	flesh.albedo_color = Color(0.13, 0.014, 0.012)
	flesh.roughness = 0.55
	flesh.normal_enabled = true
	flesh.normal_texture = load("res://horror/blood/splat_0_normal.png")
	flesh.normal_scale = 1.6
	var ball := SphereMesh.new()
	ball.radius = 0.0245 * size
	ball.height = 0.058 * size
	ball.radial_segments = 18
	ball.rings = 10
	# Torn, not turned on a lathe.
	var rough := FastNoiseLite.new()
	rough.seed = 5
	rough.frequency = 28.0
	var parts := ball.get_mesh_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] *= 1.0 + 0.5 * rough.get_noise_3dv(points[i])
	parts[Mesh.ARRAY_VERTEX] = points
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	var tool := SurfaceTool.new()
	tool.create_from(plain, 0)
	tool.generate_normals()
	tool.generate_tangents()
	_knob = tool.commit()
	_knob.surface_set_material(0, flesh)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.62, 0.54, 0.42)
	bone.roughness = 0.5
	_shard = CylinderMesh.new()
	_shard.top_radius = 0.004
	_shard.bottom_radius = 0.013
	_shard.height = 0.1
	_shard.radial_segments = 6
	_shard.material = bone


## Where the palm is.
func palm() -> Vector3:
	return _hand.global_transform * Vector3(0.0, 0.0, -_long - 0.1)


## Lays the arm from the wrist it grew out of to where the palm is to be.
func lay(from: Vector3, to: Vector3, delta: float) -> void:
	_time += delta
	var way := to - from
	var far := way.length()
	visible = far > 0.35
	if not visible:
		joints = 0
		return
	way /= far
	var aside := way.cross(Vector3.UP)
	aside = aside.normalized() if aside.length() > 0.05 else Vector3.RIGHT
	var above := aside.cross(way)
	# Joint 0 is the wrist of the hand; they count back towards the body.
	var span := maxf(far - PALM, 0.0)
	joints = clampi(ceili(span / SPACING), 0, MOST)
	var spacing := maxf(SPACING, span / MOST)
	var here := to - way * PALM
	var last := here
	for i in MOST:
		_bits[i].visible = i < joints
		_knobs[i].visible = i < joints
		if i >= joints:
			continue
		var back := minf((i + 1) * spacing, span)
		var next := from
		if i < joints - 1:
			# A fresh one snaps over its angle and settles; every one leans its own way.
			var out := clampf((span - back) / spacing, 0.0, 1.0)
			var over := sin(out * PI) * 0.45 + smoothstep(0.0, 0.5, out)
			# Bones do not break to a pattern: some hardly, some right out, and not where the next one did.
			var wild := sin(i * 12.9898) * 43758.5453
			wild -= floorf(wild)
			back += (wild - 0.5) * spacing * 0.55
			var turn := 1.5 * sin(i * 2.4 + wild * 2.0) + sin(_time * 17.0 + i * 1.7) * 0.05
			var side := -1.0 if i % 2 == 0 else 1.0
			var bend := BEND * (0.35 + 1.15 * wild) * over * (1.0 - tension * 0.72)
			next = to - way * (PALM + back) + (above * cos(turn) + aside * sin(turn)) * side * bend
		var line := last - next
		var long := maxf(line.length(), 0.02)
		var up := aside if absf(line.normalized().dot(aside)) < 0.95 else above
		_bits[i].global_transform = Transform3D(Basis.looking_at(line / long, up.rotated(way, i * 1.3)) * Basis.from_scale(Vector3(1.0, 1.0, long + 0.02)), next)
		_knobs[i].global_transform = Transform3D(Basis.looking_at(line / long, up.rotated(way, i * 2.1)), last)
		last = next
	# The whole forearm hangs on behind the palm: its own elbow is hidden in the last joints.
	var first := _bits[0].global_position if joints > 0 else from
	var ahead := (to - first).normalized() if to.distance_to(first) > 0.05 else way
	_hand.global_transform = Transform3D(Basis.looking_at(ahead, above if absf(ahead.dot(above)) < 0.95 else aside), to - ahead * (_long + 0.1))
	HorrorMoves.fingers(_fingers, "", -0.35, 1.0, _time, 0.16 * (1.0 - grip))
	for i in 5:
		HorrorMoves.close_finger(_fingers, "", i, smoothstep(i * 0.16, i * 0.16 + 0.36, grip))
