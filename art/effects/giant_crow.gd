extends AbilityEffect
## Morvi giant crow: a huge purple crow with spread wings (span exactly 2 * radius), flying along -Z.
## The game moves the root; the effect only animates the wing beat, afterimages and feather streams.
## stop() (or the end of `duration`) bursts it into feathers within 0.6 s.

const DEFAULT_RADIUS := 2.5
const BURST_TIME := 0.6
const FLAP_PERIOD := 1.15
const SHOULDER := Vector3(0.16, 0.06, -0.10)
const INNER_LEN := 0.40
const SOLID_COUNT := 14

# Mesh parts are built once for all crows (keyed by wing side).
static var _wing_parts: Dictionary = {}
static var _body_parts: Dictionary = {}
static var _wing_geo: Dictionary = {}

var _scale_factor := 1.0
var _rig: Node3D
var _bob: Node3D
var _body_frame: Node3D
var _head: Node3D
var _tail: Node3D
var _eyes: Array[MeshInstance3D] = []
var _pivots: Array[Node3D] = []
var _outers: Array[Node3D] = []
var _ghosts: Array[MeshInstance3D] = []
var _ghost_mats: Array[StandardMaterial3D] = []
var _streaks: Array[MeshInstance3D] = []
var _streak_mats: Array[ShaderMaterial] = []
var _trail_black: CPUParticles3D
var _trail_violet: CPUParticles3D
var _burst_black: CPUParticles3D
var _burst_violet: CPUParticles3D
var _burst_ring: MeshInstance3D
var _burst_ring_mat: ShaderMaterial
var _solids: Array[MeshInstance3D] = []
var _s_vel: Array[Vector3] = []
var _s_spin: Array[Vector3] = []
var _burst_started := false
var _beat_time := 0.0
var _base_radius := DEFAULT_RADIUS


func stop() -> void:
	super.stop()
	# The burst needs the full 0.6 s (the base class would cut it at 0.22 s).
	_fade_time = BURST_TIME


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 1.0


func _get_fade_duration() -> float:
	return BURST_TIME


#region Mesh building

static func _mat_deep() -> ShaderMaterial:
	return EffectCache.material("morvi_deep_toon", func() -> Material:
		var mat := ToonMaterial.create(Color(0.27, 0.10, 0.48), 0.02, 0.0, 0.7)
		ToonMaterial.with_shadow_tint(mat, Color(0.22, 0.10, 0.44), 0.22)
		mat.set_shader_parameter("rim_color", Color(0.95, 0.5, 1.0))
		mat.set_shader_parameter("rim_threshold", 0.5)
		return mat
	) as ShaderMaterial


static func _fan_dir(side: float, phi: float) -> Vector3:
	return Vector3(side * sin(phi), 0.0, cos(phi))


## Inner wing (shoulder to wrist): covert rows, secondaries, glowing tips, arm and edge line. Origin = shoulder.
static func _build_inner_wing(side: float) -> Dictionary:
	var sec := SurfaceTool.new()
	sec.begin(Mesh.PRIMITIVE_TRIANGLES)
	sec.set_smooth_group(0)
	var cov := SurfaceTool.new()
	cov.begin(Mesh.PRIMITIVE_TRIANGLES)
	cov.set_smooth_group(0)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.set_smooth_group(0)

	var sec_len: Array[float] = [0.54, 0.56, 0.56, 0.54, 0.52, 0.49, 0.46]
	for i in 7:
		var k := float(i) / 6.0
		var phi := lerpf(-0.14, 0.26, k)
		var base := Vector3(side * (0.03 + 0.06 * float(i)), -0.006 * float(i), 0.0)
		var d := _fan_dir(side, phi)
		EffectCache.append_feather_blade(sec, base, d, Vector3.UP, sec_len[i], 0.064, 0.010, 0.10, 0.86, 1.12)
		EffectCache.append_feather_blade(glow, base + Vector3(0.0, 0.004, 0.0), d, Vector3.UP, sec_len[i], 0.064, 0.010, 0.10, 1.0, 1.0, 0.80, 1.0, 1.07)
		# Coverts: two shorter rows on top.
		var b2 := Vector3(side * (0.03 + 0.06 * float(i)), 0.026, -0.03)
		EffectCache.append_feather_blade(cov, b2, d, Vector3.UP, 0.34, 0.062, 0.010, 0.10, 0.84, 1.1)
		var b3 := Vector3(side * (0.03 + 0.06 * float(i)), 0.048, -0.075)
		EffectCache.append_feather_blade(cov, b3, d, Vector3.UP, 0.19, 0.060, 0.010, 0.10, 0.9, 1.16)

	var arm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.02), Vector3(side * 0.14, 0.012, -0.035),
		Vector3(side * 0.28, 0.014, -0.05), Vector3(side * INNER_LEN, 0.01, -0.055),
	])
	var arm_r := PackedFloat32Array([0.055, 0.05, 0.045, 0.042])
	var arm_s := PackedFloat32Array([0.95, 1.0, 1.05, 1.05])
	var arm := ToonSculpt.curved_tube_shaded(arm_pts, arm_r, arm_s, 8, Vector2(1.0, 0.8), true, true, 1.0)

	var edge_pts := PackedVector3Array([
		Vector3(side * 0.02, 0.058, -0.075), Vector3(side * 0.14, 0.066, -0.09),
		Vector3(side * 0.28, 0.068, -0.10), Vector3(side * INNER_LEN, 0.064, -0.10),
	])
	var edge_r := PackedFloat32Array([0.016, 0.016, 0.014, 0.012])
	var edge_s := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	var edge := ToonSculpt.curved_tube_shaded(edge_pts, edge_r, edge_s, 6, Vector2.ONE, true, true, 0.3)

	return {
		"secondaries": EffectCache.commit_smooth(sec),
		"coverts": EffectCache.commit_smooth(cov),
		"glow": EffectCache.commit_smooth(glow),
		"arm": arm,
		"edge": edge,
	}


