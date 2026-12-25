extends AbilityEffect
## A flying cut: a torn sheet of light as wide as `radius` to each side, open like a wake behind its edge. It flies
## towards -Z. The upright one cuts a glowing line into the floor.

## The edge is bent like a drawn bow, so that whoever sent it sees its shape from behind.
const ARCH := 0.30
const COLUMNS := 28
const ROWS := 9
const ECHOES := 2
const SCARS := 14
const SCAR_STEP := 1.5

var _mat: ShaderMaterial
var _halo_mat: ShaderMaterial
var _slash_mat: ShaderMaterial
var _sheet: MeshInstance3D
var _halo: MeshInstance3D
var _slash: MeshInstance3D
var _echoes: Array[MeshInstance3D] = []
var _echo_mat: ShaderMaterial
var _bits: CPUParticles3D
var _scars: Array[MeshInstance3D] = []
var _scar_mats: Array[ShaderMaterial] = []
var _scar_ages: Array[float] = []
var _start := Vector3.INF
var _last_scar := Vector3.ZERO


func _get_fade_duration() -> float:
	return 0.5


## Two sheets that meet in the leading edge and gape behind it, so that the cut has a body from every side.
static func _wake(gape: float, long: float) -> Mesh:
	return EffectCache.mesh("blade_wake_%.2f_%.2f" % [gape, long], func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for level in 3:
			var up := [-1.0, 1.0, 0.0][level] as float
			for r in ROWS:
				for c in COLUMNS:
					for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var u := float(c + corner.x) / COLUMNS
						var v := float(r + corner.y) / ROWS
						var x := u * 2.0 - 1.0
						var bow := 1.0 - x * x
						st.set_normal(Vector3.UP)
						st.set_uv(Vector2(u, v))
						st.add_vertex(Vector3(x * (1.0 - 0.10 * v), up * gape * sqrt(v) * (0.35 + 0.65 * bow) + ARCH * bow, -0.46 * bow + v * long * (0.25 + 0.75 * bow)))
		return st.commit())


## The stroke that sends the cut: a crescent facing the one who struck.
static func _stroke() -> Mesh:
	return EffectCache.mesh("blade_wave_stroke", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in 6:
			for c in 36:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := float(c + corner.x) / 36.0
					var v := float(r + corner.y) / 6.0
					var angle := lerpf(-1.25, 1.25, u)
					var far := 1.0 - v * 0.42 * cos(angle * 1.2)
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(u, v))
					st.add_vertex(Vector3(sin(angle) * far * 1.05, cos(angle) * far - 0.62, -0.35 * cos(angle)))
		return st.commit())


func _sheet_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/effects/blade_wave.gdshader")
	mat.set_shader_parameter("glow", 1.0 if Graphics.high else 0.25)
	mat.set_shader_parameter("drawn", 0.0 if Graphics.high else 1.0)
	mat.set_shader_parameter("seed", randf() * 50.0)
	return mat


func _build_effect(_radius_val: float) -> void:
	_mat = _sheet_material()
	_halo_mat = _sheet_material()
	_sheet = BloodFx.part(self, _wake(0.17, 0.95), _mat, "Sheet")
	_halo = BloodFx.part(self, _wake(0.34, 1.45), _halo_mat, "Halo")
	_slash_mat = _sheet_material()
	_slash = BloodFx.part(self, _stroke(), _slash_mat, "Stroke")
	_slash.top_level = true
	_slash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_echo_mat = _sheet_material()
	for i in ECHOES:
		_echoes.append(BloodFx.part(self, _wake(0.17, 0.95), _echo_mat, "Echo%d" % i))
	for i in SCARS:
		var mat := ShaderMaterial.new()
		mat.shader = EffectCache.GROUND_CRACKS_SHADER
		mat.set_shader_parameter("crack_color", DuelFx.AZURE_CORE)
		mat.set_shader_parameter("lava_color", DuelFx.AZURE)
		mat.set_shader_parameter("scorch_color", DuelFx.AZURE_INK)
		mat.set_shader_parameter("seed", randf() * TAU)
		mat.set_shader_parameter("spread", 1.0)
		var scar := BloodFx.part(self, EffectCache.get_unit_floor_quad(), mat, "Scar%d" % i)
		scar.top_level = true
		scar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		scar.visible = false
		_scars.append(scar)
		_scar_mats.append(mat)
		_scar_ages.append(-1.0)
	_bits = DuelFx.sparks(self, true, 46, 0.45, 4.0)
	_bits.one_shot = false
	_bits.explosiveness = 0.0
	_bits.local_coords = false
	_bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX


