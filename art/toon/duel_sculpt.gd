class_name DuelSculpt
extends RefCounted
## Bent sheets with thickness for cloth and armour of Hanz and Shad.


static func _face(st: SurfaceTool, points: Array[Vector3], shades: Array[float], out: Vector3) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	# Front faces go clockwise.
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(out) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_color(Color(shades[i], shades[i], shades[i], 0.7))
		st.add_vertex(points[i])


## `place.call(u, v)` gives a point for u and v from 0 to 1, `shade.call(u, v)` its brightness.
static func sheet(place: Callable, us: Array, vs: Array, thick: float, shade: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var front: Array = []
	var back: Array = []
	var light: Array = []
	for v: float in vs:
		var a: Array[Vector3] = []
		var b: Array[Vector3] = []
		var c: Array[float] = []
		for u: float in us:
			var e := 0.004
			var du: Vector3 = place.call(minf(u + e, 1.0), v) - place.call(maxf(u - e, 0.0), v)
			var dv: Vector3 = place.call(u, minf(v + e, 1.0)) - place.call(u, maxf(v - e, 0.0))
			var normal := du.cross(dv).normalized() * thick * 0.5
			var at: Vector3 = place.call(u, v)
			a.append(at + normal)
			b.append(at - normal)
			c.append(shade.call(u, v))
		front.append(a)
		back.append(b)
		light.append(c)
	var rows := vs.size()
	var columns := us.size()
	for r in rows - 1:
		for c in columns - 1:
			var tones: Array[float] = [light[r][c], light[r][c + 1], light[r + 1][c + 1], light[r + 1][c]]
			var out: Vector3 = front[r][c] - back[r][c]
			_face(st, [front[r][c], front[r][c + 1], front[r + 1][c + 1], front[r + 1][c]], tones, out)
			var dim: Array[float] = [tones[0] * 0.78, tones[1] * 0.78, tones[2] * 0.78, tones[3] * 0.78]
			_face(st, [back[r][c], back[r][c + 1], back[r + 1][c + 1], back[r + 1][c]], dim, -out)
	for r in rows - 1:
		for c: int in [0, columns - 1]:
			var inward: Vector3 = front[r][1 if c == 0 else columns - 2] - front[r][c]
			_face(st, [front[r][c], front[r + 1][c], back[r + 1][c], back[r][c]], [light[r][c], light[r + 1][c], light[r + 1][c], light[r][c]], -inward)
	for c in columns - 1:
		for r: int in [0, rows - 1]:
			var inward: Vector3 = front[1 if r == 0 else rows - 2][c] - front[r][c]
			_face(st, [front[r][c], front[r][c + 1], back[r][c + 1], back[r][c]], [light[r][c], light[r][c + 1], light[r][c + 1], light[r][c]], -inward)
	st.generate_normals()
	# Merging drops parts without an index next to parts that have one.
	st.index()
	return st.commit()


## The same mesh with an index, so that it can be merged with others.
static func indexed(mesh: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.index()
	return st.commit()


static func steps(count: int) -> Array:
	return range(count + 1).map(func(i: int) -> float: return float(i) / count)


## Stations for rows of overlapping plates: each has a sharp step at its lower end.
static func row_steps(rows: int) -> Array:
	var stations: Array = []
	for i in rows:
		for f: float in [0.0, 0.10, 0.88, 0.985]:
			stations.append((i + f) / rows)
	stations.append(1.0)
	return stations


## 0 at the upper end of a plate, 1 at its lower end.
static func in_row(v: float, rows: int) -> float:
	return fmod(minf(v, 0.9999) * rows, 1.0)


## Rows of plates bent around the body. Radii [x, z] above and below, angles from the front to the right.
static func plates(top: float, bottom: float, above: Vector2, below: Vector2, from: float, to: float, rows: int, step := 0.013, thick := 0.012) -> ArrayMesh:
	return sheet(func(u: float, v: float) -> Vector3:
		var angle := lerpf(from, to, u)
		var out := step * in_row(v, rows)
		var size := above.lerp(below, v)
		return Vector3(sin(angle) * (size.x + out), lerpf(top, bottom, v), -cos(angle) * (size.y + out)),
		steps(maxi(roundi(absf(to - from) * 3.2), 3)), row_steps(rows), thick,
		func(_u: float, v: float) -> float: return 0.72 + 0.40 * in_row(v, rows))


## Cords that tie the rows of `plates` together: [mesh, transform] list.
static func laces(top: float, bottom: float, above: Vector2, below: Vector2, from: float, to: float, rows: int, count: int, step := 0.013) -> Array:
	var cord := ToonSculpt.chamfered_block(Vector3(0.010, absf(top - bottom) / rows * 0.52, 0.008), 0.003)
	var parts: Array = []
	for r in rows:
		for i in count:
			var v := (r + 0.40) / rows
			var angle := lerpf(from, to, (i + 0.5) / count)
			var size := above.lerp(below, v) + Vector2.ONE * (step * 0.4 + 0.008)
			var lean := atan2((below.x - above.x) / maxf(absf(top - bottom), 0.01), 1.0)
			parts.append([cord, Transform3D(Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, lean),
					Vector3(sin(angle) * size.x, lerpf(top, bottom, v), -cos(angle) * size.y))])
	return parts


## Hanging cloth with folds; torn at the lower end if `torn` > 0. Hangs along -Y from the origin, seen from +Z.
static func cloth(width: float, width_below: float, length: float, folds: float, depth: float, bend: float, torn := 0.0, seed_ := 0.0) -> ArrayMesh:
	return sheet(func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * lerpf(width, width_below, v)
		var fold := cos(u * TAU * folds + seed_) * depth * (0.25 + 0.75 * v)
		var rip := torn * smoothstep(0.55, 1.0, v) * (0.5 + 0.5 * sin(u * 23.0 + seed_ * 5.0)) * (0.6 + 0.4 * sin(u * 51.0 + seed_))
		return Vector3(x, -v * length * (1.0 - rip), fold - bend * pow(absf(u - 0.5) * 2.0, 2.0)),
		steps(maxi(roundi(folds * 6.0), 12)), steps(7), 0.010,
		func(u: float, v: float) -> float: return 0.86 + 0.24 * cos(u * TAU * folds + seed_) - 0.10 * v)