## Outer wing (wrist to tip): fanned primaries, glowing tips and a gold wrist spur. Origin = wrist.
static func _build_outer_wing(side: float) -> Dictionary:
	var pri := SurfaceTool.new()
	pri.begin(Mesh.PRIMITIVE_TRIANGLES)
	pri.set_smooth_group(0)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow.set_smooth_group(0)
	var cov := SurfaceTool.new()
	cov.begin(Mesh.PRIMITIVE_TRIANGLES)
	cov.set_smooth_group(0)
	var spur := SurfaceTool.new()
	spur.begin(Mesh.PRIMITIVE_TRIANGLES)
	spur.set_smooth_group(0)

	var pri_len: Array[float] = [0.58, 0.61, 0.62, 0.60, 0.57, 0.52, 0.46, 0.40]
	for j in 8:
		var k := float(j) / 7.0
		var phi := lerpf(0.10, 0.98, pow(k, 1.15))
		var base := Vector3(side * (0.02 + 0.046 * float(j)), -0.006 * float(j), -0.01)
		var d := _fan_dir(side, phi)
		EffectCache.append_feather_blade(pri, base, d, Vector3.UP, pri_len[j], 0.056, 0.010, 0.22, 0.86, 1.14)
		EffectCache.append_feather_blade(glow, base + Vector3(0.0, 0.004, 0.0), d, Vector3.UP, pri_len[j], 0.056, 0.010, 0.22, 1.0, 1.0, 0.74, 1.0, 1.08)
		if j < 6:
			var b2 := Vector3(side * (0.02 + 0.05 * float(j)), 0.028, -0.04)
			EffectCache.append_feather_blade(cov, b2, d, Vector3.UP, 0.27, 0.054, 0.010, 0.18, 0.84, 1.1)

	# Gold wrist spur pointing forward.
	EffectCache.append_feather_blade(spur, Vector3(0.0, 0.03, -0.045), Vector3(side * 0.25, 0.0, -1.0), Vector3.UP, 0.2, 0.034, 0.016, 0.0, 0.9, 1.15)
	return {
		"primaries": EffectCache.commit_smooth(pri),
		"glow": EffectCache.commit_smooth(glow),
		"coverts": EffectCache.commit_smooth(cov),
		"spur": EffectCache.commit_smooth(spur),
	}


static func _get_wing(side: float) -> Dictionary:
	var key := "R" if side > 0.0 else "L"
	if not _wing_parts.has(key):
		var inner := _build_inner_wing(side)
		var outer := _build_outer_wing(side)
		_wing_parts[key] = {"inner": inner, "outer": outer}
		# Measure the furthest point of the outer wing: it defines the span.
		var tip := Vector3.ZERO
		var best := -INF
		for part in ["primaries", "glow"]:
			var arrays := (outer[part] as ArrayMesh).surface_get_arrays(0)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts:
				if v.x * side > best:
					best = v.x * side
					tip = v
		_wing_geo[key] = tip
	return _wing_parts[key] as Dictionary


