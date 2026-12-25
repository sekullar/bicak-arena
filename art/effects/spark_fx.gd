class_name SparkFx
extends RefCounted
## Shared look of Zappi's effects: warm yellow lightning, white core, navy ink.

static func glow_material() -> ShaderMaterial:
	return EffectCache.material("spark_glow", func() -> Material:
		return ToonMaterial.create_emissive(Color(1.0, 0.90, 0.34), Color(1.0, 0.72, 0.10), 1.6, 0.03, 0.001)
	) as ShaderMaterial


static func ring_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	mat.set_shader_parameter("main_color", SparkLines.YELLOW)
	mat.set_shader_parameter("core_color", SparkLines.CORE)
	mat.set_shader_parameter("ink_color", SparkLines.INK)
	mat.set_shader_parameter("streak_amp", 0.35)
	mat.set_shader_parameter("streak_count", 22.0)
	mat.set_shader_parameter("spin_speed", 26.0)
	return mat


static func ball_mesh() -> Mesh:
	return EffectCache.mesh("spark_ball", func() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 16
		ball.rings = 8
		return ball
	)


## Flat lightning sign 1 m high in the XY plane, centred.
static func sign_mesh() -> ArrayMesh:
	return ToonSculpt.cached("spark_sign", func() -> ArrayMesh:
		return extrude(PackedVector2Array([Vector2(0.10, 0.50), Vector2(-0.26, -0.06), Vector2(-0.03, -0.06),
				Vector2(-0.14, -0.50), Vector2(0.26, 0.10), Vector2(0.03, 0.10), Vector2(0.24, 0.50)]), 0.05))


## Plate of the given outline with a raised middle, so that the light catches its facets.
static func extrude(outline: PackedVector2Array, half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := Geometry2D.triangulate_polygon(outline)
	for z: float in [half, -half]:
		for i in range(0, indices.size(), 3):
			var corner: Array[Vector2] = [outline[indices[i]], outline[indices[i + 1]], outline[indices[i + 2]]]
			var clockwise := (corner[1] - corner[0]).cross(corner[2] - corner[0]) < 0.0
			if clockwise != (z > 0.0):
				corner.reverse()
			for point: Vector2 in corner:
				st.set_color(Color.WHITE)
				st.set_normal(Vector3(0.0, 0.0, signf(z)))
				st.add_vertex(Vector3(point.x, point.y, z))
	var turning := 0.0
	for i in outline.size():
		turning += outline[i].cross(outline[(i + 1) % outline.size()])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		if turning < 0.0:
			var swap := a
			a = b
			b = swap
		var normal := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		var quad := [Vector3(a.x, a.y, half), Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half), Vector3(b.x, b.y, half)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color(0.72, 0.72, 0.72, 1.0))
			st.set_normal(normal)
			st.add_vertex(quad[k])
	return st.commit()


static func part(parent: Node3D, mesh: Mesh, material: Material, part_name: String) -> MeshInstance3D:
	return BloodFx.part(parent, mesh, material, part_name)


static func sparks(parent: Node3D, count: int, seconds: float, speed: float) -> CPUParticles3D:
	var bits := BloodFx.droplets(parent, count, seconds, speed)
	bits.name = "Sparks"
	bits.mesh = EffectCache.mesh("spark_bit", func() -> Mesh:
		var bit := BoxMesh.new()
		bit.size = Vector3(0.022, 0.13, 0.022)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		# Sparks right in front of the eye would cover the view.
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		mat.distance_fade_min_distance = 0.9
		mat.distance_fade_max_distance = 2.4
		bit.material = mat
		return bit
	)
	bits.color_ramp = AbilityEffect._make_gradient([[0.0, SparkLines.CORE], [0.35, SparkLines.YELLOW], [1.0, Color(1.0, 0.5, 0.05)]])
	return bits