func _on_play(_duration_val: float, radius_val: float) -> void:
	_bits.emission_box_extents = Vector3(radius_val * 0.8, 0.05, 0.1)
	_bits.emitting = true
	_update_effect(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	_bits.emitting = false


func _scar_floor() -> void:
	# Only an upright cut is close enough to the floor.
	if absf(global_basis.x.normalized().y) < 0.7:
		return
	if _start == Vector3.INF:
		_start = global_position
		_last_scar = _start
	if global_position.distance_to(_last_scar) < SCAR_STEP:
		return
	_last_scar = global_position
	var next := _scar_ages.find(-1.0)
	if next < 0:
		return
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 2.4, Melee.WORLD_MASK)
	var floor_ := get_world_3d().direct_space_state.intersect_ray(query)
	if floor_.is_empty() or floor_.normal.y < 0.8:
		return
	var way := -global_basis.z
	_scars[next].visible = true
	_scars[next].global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)).scaled_local(Vector3(0.38, 1.0, 1.25)), floor_.position + Vector3.UP * (0.03 + 0.001 * next))
	_scar_ages[next] = 0.0


func _update_effect(delta: float, time: float, alpha: float) -> void:
	var open := smoothstep(0.0, 0.10, time)
	# The sheet bursts open at the end, the marks on the floor stay a little longer.
	var gone := 1.0 - alpha
	var left := maxf(1.0 - gone * 3.2, 0.0)
	for part: Array in [[_sheet, _mat, 1.0], [_halo, _halo_mat, 0.42]]:
		var node: MeshInstance3D = part[0]
		var mat: ShaderMaterial = part[1]
		node.visible = left > 0.0
		node.scale = Vector3(_radius * (1.0 + gone * 0.6), _radius * (1.0 + gone * 3.0), _radius * lerpf(0.55, 1.0, open))
		mat.set_shader_parameter("age", time)
		mat.set_shader_parameter("open", lerpf(0.15, 1.1, open))
		mat.set_shader_parameter("fade", left * part[2])
	for i in ECHOES:
		var late := smoothstep(0.03 + 0.03 * i, 0.12 + 0.03 * i, time)
		_echoes[i].visible = left > 0.0 and late > 0.0
		_echoes[i].position.z = 0.95 * (i + 1)
		_echoes[i].scale = Vector3.ONE * _radius * (0.80 - 0.18 * i)
	_echo_mat.set_shader_parameter("age", time)
	_echo_mat.set_shader_parameter("fade", left * 0.40)
	# Stays where the blade went through the air.
	var swept := time / 0.26
	_slash.visible = swept < 1.0 and is_inside_tree()
	if _slash.visible:
		if _start == Vector3.INF:
			_start = global_position
			_last_scar = _start
		_slash.global_transform = Transform3D(global_basis.orthonormalized().scaled(Vector3.ONE * _radius * lerpf(0.95, 1.35, swept)), _start - global_basis.z.normalized() * (1.7 + 1.6 * swept))
		_slash_mat.set_shader_parameter("age", time * 0.6)
		_slash_mat.set_shader_parameter("open", lerpf(0.2, 1.1, smoothstep(0.0, 0.25, swept)))
		_slash_mat.set_shader_parameter("fade", (1.0 - swept) * 0.75)
	if is_inside_tree() and alpha >= 1.0:
		_scar_floor()
	for i in SCARS:
		if _scar_ages[i] >= 0.0:
			_scar_ages[i] += delta
			var glow := exp(-_scar_ages[i] * 4.5)
			_scar_mats[i].set_shader_parameter("glow_strength", glow * 2.2)
			_scar_mats[i].set_shader_parameter("alpha_mul", minf(glow * 1.4, 1.0) * minf(alpha * 2.0, 1.0))
