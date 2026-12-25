class_name ToonSculpt
extends RefCounted
## Static mesh cache and sculpted vertex-colored procedural mesh builders for stylized characters and weapons.

static var _cache: Dictionary = {}


static func cached(key: String, builder: Callable) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key] as ArrayMesh
	var mesh := builder.call() as ArrayMesh
	_cache[key] = mesh
	return mesh


## Builds a contoured surface of revolution with per-ring (rx, rz, y, z_offset, shade)
## and optional radial harmonic sculpting (for muscle contours, flutes, or hand-hewn facets).
static func sculpted_lathe(
	rings_data: Array,
	segments := 16,
	cap_bottom := true,
	cap_top := true,
	harmonic_amp := 0.0,
	harmonic_freq := 2.0,
	harmonic_phase := 0.0,
	outline_weight := 1.0
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var ring_count := rings_data.size()
	var rings: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []

	for r in ring_count:
		var d: Array = rings_data[r]
		var rx: float = maxf(float(d[0]), 0.0005)
		var rz: float = maxf(float(d[1]), 0.0005)
		var y: float = float(d[2])
		var z_off: float = float(d[3]) if d.size() > 3 else 0.0
		var shade: float = float(d[4]) if d.size() > 4 else 1.0
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		pts.resize(segments)
		cols.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			var h := 1.0 + harmonic_amp * cos(harmonic_freq * a + harmonic_phase)
			pts[s] = Vector3(cos(a) * rx * h, y, sin(a) * rz * h + z_off)
			var c_val := clampf(shade * (1.0 + harmonic_amp * 0.45 * cos(harmonic_freq * a + harmonic_phase)), 0.45, 1.15)
			cols[s] = Color(c_val, c_val, c_val, outline_weight)
		rings.append(pts)
		colors.append(cols)

	for r in ring_count - 1:
		var a_ring := rings[r]
		var b_ring := rings[r + 1]
		var a_col := colors[r]
		var b_col := colors[r + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, a_ring[s], a_col[s], a_ring[ns], a_col[ns], b_ring[ns], b_col[ns], b_ring[s], b_col[s])

	if cap_bottom and ring_count > 0:
		var d0: Array = rings_data[0]
		var z0: float = float(d0[3]) if d0.size() > 3 else 0.0
		var sh0: float = float(d0[4]) if d0.size() > 4 else 1.0
		var center := Vector3(0.0, float(d0[2]), z0)
		var c_col := Color(sh0 * 0.92, sh0 * 0.92, sh0 * 0.92, outline_weight)
		var first := rings[0]
		var f_col := colors[0]
		for s in segments:
			var ns := (s + 1) % segments
			_tri_c(st, center, c_col, first[ns], f_col[ns], first[s], f_col[s])

	if cap_top and ring_count > 0:
		var dn: Array = rings_data[ring_count - 1]
		var zn: float = float(dn[3]) if dn.size() > 3 else 0.0
		var shn: float = float(dn[4]) if dn.size() > 4 else 1.0
		var center := Vector3(0.0, float(dn[2]), zn)
		var c_col := Color(shn, shn, shn, outline_weight)
		var last := rings[ring_count - 1]
		var l_col := colors[ring_count - 1]
		for s in segments:
			var ns := (s + 1) % segments
			_tri_c(st, center, c_col, last[s], l_col[s], last[ns], l_col[ns])

	st.index()
	st.generate_normals()
	return st.commit()


## Sweeps a smooth parallel-transported tube along a 3D curve with per-point vertex shading
## and optional growth-ring ribs (great for horns, hair locks, curved straps, and tails).
static func curved_tube_shaded(
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	shades: PackedFloat32Array,
	segments := 12,
	aspect := Vector2.ONE,
	cap_start := true,
	cap_end := true,
	outline_weight := 1.0,
	ring_groove_amp := 0.0,
	ring_groove_freq := 0.0
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var count := points.size()
	var rings: Array[PackedVector3Array] = []
	var cols: Array[Color] = []

	var prev_tangent := Vector3.ZERO
	var right := Vector3.RIGHT
	var up := Vector3.UP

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

		if i == 0:
			var ref := Vector3.UP if absf(tangent.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
			right = tangent.cross(ref).normalized()
			up = right.cross(tangent).normalized()
		else:
			var axis := prev_tangent.cross(tangent)
			var sin_a := axis.length()
			if sin_a > 0.0001:
				var angle := asin(clampf(sin_a, -1.0, 1.0))
				var q := Quaternion(axis / sin_a, angle)
				right = (q * right).normalized()
				up = right.cross(tangent).normalized()
		prev_tangent = tangent

		var t := float(i) / maxf(float(count - 1), 1.0)
		var groove := 1.0
		var groove_shade := 1.0
		if ring_groove_amp > 0.0001 and ring_groove_freq > 0.0:
			var g := sin(t * ring_groove_freq * TAU)
			groove = 1.0 + ring_groove_amp * g
			groove_shade = 1.0 + 0.09 * g

		var rad := maxf(radii[i] * groove, 0.0005)
		var ring := PackedVector3Array()
		ring.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			var offset := right * (cos(a) * rad * aspect.x) + up * (sin(a) * rad * aspect.y)
			ring[s] = points[i] + offset
		rings.append(ring)

		var sh := clampf((shades[i] if i < shades.size() else 1.0) * groove_shade, 0.45, 1.15)
		cols.append(Color(sh, sh, sh, outline_weight))

	for i in count - 1:
		var a_ring := rings[i]
		var b_ring := rings[i + 1]
		var ca := cols[i]
		var cb := cols[i + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, a_ring[s], ca, a_ring[ns], ca, b_ring[ns], cb, b_ring[s], cb)

	if cap_start and count > 0:
		var c := points[0]
		var first := rings[0]
		var c0 := cols[0]
		for s in segments:
			var ns := (s + 1) % segments
			_tri_c(st, c, c0, first[ns], c0, first[s], c0)

	if cap_end and count > 0:
		var c := points[count - 1]
		var last := rings[count - 1]
		var cn := cols[count - 1]
		for s in segments:
			var ns := (s + 1) % segments
			_tri_c(st, c, cn, last[s], cn, last[ns], cn)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a 3D helical wrapped leather grip around Y with visible overlapping diagonal coils and cavity grooves.
static func helical_wrap(
	y_start: float,
	y_end: float,
	radius_start: float,
	radius_end: float,
	turns := 6.0,
	ridge_depth := 0.0055,
	segments := 16,
	steps_per_turn := 6,
	scale_xz := Vector2.ONE,
	outline_weight := 0.55
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var y_steps := maxi(int(ceilf(turns * float(steps_per_turn))), 8)
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []

	for iy in y_steps + 1:
		var v := float(iy) / float(y_steps)
		var y := lerpf(y_start, y_end, v)
		var base_r := lerpf(radius_start, radius_end, v)
		var end_fade := smoothstep(0.0, 0.07, v) * smoothstep(1.0, 0.93, v)
		var pts := PackedVector3Array()
		var c_arr := PackedColorArray()
		pts.resize(segments)
		c_arr.resize(segments)
		for s in segments:
			var u := float(s) / float(segments)
			var a := TAU * u
			var phase := fposmod(v * turns + u, 1.0)
			# Asymmetric overlapping strap profile: steep tuck at seam, plump raised leather band.
			var groove := sin(phase * PI)
			var profile := pow(maxf(groove, 0.0), 0.58)
			var r := base_r + ridge_depth * (profile * 1.15 - 0.25) * end_fade
			pts[s] = Vector3(cos(a) * r * scale_xz.x, y, sin(a) * r * scale_xz.y)
			var shade := lerpf(0.56, 1.08, profile) * lerpf(0.80, 1.0, end_fade)
			c_arr[s] = Color(shade, shade, shade, outline_weight)
		rings.append(pts)
		cols.append(c_arr)

	for iy in y_steps:
		var a_ring := rings[iy]
		var b_ring := rings[iy + 1]
		var a_col := cols[iy]
		var b_col := cols[iy + 1]
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, a_ring[s], a_col[s], a_ring[ns], a_col[ns], b_ring[ns], b_col[ns], b_ring[s], b_col[s])

	# Cap ends cleanly.
	var c_bot := Vector3(0.0, y_start, 0.0)
	var c_top := Vector3(0.0, y_end, 0.0)
	var col_end := Color(0.72, 0.72, 0.72, outline_weight)
	for s in segments:
		var ns := (s + 1) % segments
		_tri_c(st, c_bot, col_end, rings[0][ns], cols[0][ns], rings[0][s], cols[0][s])
		_tri_c(st, c_top, col_end, rings[y_steps][s], cols[y_steps][s], rings[y_steps][ns], cols[y_steps][ns])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a crisp forged chamfered block centered at origin, with optional Z taper and cavity-shaded bevels.
static func chamfered_block(
	size: Vector3,
	bevel := 0.024,
	taper_back := 1.0,
	taper_front := 1.0,
	bevel_shade := 0.90,
	outline_weight := 1.0
) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := minf(bevel, minf(hx, minf(hy, hz)) * 0.44)

	# 4 Z-stations: back face, back bevel, front bevel, front face.
	var z_vals := PackedFloat32Array([-hz, -hz + b, hz - b, hz])
	var z_scales := PackedFloat32Array([
		taper_back * 0.96,
		taper_back,
		taper_front,
		taper_front * 0.96,
	])
	var inset_vals := PackedFloat32Array([b, 0.0, 0.0, b])
	var shades := PackedFloat32Array([bevel_shade, 1.0, 1.0, bevel_shade * 1.06])

	# Octagonal 8-vertex chamfered cross-section in XY.
	var rings: Array[PackedVector3Array] = []
	var r_cols: Array[Color] = []
	for iz in 4:
		var ins := inset_vals[iz]
		var sc := z_scales[iz]
		var sx := maxf((hx - ins) * sc, 0.002)
		var sy := maxf((hy - ins) * sc, 0.002)
		var cb := minf(b * 0.92 * sc, minf(sx, sy) * 0.48)
		var z := z_vals[iz]
		rings.append(PackedVector3Array([
			Vector3(sx - cb, sy, z),
			Vector3(sx, sy - cb, z),
			Vector3(sx, -sy + cb, z),
			Vector3(sx - cb, -sy, z),
			Vector3(-sx + cb, -sy, z),
			Vector3(-sx, -sy + cb, z),
			Vector3(-sx, sy - cb, z),
			Vector3(-sx + cb, sy, z),
		]))
		var sh := shades[iz]
		r_cols.append(Color(sh, sh, sh, outline_weight))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	for iz in 3:
		var a := rings[iz]
		var b_r := rings[iz + 1]
		var ca := r_cols[iz]
		var cb := r_cols[iz + 1]
		for k in 8:
			var nk := (k + 1) % 8
			_quad_c(st, a[k], ca, a[nk], ca, b_r[nk], cb, b_r[k], cb)

	# Back cap (-Z) and front cap (+Z).
	var back_c := Vector3(0.0, 0.0, -hz)
	var front_c := Vector3(0.0, 0.0, hz)
	var col_back := Color(bevel_shade * 0.95, bevel_shade * 0.95, bevel_shade * 0.95, outline_weight)
	var col_front := Color(1.06, 1.06, 1.06, outline_weight)
	for k in 8:
		var nk := (k + 1) % 8
		_tri_c(st, back_c, col_back, rings[0][nk], r_cols[0], rings[0][k], r_cols[0])
		_tri_c(st, front_c, col_front, rings[3][k], r_cols[3], rings[3][nk], r_cols[3])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a layered curved axe blade surface in YZ with mirrored X thickness.
## `stations` is an Array of rows; each row is an Array of points [y, z, half_x, shade].
## Every row must have the same number of points (from socket back toward cutting front).
static func blade_sheet(stations: Array, outline_weight := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var rows := stations.size()
	var cols_n := (stations[0] as Array).size()

	var pos_p: Array[PackedVector3Array] = []
	var pos_n: Array[PackedVector3Array] = []
	var col_grid: Array[PackedColorArray] = []

	for r in rows:
		var row: Array = stations[r]
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vc := PackedColorArray()
		vp.resize(cols_n)
		vn.resize(cols_n)
		vc.resize(cols_n)
		for c in cols_n:
			var pt: Array = row[c]
			var y: float = float(pt[0])
			var z: float = float(pt[1])
			var hx: float = maxf(float(pt[2]), 0.0012)
			var sh: float = float(pt[3]) if pt.size() > 3 else 1.0
			vp[c] = Vector3(hx, y, z)
			vn[c] = Vector3(-hx, y, z)
			vc[c] = Color(sh, sh, sh, outline_weight)
		pos_p.append(vp)
		pos_n.append(vn)
		col_grid.append(vc)

	# +X and -X cheek faces.
	for r in rows - 1:
		for c in cols_n - 1:
			# +X face outward winding (Y increases with r, Z decreases with c -> normal +X).
			_quad_c(
				st,
				pos_p[r][c], col_grid[r][c],
				pos_p[r + 1][c], col_grid[r + 1][c],
				pos_p[r + 1][c + 1], col_grid[r + 1][c + 1],
				pos_p[r][c + 1], col_grid[r][c + 1]
			)
			# -X face outward winding.
			_quad_c(
				st,
				pos_n[r][c], col_grid[r][c],
				pos_n[r][c + 1], col_grid[r][c + 1],
				pos_n[r + 1][c + 1], col_grid[r + 1][c + 1],
				pos_n[r + 1][c], col_grid[r + 1][c]
			)

	# Stitch perimeter edges watertight: back (c = 0), front (c = cols_n - 1), bottom (r = 0), top (r = rows - 1).
	for r in rows - 1:
		# Back edge (+Z normal).
		_quad_c(
			st,
			pos_p[r][0], col_grid[r][0],
			pos_n[r][0], col_grid[r][0],
			pos_n[r + 1][0], col_grid[r + 1][0],
			pos_p[r + 1][0], col_grid[r + 1][0]
		)
		# Front cutting edge (-Z normal).
		var lc := cols_n - 1
		_quad_c(
			st,
			pos_p[r][lc], col_grid[r][lc],
			pos_p[r + 1][lc], col_grid[r + 1][lc],
			pos_n[r + 1][lc], col_grid[r + 1][lc],
			pos_n[r][lc], col_grid[r][lc]
		)

	for c in cols_n - 1:
		# Bottom edge (-Y normal).
		_quad_c(
			st,
			pos_p[0][c], col_grid[0][c],
			pos_p[0][c + 1], col_grid[0][c + 1],
			pos_n[0][c + 1], col_grid[0][c + 1],
			pos_n[0][c], col_grid[0][c]
		)
		# Top edge (+Y normal).
		var lr := rows - 1
		_quad_c(
			st,
			pos_p[lr][c], col_grid[lr][c],
			pos_n[lr][c], col_grid[lr][c],
			pos_n[lr][c + 1], col_grid[lr][c + 1],
			pos_p[lr][c + 1], col_grid[lr][c + 1]
		)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a faceted 6-vertex cross-section blade along -Z with clear central ridge and bevel.
## Each section is [z, back_x, ridge_x, bevel_x, edge_x, ridge_half_y, bevel_half_y, shade].
static func ridged_knife_blade(sections: Array, outline_weight := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var rings: Array[PackedVector3Array] = []
	var r_cols: Array[PackedColorArray] = []

	for s_raw in sections:
		var s: Array = s_raw
		var z: float = float(s[0])
		var bx: float = float(s[1])
		var rx: float = float(s[2])
		var vx: float = float(s[3])
		var ex: float = float(s[4])
		var ry: float = maxf(float(s[5]), 0.001)
		var vy: float = maxf(float(s[6]), 0.0008)
		var sh: float = float(s[7]) if s.size() > 7 else 1.0
		var ring := PackedVector3Array([
			Vector3(bx, 0.0, z),
			Vector3(rx, ry, z),
			Vector3(vx, vy, z),
			Vector3(ex, 0.0, z),
			Vector3(vx, -vy, z),
			Vector3(rx, -ry, z),
		])
		var c_arr := PackedColorArray([
			Color(sh * 0.80, sh * 0.80, sh * 0.84, outline_weight),
			Color(sh * 1.06, sh * 1.06, sh * 1.08, outline_weight),
			Color(sh * 0.94, sh * 0.96, sh * 1.00, outline_weight),
			Color(sh * 1.12, sh * 1.12, sh * 1.12, outline_weight),
			Color(sh * 0.94, sh * 0.96, sh * 1.00, outline_weight),
			Color(sh * 1.06, sh * 1.06, sh * 1.08, outline_weight),
		])
		rings.append(ring)
		r_cols.append(c_arr)

	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ca := r_cols[i]
		var cb := r_cols[i + 1]
		for k in 6:
			var nk := (k + 1) % 6
			_quad_c(st, a[k], ca[k], b[k], cb[k], b[nk], cb[nk], a[nk], ca[nk])

	# Cap base (i = 0) and tip (i = last).
	var first := rings[0]
	var cf := r_cols[0]
	var center_f := (first[0] + first[3]) * 0.5
	var col_f := Color(0.82, 0.82, 0.86, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		_tri_c(st, center_f, col_f, first[k], cf[k], first[nk], cf[nk])

	var last := rings[rings.size() - 1]
	var cl := r_cols[rings.size() - 1]
	var center_l := (last[0] + last[3]) * 0.5
	var col_l := Color(1.08, 1.08, 1.08, outline_weight)
	for k in 6:
		var nk := (k + 1) % 6
		_tri_c(st, center_l, col_l, last[nk], cl[nk], last[k], cl[k])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a stylized pleated cloth ribbon along +Z with fabric folds and cavity-darkened creases.
static func pleated_ribbon(
	width_start: float,
	width_end: float,
	length: float,
	thickness := 0.024,
	folds := 2,
	fold_depth := 0.011,
	arch_y := 0.012,
	split_tip := 0.0,
	outline_weight := 1.0
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var z_segs := 5
	var x_segs := maxi(folds * 4, 6)
	var top_grid: Array[PackedVector3Array] = []
	var bot_grid: Array[PackedVector3Array] = []
	var col_grid: Array[PackedColorArray] = []

	for iz in z_segs + 1:
		var v := float(iz) / float(z_segs)
		var w := lerpf(width_start, width_end, v)
		var z_base := v * length
		var ht := thickness * 0.5 * lerpf(1.0, 0.72, v)
		var arch := sin(v * PI) * arch_y
		var vt := PackedVector3Array()
		var vb := PackedVector3Array()
		var vc := PackedColorArray()
		vt.resize(x_segs + 1)
		vb.resize(x_segs + 1)
		vc.resize(x_segs + 1)
		for ix in x_segs + 1:
			var u := float(ix) / float(x_segs)
			var xn := (u - 0.5) * 2.0
			var x := xn * w * 0.5
			var notch := 0.0
			if split_tip > 0.001 and v > 0.6:
				var tip_t := (v - 0.6) / 0.4
				notch = (1.0 - absf(xn)) * split_tip * tip_t
			var z := z_base - notch
			var edge_fade := 1.0 - xn * xn * 0.65
			var pleat := cos(xn * float(folds) * PI) * fold_depth * edge_fade * (0.45 + 0.55 * v)
			var edge_ht := ht * (0.35 + 0.65 * sqrt(maxf(1.0 - xn * xn, 0.0)))
			vt[ix] = Vector3(x, arch + pleat + edge_ht, z)
			vb[ix] = Vector3(x, arch + pleat - edge_ht, z)
			var sh := clampf(0.84 + 0.22 * cos(xn * float(folds) * PI) * edge_fade + 0.06 * v, 0.65, 1.10)
			vc[ix] = Color(sh, sh, sh, outline_weight)
		top_grid.append(vt)
		bot_grid.append(vb)
		col_grid.append(vc)

	for iz in z_segs:
		for ix in x_segs:
			# Top surface (+Y).
			_quad_c(
				st,
				top_grid[iz][ix], col_grid[iz][ix],
				top_grid[iz][ix + 1], col_grid[iz][ix + 1],
				top_grid[iz + 1][ix + 1], col_grid[iz + 1][ix + 1],
				top_grid[iz + 1][ix], col_grid[iz + 1][ix]
			)
			# Bottom surface (-Y).
			_quad_c(
				st,
				bot_grid[iz][ix], col_grid[iz][ix],
				bot_grid[iz + 1][ix], col_grid[iz + 1][ix],
				bot_grid[iz + 1][ix + 1], col_grid[iz + 1][ix + 1],
				bot_grid[iz][ix + 1], col_grid[iz][ix + 1]
			)

	# Side hems & end caps.
	for iz in z_segs:
		_quad_c(st, top_grid[iz][0], col_grid[iz][0], top_grid[iz + 1][0], col_grid[iz + 1][0],
			bot_grid[iz + 1][0], col_grid[iz + 1][0], bot_grid[iz][0], col_grid[iz][0])
		_quad_c(st, top_grid[iz][x_segs], col_grid[iz][x_segs], bot_grid[iz][x_segs], col_grid[iz][x_segs],
			bot_grid[iz + 1][x_segs], col_grid[iz + 1][x_segs], top_grid[iz + 1][x_segs], col_grid[iz + 1][x_segs])
	for ix in x_segs:
		_quad_c(st, top_grid[0][ix], col_grid[0][ix], bot_grid[0][ix], col_grid[0][ix],
			bot_grid[0][ix + 1], col_grid[0][ix + 1], top_grid[0][ix + 1], col_grid[0][ix + 1])
		_quad_c(st, top_grid[z_segs][ix], col_grid[z_segs][ix], top_grid[z_segs][ix + 1], col_grid[z_segs][ix + 1],
			bot_grid[z_segs][ix + 1], col_grid[z_segs][ix + 1], bot_grid[z_segs][ix], col_grid[z_segs][ix])

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a merged cluster of tapered organic fur tufts radiating upward/outward from origin.
static func fur_tuft_cluster(
	count := 3,
	length := 0.14,
	radius := 0.032,
	spread_deg := 26.0,
	curve_z := 0.04,
	outline_weight := 0.55
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var segs := 6
	for k in count:
		var frac := 0.0 if count <= 1 else (float(k) / float(count - 1) - 0.5) * 2.0
		var ang := deg_to_rad(frac * spread_deg)
		var len_k := length * (1.0 - absf(frac) * 0.20)
		var rad_k := radius * (1.0 - absf(frac) * 0.16)
		var dir := Vector3(sin(ang), cos(ang), 0.0).normalized()
		var side := Vector3(cos(ang), -sin(ang), 0.0).normalized()
		var fwd := Vector3(0.0, 0.0, 1.0)

		var ring_pts: Array[PackedVector3Array] = []
		var ring_shades := PackedFloat32Array([0.74, 0.92, 1.02, 1.08])
		var ring_t := PackedFloat32Array([0.0, 0.38, 0.75, 1.0])
		var ring_r := PackedFloat32Array([rad_k, rad_k * 0.78, rad_k * 0.36, 0.003])

		for ri in 4:
			var t := ring_t[ri]
			var center := dir * (t * len_k) + fwd * (t * t * curve_z)
			var pts := PackedVector3Array()
			pts.resize(segs)
			for s in segs:
				var a := TAU * float(s) / float(segs)
				pts[s] = center + side * (cos(a) * ring_r[ri]) + fwd * (sin(a) * ring_r[ri] * 0.75)
			ring_pts.append(pts)

		for ri in 3:
			var ca := Color(ring_shades[ri], ring_shades[ri], ring_shades[ri], outline_weight)
			var cb := Color(ring_shades[ri + 1], ring_shades[ri + 1], ring_shades[ri + 1], outline_weight)
			for s in segs:
				var ns := (s + 1) % segs
				_quad_c(st, ring_pts[ri][s], ca, ring_pts[ri][ns], ca, ring_pts[ri + 1][ns], cb, ring_pts[ri + 1][s], cb)

		var tip := dir * len_k + fwd * curve_z
		var tip_c := Color(1.08, 1.08, 1.08, outline_weight)
		for s in segs:
			var ns := (s + 1) % segs
			_tri_c(st, tip, tip_c, ring_pts[3][s], tip_c, ring_pts[3][ns], tip_c)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a merged ring of low-poly dome rivets around Y so multiple rivets cost only 1 draw call.
static func rivet_ring(
	count: int,
	radius_x: float,
	radius_z: float,
	y: float,
	rivet_r := 0.011,
	rivet_h := 0.008,
	angle_offset := 0.0,
	outline_weight := 0.30
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	for i in count:
		var a := angle_offset + TAU * float(i) / float(count)
		var pos := Vector3(cos(a) * radius_x, y, sin(a) * radius_z)
		var normal := Vector3(cos(a) / maxf(radius_x, 0.001), 0.0, sin(a) / maxf(radius_z, 0.001)).normalized()
		_add_dome_rivet(st, pos, normal, rivet_r, rivet_h, outline_weight)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a merged set of dome rivets at arbitrary (pos, normal) pairs.
static func rivet_set(
	positions: PackedVector3Array,
	normals: PackedVector3Array,
	rivet_r := 0.012,
	rivet_h := 0.008,
	outline_weight := 0.30
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	for i in positions.size():
		_add_dome_rivet(st, positions[i], normals[i].normalized(), rivet_r, rivet_h, outline_weight)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a raised 3D stylized bull head & sweeping horns emblem centered in YZ on face x = 0,
## protruding toward `dir_x` (+1.0 or -1.0). Ready to mount directly onto both sides of Bulli's axe blade.
static func bull_emblem(dir_x: float, scale := 1.0, outline_weight := 0.32) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	var relief := 0.015 * scale
	var n := Vector3(dir_x, 0.0, 0.0)

	# Stylized bull cranium + snout shield polygon in (y, z) coordinates (z negative = toward blade front).
	# Here "up" of the bull head points along +Y, and the head faces outward along dir_x, symmetric in Z!
	var head_pts: Array[Vector2] = [
		Vector2(0.042, 0.000),   # crown center
		Vector2(0.036, 0.032),   # upper brow R
		Vector2(0.014, 0.038),   # cheek R
		Vector2(-0.022, 0.024),  # snout side R
		Vector2(-0.044, 0.016),  # jaw R
		Vector2(-0.048, 0.000),  # chin center
		Vector2(-0.044, -0.016), # jaw L
		Vector2(-0.022, -0.024), # snout side L
		Vector2(0.014, -0.038),  # cheek L
		Vector2(0.036, -0.032),  # upper brow L
	]
	_add_relief_plate(st, head_pts, dir_x, relief, scale, 0.72, 1.08, outline_weight)

	# Raised fierce brow bar across top of emblem.
	var brow_pts: Array[Vector2] = [
		Vector2(0.034, 0.036),
		Vector2(0.018, 0.034),
		Vector2(0.010, 0.000),
		Vector2(0.018, -0.034),
		Vector2(0.034, -0.036),
		Vector2(0.024, 0.000),
	]
	_add_relief_plate(st, brow_pts, dir_x, relief * 1.45, scale, 0.85, 1.14, outline_weight)

	# Raised sweeping twin bull horns curving outward and upward!
	for side_z in [-1.0, 1.0]:
		var horn_pts := PackedVector3Array([
			Vector3(dir_x * relief * 0.72, 0.028 * scale, side_z * 0.026 * scale),
			Vector3(dir_x * relief * 1.02, 0.044 * scale, side_z * 0.062 * scale),
			Vector3(dir_x * relief * 1.16, 0.074 * scale, side_z * 0.084 * scale),
			Vector3(dir_x * relief * 1.14, 0.108 * scale, side_z * 0.074 * scale),
			Vector3(dir_x * relief * 1.04, 0.128 * scale, side_z * 0.048 * scale),
		])
		var horn_r := PackedFloat32Array([
			0.016 * scale, 0.015 * scale, 0.013 * scale, 0.0098 * scale, 0.0052 * scale
		])
		_add_tube_into(st, horn_pts, horn_r, 7, 0.90, 1.16, outline_weight * 0.72)

	# Small raised nose-ring loop at bottom of bull snout.
	var ring_segs := 10
	var ring_center := Vector3(dir_x * relief * 1.24, -0.044 * scale, 0.0)
	var ring_r := 0.016 * scale
	var tube_r := 0.0052 * scale
	var ring_loop := PackedVector3Array()
	var ring_rad := PackedFloat32Array()
	for i in ring_segs + 1:
		var a := TAU * float(i) / float(ring_segs)
		ring_loop.append(ring_center + Vector3(0.0, cos(a) * ring_r, sin(a) * ring_r))
		ring_rad.append(tube_r)
	_add_tube_into(st, ring_loop, ring_rad, 6, 0.92, 1.14, outline_weight)

	st.index()
	st.generate_normals()
	return st.commit()


## Builds a smooth contoured open-front hood cowl (replaces pinched rear tube cap on Windy).
static func sculpted_hood(outline_weight := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	# Sweep along Z from open front rim around face (-0.06) to swept aerodynamic tail (+0.39).
	# Each station: [z, center_y, rx, ry, bottom_flatten, shade]
	var stations: Array = [
		[-0.075, 0.145, 0.156, 0.148, 0.18, 0.90],
		[-0.040, 0.155, 0.168, 0.158, 0.22, 1.02],
		[0.025, 0.170, 0.174, 0.162, 0.20, 1.06],
		[0.105, 0.185, 0.152, 0.144, 0.12, 1.04],
		[0.195, 0.175, 0.112, 0.104, 0.05, 0.98],
		[0.285, 0.142, 0.068, 0.064, 0.00, 0.93],
		[0.365, 0.105, 0.028, 0.026, 0.00, 0.88],
		[0.410, 0.088, 0.005, 0.005, 0.00, 0.84],
	]

	var segs := 16
	var rings: Array[PackedVector3Array] = []
	var cols: Array[PackedColorArray] = []

	for s_raw in stations:
		var s: Array = s_raw
		var z: float = float(s[0])
		var cy: float = float(s[1])
		var rx: float = float(s[2])
		var ry: float = float(s[3])
		var flat: float = float(s[4])
		var sh: float = float(s[5])

		var pts := PackedVector3Array()
		var c_arr := PackedColorArray()
		pts.resize(segs)
		c_arr.resize(segs)
		for k in segs:
			var a := TAU * float(k) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			# Subtle aerodynamic ridge at top center (sa > 0.7) and soft chin tuck below.
			var ridge := maxf(sa - 0.65, 0.0) * 0.032 * (rx / 0.16)
			var y_off := sa * ry + ridge
			if sa < 0.0:
				y_off *= (1.0 - flat)
			pts[k] = Vector3(ca * rx, cy + y_off, z)
			var crease := 1.0 - 0.10 * maxf(-sa, 0.0)
			c_arr[k] = Color(sh * crease, sh * crease, sh * crease, outline_weight)
		rings.append(pts)
		cols.append(c_arr)

	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ca := cols[i]
		var cb := cols[i + 1]
		for k in segs:
			var nk := (k + 1) % segs
			_quad_c(st, a[k], ca[k], b[k], cb[k], b[nk], cb[nk], a[nk], ca[nk])

	# Smooth folded inner collar lip at front rim (i = 0) instead of a flat disc!
	var rim := rings[0]
	var inner_rim := PackedVector3Array()
	inner_rim.resize(segs)
	var col_in := Color(0.68, 0.70, 0.78, outline_weight)
	for k in segs:
		var p := rim[k]
		inner_rim[k] = Vector3(p.x * 0.86, 0.145 + (p.y - 0.145) * 0.86, p.z + 0.035)
	for k in segs:
		var nk := (k + 1) % segs
		_quad_c(st, rim[k], cols[0][k], rim[nk], cols[0][nk], inner_rim[nk], col_in, inner_rim[k], col_in)

	# Close tiny rear tip cleanly.
	var last := rings[rings.size() - 1]
	var tip := Vector3(0.0, 0.086, 0.415)
	var col_tip := Color(0.84, 0.84, 0.88, outline_weight)
	for k in segs:
		var nk := (k + 1) % segs
		_tri_c(st, tip, col_tip, last[nk], cols[rings.size() - 1][nk], last[k], cols[rings.size() - 1][k])

	st.index()
	st.generate_normals()
	return st.commit()


static func _add_dome_rivet(
	st: SurfaceTool,
	pos: Vector3,
	normal: Vector3,
	radius: float,
	height: float,
	outline_weight: float
) -> void:
	var ref := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var u := normal.cross(ref).normalized()
	var v := u.cross(normal).normalized()
	var segs := 6
	var base := PackedVector3Array()
	var mid := PackedVector3Array()
	base.resize(segs)
	mid.resize(segs)
	for s in segs:
		var a := TAU * float(s) / float(segs)
		var dir := u * cos(a) + v * sin(a)
		base[s] = pos + dir * radius
		mid[s] = pos + dir * (radius * 0.65) + normal * (height * 0.68)
	var tip := pos + normal * height
	var c_base := Color(0.68, 0.68, 0.72, outline_weight)
	var c_mid := Color(1.02, 1.02, 1.02, outline_weight)
	var c_tip := Color(1.14, 1.14, 1.12, outline_weight)
	for s in segs:
		var ns := (s + 1) % segs
		_quad_c(st, base[s], c_base, base[ns], c_base, mid[ns], c_mid, mid[s], c_mid)
		_tri_c(st, tip, c_tip, mid[s], c_mid, mid[ns], c_mid)


static func _add_relief_plate(
	st: SurfaceTool,
	pts_yz: Array[Vector2],
	dir_x: float,
	relief: float,
	scale: float,
	base_shade: float,
	top_shade: float,
	outline_weight: float
) -> void:
	var n := pts_yz.size()
	var base_v := PackedVector3Array()
	var top_v := PackedVector3Array()
	base_v.resize(n)
	top_v.resize(n)
	var cy := 0.0
	var cz := 0.0
	for p in pts_yz:
		cy += p.x * scale
		cz += p.y * scale
	cy /= float(n)
	cz /= float(n)
	var center_top := Vector3(dir_x * relief * 1.12, cy, cz)
	for i in n:
		var y := pts_yz[i].x * scale
		var z := pts_yz[i].y * scale
		base_v[i] = Vector3(0.0, y, z)
		top_v[i] = Vector3(dir_x * relief, lerpf(y, cy, 0.16), lerpf(z, cz, 0.16))
	var cb := Color(base_shade, base_shade, base_shade, outline_weight)
	var ct := Color(top_shade, top_shade, top_shade, outline_weight)
	var cc := Color(top_shade * 1.05, top_shade * 1.05, top_shade * 1.05, outline_weight)
	for i in n:
		var ni := (i + 1) % n
		if dir_x > 0.0:
			_quad_c(st, base_v[i], cb, top_v[i], ct, top_v[ni], ct, base_v[ni], cb)
			_tri_c(st, center_top, cc, top_v[ni], ct, top_v[i], ct)
		else:
			_quad_c(st, base_v[i], cb, base_v[ni], cb, top_v[ni], ct, top_v[i], ct)
			_tri_c(st, center_top, cc, top_v[i], ct, top_v[ni], ct)


static func _add_tube_into(
	st: SurfaceTool,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	segments: int,
	shade_start: float,
	shade_end: float,
	outline_weight: float
) -> void:
	var count := points.size()
	var rings: Array[PackedVector3Array] = []
	var prev_up := Vector3.RIGHT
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
			right = tangent.cross(Vector3.UP)
		right = right.normalized()
		var up := right.cross(tangent).normalized()
		prev_up = up
		var r := maxf(radii[i], 0.0008)
		var ring := PackedVector3Array()
		ring.resize(segments)
		for s in segments:
			var a := TAU * float(s) / float(segments)
			ring[s] = points[i] + right * (cos(a) * r) + up * (sin(a) * r)
		rings.append(ring)

	for i in count - 1:
		var ta := float(i) / maxf(float(count - 1), 1.0)
		var tb := float(i + 1) / maxf(float(count - 1), 1.0)
		var sa := lerpf(shade_start, shade_end, ta)
		var sb := lerpf(shade_start, shade_end, tb)
		var ca := Color(sa, sa, sa, outline_weight)
		var cb := Color(sb, sb, sb, outline_weight)
		for s in segments:
			var ns := (s + 1) % segments
			_quad_c(st, rings[i][s], ca, rings[i][ns], ca, rings[i + 1][ns], cb, rings[i + 1][s], cb)


static func _tri_c(
	st: SurfaceTool,
	a: Vector3, ca: Color,
	b: Vector3, cb: Color,
	c: Vector3, cc: Color
) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


static func _quad_c(
	st: SurfaceTool,
	a: Vector3, ca: Color,
	b: Vector3, cb: Color,
	c: Vector3, cc: Color,
	d: Vector3, cd: Color
) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cc)
	st.add_vertex(c)
	st.set_color(cd)
	st.add_vertex(d)
