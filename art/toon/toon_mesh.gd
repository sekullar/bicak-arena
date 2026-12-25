class_name ToonMesh
extends RefCounted
## Procedural smooth-normal cartoon mesh builders with crack-free outlines.


## Builds a surface of revolution around Y from (radius, y) profile rings.
static func lathe(
	profile: PackedVector2Array,
	segments := 14,
	scale_xz := Vector2.ONE,
	cap_bottom := true,
	cap_top := true
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_count := profile.size()
	var rings: Array[PackedVector3Array] = []
	for r in ring_count:
		var radius := maxf(profile[r].x, 0.0005)
		var y := profile[r].y
		var pts := PackedVector3Array()
		pts.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			pts[s] = Vector3(cos(a) * radius * scale_xz.x, y, sin(a) * radius * scale_xz.y)
		rings.append(pts)

	for r in ring_count - 1:
		var a_ring := rings[r]
		var b_ring := rings[r + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad(st, a_ring[s], a_ring[ns], b_ring[ns], b_ring[s])

	if cap_bottom and ring_count > 0:
		var bottom_y := profile[0].y
		var center := Vector3(0.0, bottom_y, 0.0)
		var first := rings[0]
		for s in segments:
			var ns := (s + 1) % segments
			_tri(st, center, first[ns], first[s])

	if cap_top and ring_count > 0:
		var top_y := profile[ring_count - 1].y
		var center := Vector3(0.0, top_y, 0.0)
		var last := rings[ring_count - 1]
		for s in segments:
			var ns := (s + 1) % segments
			_tri(st, center, last[s], last[ns])

	st.index()
	st.generate_normals()
	return st.commit()


## Sweeps a circular cross-section along a 3D polyline.
static func curved_tube(
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	segments := 10,
	aspect := Vector2.ONE,
	cap_start := true,
	cap_end := true
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var count := points.size()
	var rings: Array[PackedVector3Array] = []
	var prev_up := Vector3.UP

	for i in count:
		var tangent: Vector3
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == count - 1:
			tangent = (points[count - 1] - points[count - 2]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP

		var right := tangent.cross(prev_up)
		if right.length_squared() < 0.0001:
			right = tangent.cross(Vector3.RIGHT)
		right = right.normalized()
		var up := right.cross(tangent).normalized()
		prev_up = up

		var rad := maxf(radii[i], 0.0005)
		var ring := PackedVector3Array()
		ring.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			var offset := right * (cos(a) * rad * aspect.x) + up * (sin(a) * rad * aspect.y)
			ring[s] = points[i] + offset
		rings.append(ring)

	for i in count - 1:
		var a_ring := rings[i]
		var b_ring := rings[i + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad(st, a_ring[s], a_ring[ns], b_ring[ns], b_ring[s])

	if cap_start and count > 0:
		var c := points[0]
		var first := rings[0]
		for s in segments:
			var ns := (s + 1) % segments
			_tri(st, c, first[ns], first[s])

	if cap_end and count > 0:
		var c := points[count - 1]
		var last := rings[count - 1]
		for s in segments:
			var ns := (s + 1) % segments
			_tri(st, c, last[s], last[ns])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a smooth beveled box centered at origin so inverted-hull outlines never split.
static func beveled_box(size: Vector3, bevel := 0.03) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := minf(bevel, minf(hx, minf(hy, hz)) * 0.45)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# Subdivided sphere-projected-to-rounded-box gives completely watertight smooth normals.
	var steps := 4
	var dirs: Array[Vector3] = [
		Vector3.RIGHT, Vector3.LEFT,
		Vector3.UP, Vector3.DOWN,
		Vector3.BACK, Vector3.FORWARD,
	]
	var inner := Vector3(hx - b, hy - b, hz - b)

	for face_dir in dirs:
		var axis_u: Vector3
		var axis_v: Vector3
		if absf(face_dir.y) > 0.5:
			axis_u = Vector3.RIGHT
			axis_v = Vector3.FORWARD if face_dir.y > 0.0 else Vector3.BACK
		elif absf(face_dir.x) > 0.5:
			axis_u = Vector3.FORWARD if face_dir.x > 0.0 else Vector3.BACK
			axis_v = Vector3.UP
		else:
			axis_u = Vector3.RIGHT if face_dir.z > 0.0 else Vector3.LEFT
			axis_v = Vector3.UP

		for iy in steps:
			for ix in steps:
				var u0 := -1.0 + 2.0 * float(ix) / float(steps)
				var u1 := -1.0 + 2.0 * float(ix + 1) / float(steps)
				var v0 := -1.0 + 2.0 * float(iy) / float(steps)
				var v1 := -1.0 + 2.0 * float(iy + 1) / float(steps)

				var p00 := _rounded_box_point(face_dir + axis_u * u0 + axis_v * v0, inner, b)
				var p10 := _rounded_box_point(face_dir + axis_u * u1 + axis_v * v0, inner, b)
				var p11 := _rounded_box_point(face_dir + axis_u * u1 + axis_v * v1, inner, b)
				var p01 := _rounded_box_point(face_dir + axis_u * u0 + axis_v * v1, inner, b)
				_quad(st, p00, p01, p11, p10)

	st.index()
	st.generate_normals()
	return st.commit()


static func _rounded_box_point(cube_dir: Vector3, inner: Vector3, bevel: float) -> Vector3:
	var n := cube_dir.normalized()
	var clamped := Vector3(
		clampf(cube_dir.x, -1.0, 1.0) * inner.x,
		clampf(cube_dir.y, -1.0, 1.0) * inner.y,
		clampf(cube_dir.z, -1.0, 1.0) * inner.z
	)
	return clamped + n * bevel


## Builds a smooth diamond-section double-edged blade along -Z (or any axis via transform).
## Each entry in sections is Vector4(z, left_x, right_x, half_thickness).
static func blade(sections: Array[Vector4]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var rings: Array[PackedVector3Array] = []
	for s in sections:
		var z := s.x
		var lx := s.y
		var rx := s.z
		var ht := maxf(s.w, 0.001)
		var mx := (lx + rx) * 0.5
		rings.append(PackedVector3Array([
			Vector3(lx, 0.0, z),
			Vector3(mx, ht, z),
			Vector3(rx, 0.0, z),
			Vector3(mx, -ht, z),
		]))

	var increasing_z := sections.size() < 2 or sections[sections.size() - 1].x >= sections[0].x
	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		for k in 4:
			var nk := (k + 1) % 4
			if increasing_z:
				_quad(st, a[k], a[nk], b[nk], b[k])
			else:
				_quad(st, a[k], b[k], b[nk], a[nk])

	# Cap base and tip.
	var first := rings[0]
	var last := rings[rings.size() - 1]
	if increasing_z:
		_tri(st, first[0], first[2], first[1])
		_tri(st, first[0], first[3], first[2])
		_tri(st, last[0], last[1], last[2])
		_tri(st, last[0], last[2], last[3])
	else:
		_tri(st, first[0], first[1], first[2])
		_tri(st, first[0], first[2], first[3])
		_tri(st, last[0], last[2], last[1])
		_tri(st, last[0], last[3], last[2])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a thick stylized ribbon (scarf, sash, hair tail) with smooth rounded edges.
static func ribbon_segment(width: float, length: float, thickness := 0.025, taper := 0.85) -> ArrayMesh:
	var hw0 := width * 0.5
	var hw1 := hw0 * taper
	var ht := thickness * 0.5
	var sections: Array[Vector4] = [
		Vector4(0.0, -hw0, hw0, ht),
		Vector4(length * 0.5, -(hw0 + hw1) * 0.5, (hw0 + hw1) * 0.5, ht),
		Vector4(length, -hw1, hw1, ht * 0.85),
	]
	return blade(sections)


static func make_instance(
	mesh: Mesh,
	material: Material,
	node_name := "",
	pos := Vector3.ZERO,
	rot_deg := Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	return mi


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)