static func _wing_tip(side: float) -> Vector3:
	_get_wing(side)
	return _wing_geo["R" if side > 0.0 else "L"] as Vector3


## Scale that keeps the wing tip at exactly x = +-1.0 for the given flap angles (right wing; mirrored by the caller).
static func _span_scale(a1: float, a2: float) -> float:
	var tip := _wing_tip(1.0)
	var ox := cos(a2) * tip.x - sin(a2) * tip.y
	var oy := sin(a2) * tip.x + cos(a2) * tip.y
	var tx := cos(a1) * (INNER_LEN + ox) - sin(a1) * oy
	return (1.0 - SHOULDER.x) / maxf(tx, 0.1)


## Everything on the body axis, built in "lathe space" (+Y forward, +Z up, +X right); the body frame turns it to -Z.
static func _get_body() -> Dictionary:
	if not _body_parts.is_empty():
		return _body_parts
	var d: Dictionary = {}

	d["body"] = ToonSculpt.sculpted_lathe([
		[0.02, 0.02, -0.46, 0.0, 0.7],
		[0.10, 0.09, -0.36, 0.0, 0.82],
		[0.21, 0.20, -0.18, 0.0, 0.95],
		[0.26, 0.25, 0.0, 0.0, 1.02],
		[0.25, 0.25, 0.16, 0.0, 1.06],
		[0.18, 0.19, 0.30, 0.02, 1.08],
		[0.11, 0.12, 0.40, 0.04, 1.08],
	], 14, true, true, 0.04, 3.0, 0.5, 1.0)

	d["head"] = ToonSculpt.sculpted_lathe([
		[0.10, 0.10, 0.30, 0.05, 0.9],
		[0.17, 0.17, 0.39, 0.06, 1.0],
		[0.19, 0.18, 0.47, 0.07, 1.06],
		[0.165, 0.155, 0.56, 0.065, 1.08],
		[0.10, 0.10, 0.63, 0.05, 1.04],
		[0.03, 0.03, 0.68, 0.045, 1.0],
	], 14, true, true, 0.0, 2.0, 0.0, 1.0)

	# Upper mandible (big hooked blade) and lower mandible.
	d["beak_up"] = ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(0.0, 0.58, 0.045), Vector3(0.0, 0.72, 0.04), Vector3(0.0, 0.86, 0.01), Vector3(0.0, 0.99, -0.07)]),
		PackedFloat32Array([0.092, 0.075, 0.044, 0.004]),
		PackedFloat32Array([1.1, 1.05, 1.0, 1.1]),
		10, Vector2(1.0, 0.92), true, true, 1.0)
	d["beak_low"] = ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(0.0, 0.58, 0.0), Vector3(0.0, 0.70, -0.015), Vector3(0.0, 0.82, -0.04), Vector3(0.0, 0.91, -0.075)]),
		PackedFloat32Array([0.07, 0.054, 0.03, 0.004]),
		PackedFloat32Array([0.85, 0.85, 0.9, 1.0]),
		8, Vector2(1.0, 0.8), true, true, 1.0)

	# Angry brow slabs and bone-white eye marks.
	var brow := SurfaceTool.new()
	brow.begin(Mesh.PRIMITIVE_TRIANGLES)
	brow.set_smooth_group(0)
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	bone.set_smooth_group(0)
	for s in [-1.0, 1.0]:
		var sd: float = s
		EffectCache.append_feather_blade(brow, Vector3(sd * 0.04, 0.575, 0.145), Vector3(sd * 1.0, -0.22, -0.05), Vector3.UP, 0.19, 0.04, 0.028, 0.0, 0.9, 1.2)
		EffectCache.append_feather_blade(bone, Vector3(sd * 0.125, 0.50, 0.09), Vector3(sd * 0.35, -1.0, 0.1), Vector3.UP, 0.2, 0.028, 0.012, 0.0, 0.95, 1.1)
	d["brow"] = EffectCache.commit_smooth(brow)
	d["marks"] = EffectCache.commit_smooth(bone)

	# Crest feathers swept back from the crown, neck ruff and bone collar.
	var crest := SurfaceTool.new()
	crest.begin(Mesh.PRIMITIVE_TRIANGLES)
	crest.set_smooth_group(0)
	for c in 5:
		var off := float(c - 2)
		EffectCache.append_feather_blade(crest, Vector3(off * 0.05, 0.40, 0.235 - absf(off) * 0.02), Vector3(off * 0.16, -1.0, 0.42 - absf(off) * 0.06), Vector3.UP, 0.34 - absf(off) * 0.04, 0.05, 0.012, 0.1, 0.9, 1.15)
	d["crest"] = EffectCache.commit_smooth(crest)

	var ruff := SurfaceTool.new()
	ruff.begin(Mesh.PRIMITIVE_TRIANGLES)
	ruff.set_smooth_group(0)
	for r in 14:
		var a := TAU * float(r) / 14.0
		var o := Vector3(cos(a) * 0.14, 0.31 + 0.02 * sin(a * 3.0), 0.05 + sin(a) * 0.14)
		var dir := Vector3(cos(a) * 0.55, -0.85, sin(a) * 0.55 + 0.1)
		EffectCache.append_feather_blade(ruff, o, dir, Vector3.UP, 0.30, 0.05, 0.012, 0.0, 0.88, 1.12)
	d["ruff"] = EffectCache.commit_smooth(ruff)

	var collar := SurfaceTool.new()
	collar.begin(Mesh.PRIMITIVE_TRIANGLES)
	collar.set_smooth_group(0)
	for k in 7:
		var a2 := lerpf(-1.25, 1.25, float(k) / 6.0)
		var o2 := Vector3(sin(a2) * 0.17, 0.36 + 0.02 * cos(a2), 0.04 - cos(a2) * 0.14)
		var dir2 := Vector3(sin(a2) * 0.5, 0.65, -0.75)
		EffectCache.append_feather_blade(collar, o2, dir2, Vector3.UP, 0.16, 0.026, 0.014, 0.0, 0.95, 1.12)
	d["collar"] = EffectCache.commit_smooth(collar)

	# Tail fan: purple under-layer, plum top layer, glowing tips.
	var tail_under := SurfaceTool.new()
	tail_under.begin(Mesh.PRIMITIVE_TRIANGLES)
	tail_under.set_smooth_group(0)
	var tail_top := SurfaceTool.new()
	tail_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	tail_top.set_smooth_group(0)
	var tail_glow := SurfaceTool.new()
	tail_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	tail_glow.set_smooth_group(0)
	for t in 7:
		var th := lerpf(-0.5, 0.5, float(t) / 6.0)
		var dir3 := Vector3(sin(th), -cos(th), 0.03)
		var len := 0.62 - absf(th) * 0.28
		var o3 := Vector3(sin(th) * 0.04, -0.34, -0.015)
		EffectCache.append_feather_blade(tail_under, o3, dir3, Vector3(0.0, 0.0, 1.0), len, 0.07, 0.011, 0.05, 0.86, 1.1)
		EffectCache.append_feather_blade(tail_glow, o3 + Vector3(0.0, 0.0, 0.003), dir3, Vector3(0.0, 0.0, 1.0), len, 0.07, 0.011, 0.05, 1.0, 1.0, 0.8, 1.0, 1.07)
		if t > 0 and t < 6:
			var th2 := th * 0.85
			var dir4 := Vector3(sin(th2), -cos(th2), 0.05)
			EffectCache.append_feather_blade(tail_top, Vector3(sin(th2) * 0.03, -0.30, 0.02), dir4, Vector3(0.0, 0.0, 1.0), len * 0.8, 0.066, 0.011, 0.05, 0.9, 1.12)
	d["tail_under"] = EffectCache.commit_smooth(tail_under)
	d["tail_top"] = EffectCache.commit_smooth(tail_top)
	d["tail_glow"] = EffectCache.commit_smooth(tail_glow)

	# Legs and bone talons.
	var legs := SurfaceTool.new()
	legs.begin(Mesh.PRIMITIVE_TRIANGLES)
	legs.set_smooth_group(0)
	var claws := SurfaceTool.new()
	claws.begin(Mesh.PRIMITIVE_TRIANGLES)
	claws.set_smooth_group(0)
	for s in [-1.0, 1.0]:
		var sd2: float = s
		EffectCache.append_feather_blade(legs, Vector3(sd2 * 0.10, -0.12, -0.18), Vector3(sd2 * 0.05, -0.55, -0.85), Vector3.UP, 0.2, 0.034, 0.03, 0.0, 0.9, 1.0)
		for c2 in 3:
			var spread := float(c2 - 1)
			EffectCache.append_feather_blade(claws, Vector3(sd2 * 0.12, -0.20, -0.31), Vector3(sd2 * 0.03 + spread * 0.16, 0.65, -0.5), Vector3.UP, 0.15, 0.016, 0.012, -0.2, 0.95, 1.15)
	d["legs"] = EffectCache.commit_smooth(legs)
	d["claws"] = EffectCache.commit_smooth(claws)

	# Flat silhouette copy for the afterimages (everything in the neutral pose, merged into one mesh).
	_body_parts = d
	return d


## One merged mesh of the whole crow in its neutral pose (rig space: -Z forward, unit half-span).
static func _get_ghost_mesh() -> ArrayMesh:
	return EffectCache.mesh("morvi_crow_ghost", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var frame := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
		var body := _get_body()
		for key in ["body", "head", "beak_up", "beak_low", "crest", "ruff", "tail_under", "tail_top"]:
			st.append_from(body[key] as ArrayMesh, 0, frame)
		for side in [-1.0, 1.0]:
			var sd: float = side
			var wing := _get_wing(sd)
			var f := _span_scale(0.0, 0.0)
			var pivot := Transform3D(Basis.from_scale(Vector3.ONE * f), Vector3(SHOULDER.x * sd, SHOULDER.y, SHOULDER.z))
			var outer := pivot * Transform3D(Basis.IDENTITY, Vector3(sd * INNER_LEN, 0.0, 0.0))
			for key in ["secondaries", "coverts"]:
				st.append_from((wing["inner"] as Dictionary)[key] as ArrayMesh, 0, pivot)
			for key in ["primaries", "coverts"]:
				st.append_from((wing["outer"] as Dictionary)[key] as ArrayMesh, 0, outer)
		return st.commit()
	) as ArrayMesh

#endregion


func _mi(mesh: Mesh, mat: Material, parent: Node3D, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.3, 3.0)
	var plum := EffectCache.get_morvi_plum_material()
	var purple := EffectCache.get_morvi_purple_material()
	var deep := _mat_deep()
	var glow := EffectCache.get_morvi_glow_material()
	var bone := EffectCache.get_morvi_bone_material()
	var gold := EffectCache.get_morvi_gold_material()
	var eye_mat := EffectCache.get_morvi_eye_material()

	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	_bob = Node3D.new()
	_bob.name = "Bob"
	_rig.add_child(_bob)

	# Body axis parts (lathe space turned so +Y points to -Z).
	var body := _get_body()
	_body_frame = Node3D.new()
	_body_frame.name = "BodyFrame"
	_body_frame.rotation.x = -PI * 0.5
	_bob.add_child(_body_frame)
	_mi(body["body"] as Mesh, plum, _body_frame, "Body")
	_mi(body["legs"] as Mesh, plum, _body_frame, "Legs")
	_mi(body["claws"] as Mesh, bone, _body_frame, "Claws")
	_mi(body["ruff"] as Mesh, deep, _body_frame, "Ruff")
	_mi(body["collar"] as Mesh, bone, _body_frame, "BoneCollar")

	_tail = Node3D.new()
	_tail.name = "Tail"
	_tail.position = Vector3(0.0, -0.34, 0.0)
	_body_frame.add_child(_tail)
	var tail_off := -_tail.position
	_mi(body["tail_under"] as Mesh, purple, _tail, "TailUnder").position = tail_off
	_mi(body["tail_top"] as Mesh, plum, _tail, "TailTop").position = tail_off
	_mi(body["tail_glow"] as Mesh, glow, _tail, "TailGlow").position = tail_off

	_head = Node3D.new()
	_head.name = "Head"
	var neck := Vector3(0.0, 0.30, 0.05)
	_head.position = neck
	_body_frame.add_child(_head)
	for part in [["head", plum], ["beak_up", gold], ["beak_low", gold], ["brow", deep], ["marks", bone], ["crest", plum]]:
		var pm := _mi(body[part[0]] as Mesh, part[1] as Material, _head, String(part[0]).capitalize())
		pm.position = -neck
	for s in [-1.0, 1.0]:
		var sd: float = s
		var eye := _mi(EffectCache.mesh("morvi_crow_eye", func() -> Mesh:
			var m := SphereMesh.new()
			m.radius = 0.5
			m.height = 1.0
			m.radial_segments = 10
			m.rings = 6
			return m
		), eye_mat, _head, "Eye")
		eye.position = Vector3(sd * 0.115, 0.53, 0.095) - neck
		eye.scale = Vector3(0.075, 0.06, 0.085)
		_eyes.append(eye)

	# Wings: shoulder pivot -> inner wing -> wrist node -> outer wing.
	for side in [1.0, -1.0]:
		var sd: float = side
		var wing := _get_wing(sd)
		var inner := wing["inner"] as Dictionary
		var outer := wing["outer"] as Dictionary
		var pivot := Node3D.new()
		pivot.name = "WingR" if sd > 0.0 else "WingL"
		pivot.position = Vector3(SHOULDER.x * sd, SHOULDER.y, SHOULDER.z)
		_bob.add_child(pivot)
		_pivots.append(pivot)
		_mi(inner["coverts"] as Mesh, plum, pivot, "Coverts")
		_mi(inner["secondaries"] as Mesh, deep, pivot, "Secondaries")
		_mi(inner["glow"] as Mesh, glow, pivot, "SecondaryTips")
		_mi(inner["arm"] as Mesh, plum, pivot, "Arm")
		_mi(inner["edge"] as Mesh, glow, pivot, "LeadingEdge")
		var wrist := Node3D.new()
		wrist.name = "Wrist"
		wrist.position = Vector3(sd * INNER_LEN, 0.0, 0.0)
		pivot.add_child(wrist)
		_outers.append(wrist)
		_mi(outer["coverts"] as Mesh, plum, wrist, "OuterCoverts")
		_mi(outer["primaries"] as Mesh, purple, wrist, "Primaries")
		_mi(outer["glow"] as Mesh, glow, wrist, "PrimaryTips")
		_mi(outer["spur"] as Mesh, gold, wrist, "WristSpur")

		# Streak ribbon flowing back from the wing tip.
		var sm := EffectCache.make_morvi_stream_material()
		sm.set_shader_parameter("body_color", Color(0.30, 0.10, 0.60))
		sm.set_shader_parameter("glow_color", Color(0.96, 0.44, 1.0))
		sm.set_shader_parameter("strands", 2.0)
		sm.set_shader_parameter("flow_speed", 4.0)
		sm.set_shader_parameter("flow_dir", -1.0)
		sm.set_shader_parameter("opacity", 0.8)
		sm.set_shader_parameter("rim_gain", 0.0)
		sm.set_shader_parameter("bottom_fade", 0.02)
		sm.set_shader_parameter("top_fade", 0.8)
		sm.set_shader_parameter("side_fade", 0.25)
		var streak := _mi(EffectCache.get_morvi_streamer_mesh(), sm, wrist, "TipStreak")
		streak.position = _wing_tip(sd)
		streak.scale = Vector3(0.16, 1.0, 3.0)
		_streaks.append(streak)
		_streak_mats.append(sm)

	# Afterimages: three translucent copies of the neutral crow behind it.
	var ghost_mesh := _get_ghost_mesh()
	for g in 3:
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		gm.albedo_color = Color(0.62, 0.22, 0.98, 0.3)
		gm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		gm.distance_fade_min_distance = 2.5
		gm.distance_fade_max_distance = 7.0
		var gi := _mi(ghost_mesh, gm, _rig, "Afterimage%d" % g)
		gi.position = Vector3(0.0, 0.0, 0.95 * float(g + 1))
		gi.scale = Vector3.ONE * (1.0 - 0.05 * float(g + 1))
		_ghosts.append(gi)
		_ghost_mats.append(gm)

	_build_particles()


func _make_feathers(node_name: String, amount: int, lifetime: float, ramp: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.mesh = EffectCache.get_morvi_feather_mesh()
	p.amount = amount
	p.lifetime = lifetime
	p.lifetime_randomness = 0.25
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -420.0
	p.angular_velocity_max = 420.0
	p.particle_flag_align_y = true
	p.particle_flag_rotate_y = true
	p.color_ramp = _make_gradient(ramp)
	p.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.12, 1.0), Vector2(0.7, 1.0), Vector2(1.0, 0.0)])
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _build_particles() -> void:
	var black_ramp: Array = [
		[0.0, Color(0.42, 0.20, 0.60, 1.0)],
		[0.7, Color(0.30, 0.14, 0.44, 1.0)],
		[1.0, Color(0.16, 0.07, 0.26, 0.0)],
	]
	var violet_ramp: Array = [
		[0.0, Color(1.0, 0.55, 1.0, 1.0)],
		[0.7, Color(0.78, 0.32, 1.0, 1.0)],
		[1.0, Color(0.46, 0.16, 0.86, 0.0)],
	]
	# Feathers shed along the flight path stay in the world: 2 x 20.
	for i in 2:
		var p := _make_feathers("TrailFeathers%d" % i, 20, 0.9, black_ramp if i == 0 else violet_ramp)
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.direction = Vector3(0.0, 0.2, 1.0)
		p.spread = 70.0
		p.gravity = Vector3(0.0, -1.2, 0.0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 2.0
		p.damping_min = 0.3
		p.damping_max = 0.8
		if i == 0:
			_trail_black = p
		else:
			_trail_violet = p
	# Burst feathers when the crow ends: 2 x 36.
	for i in 2:
		var p := _make_feathers("BurstFeathers%d" % i, 36, 0.55, black_ramp if i == 0 else violet_ramp)
		p.one_shot = true
		p.explosiveness = 0.95
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.direction = Vector3.UP
		p.spread = 180.0
		p.gravity = Vector3(0.0, -4.0, 0.0)
		p.damping_min = 2.0
		p.damping_max = 4.0
		if i == 0:
			_burst_black = p
		else:
			_burst_violet = p

	# Solid feathers thrown out in the burst.
	var feather_mesh := EffectCache.get_morvi_blade_feather_mesh()
	for i in SOLID_COUNT:
		var mi := _mi(feather_mesh, EffectCache.get_morvi_purple_material() if i % 3 == 0 else EffectCache.get_morvi_plum_material(), self, "BurstSolid%d" % i)
		mi.visible = false
		_solids.append(mi)
		_s_vel.append(Vector3.ZERO)
		_s_spin.append(Vector3.ZERO)

	# Vertical shock ring at the end.
	_burst_ring_mat = ShaderMaterial.new()
	_burst_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_burst_ring_mat.set_shader_parameter("main_color", Color(0.58, 0.20, 0.98))
	_burst_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.7, 1.0))
	_burst_ring_mat.set_shader_parameter("ring_thickness", 0.12)
	_burst_ring_mat.set_shader_parameter("ring_radius", 0.84)
	_burst_ring_mat.set_shader_parameter("streak_count", 14.0)
	_burst_ring_mat.set_shader_parameter("streak_amp", 0.2)
	_burst_ring = _mi(EffectCache.get_unit_xy_quad(), _burst_ring_mat, self, "BurstRing")
	_burst_ring.visible = false


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.3, 3.0)
	_burst_started = false
	_beat_time = 0.0
	_base_radius = radius_val
	_rig.scale = Vector3.ONE * radius_val
	_burst_ring.visible = false
	for s in _solids:
		s.visible = false
	var r := radius_val
	for p in [_trail_black, _trail_violet]:
		var ps := p as CPUParticles3D
		ps.emission_box_extents = Vector3(r * 0.7, r * 0.12, r * 0.35)
		ps.scale_amount_min = 0.9 * _scale_factor
		ps.scale_amount_max = 1.8 * _scale_factor
		ps.emitting = true
	for p in [_burst_black, _burst_violet]:
		var ps := p as CPUParticles3D
		ps.emission_sphere_radius = r * 0.45
		ps.initial_velocity_min = 5.0 * _scale_factor
		ps.initial_velocity_max = 13.0 * _scale_factor
		ps.scale_amount_min = 1.0 * _scale_factor
		ps.scale_amount_max = 2.0 * _scale_factor
		ps.emitting = false
	_update_visuals(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	if _burst_started:
		return
	_burst_started = true
	_trail_black.emitting = false
	_trail_violet.emitting = false
	_emit_burst(_burst_black)
	_emit_burst(_burst_violet)
	_burst_ring.visible = true
	_burst_ring.position = Vector3(0.0, 0.0, 0.0)
	var r := _base_radius
	for i in SOLID_COUNT:
		var a := float(i) * 2.39996
		var lift := fposmod(float(i) * 0.618, 1.0) - 0.3
		var sp := (6.0 + 8.0 * fposmod(float(i) * 0.381, 1.0)) * _scale_factor
		_s_vel[i] = Vector3(cos(a), lift * 0.8, sin(a)).normalized() * sp
		_s_spin[i] = Vector3(sin(float(i) * 1.7), cos(float(i) * 2.3), sin(float(i) * 3.1 + 1.0)).normalized() * (5.0 + 7.0 * fposmod(float(i) * 0.47, 1.0))
		_solids[i].position = Vector3(cos(a) * r * 0.55, lift * r * 0.15, sin(a) * r * 0.2)
		_solids[i].basis = Basis(_s_spin[i].normalized(), float(i)) * Basis.from_scale(Vector3.ONE * 0.01)
		_solids[i].visible = true


func _update_effect(delta: float, time: float, alpha: float) -> void:
	_update_visuals(delta, time, alpha)


func _update_visuals(delta: float, time: float, alpha: float) -> void:
	_beat_time += delta if not _burst_started else 0.0
	var r := _base_radius
	var intro := 1.0 - pow(1.0 - clampf(time / 0.22, 0.0, 1.0), 3.0)
	var phase := _beat_time / FLAP_PERIOD * TAU

	# Slow majestic wing beat: the outer wing lags behind and bends more.
	var a1 := 0.30 * sin(phase) - 0.04
	var a2 := 0.55 * sin(phase - 0.95)
	var fold := (1.0 - intro) * 1.1
	for i in 2:
		var sd := 1.0 if i == 0 else -1.0
		var pivot := _pivots[i]
		var e1 := a1 + fold
		var e2 := a2 - fold * 0.8
		pivot.rotation.z = sd * e1
		_outers[i].rotation.z = sd * e2
		# Uniform scale keeps the tip at exactly +-1.0 (times the radius) at every phase.
		pivot.scale = Vector3.ONE * _span_scale(e1, e2)
	_bob.position.y = 0.045 * sin(phase - 0.35)
	_bob.rotation.z = 0.035 * sin(phase * 0.5)
	_tail.rotation.x = 0.16 * sin(phase - 1.3)
	_head.rotation.x = -0.07 * sin(phase - 0.6)
	var eye_pulse := 1.0 + 0.12 * sin(time * 9.0)
	for eye in _eyes:
		eye.scale = Vector3(0.075, 0.06, 0.085) * eye_pulse

	# Afterimages breathe with the beat.
	for g in _ghosts.size():
		var gi := _ghosts[g]
		gi.position.z = (0.95 + 0.04 * sin(phase)) * float(g + 1)
		_ghost_mats[g].albedo_color.a = (0.30 - 0.085 * float(g)) * intro * (alpha if not _burst_started else 0.0)

	for sm in _streak_mats:
		sm.set_shader_parameter("alpha_mul", intro * (alpha if not _burst_started else 0.0))

	# Trail emitters sit on the body (they spawn in the world).
	_trail_black.position = Vector3(0.0, 0.0, 0.3 * r)
	_trail_violet.position = Vector3(0.0, 0.0, 0.3 * r)

	if _burst_started:
		var bt := (1.0 - alpha) * BURST_TIME
		var pop := smoothstep(0.0, 0.05, bt) * (1.0 - smoothstep(0.05, 0.2, bt))
		var k := 1.0 - smoothstep(0.0, 0.2, bt)
		_rig.scale = Vector3.ONE * r * lerpf(1.0, 1.12, pop) * maxf(k, 0.0001)
		_rig.visible = k > 0.01
		# Ring expands in the plane of the wings' front.
		var ring_r := r * lerpf(0.4, 1.7, 1.0 - pow(1.0 - clampf(bt / 0.35, 0.0, 1.0), 2.0))
		_burst_ring.scale = Vector3(ring_r, ring_r, 1.0)
		_burst_ring_mat.set_shader_parameter("alpha_mul", clampf(1.0 - bt / 0.35, 0.0, 1.0))
		_burst_ring.visible = bt < 0.35
		for i in SOLID_COUNT:
			var mi := _solids[i]
			if delta > 0.0:
				var v := _s_vel[i]
				v.y -= 6.0 * delta
				v *= exp(-1.8 * delta)
				_s_vel[i] = v
				mi.position += v * delta
				var w := _s_spin[i]
				mi.basis = (Basis(w.normalized(), w.length() * delta) * mi.basis).orthonormalized()
			var sz := (1.0 + 0.8 * fposmod(float(i) * 0.713, 1.0)) * _scale_factor * (1.0 - smoothstep(0.35, 0.6, bt)) * smoothstep(0.0, 0.03, bt)
			mi.basis = mi.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(sz, 0.001))
			mi.visible = sz > 0.03
