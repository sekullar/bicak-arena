extends AbilityEffect
## Foxi chain hook: constant-size MultiMesh chain links from `from` to `to` (up to 30m) + sickle head at `to`.

const LINK_SPACING := 0.22
const MAX_LENGTH := 32.0
const MAX_LINKS := 148

var _links_mm: MultiMeshInstance3D
var _multimesh: MultiMesh
var _sickle_pivot: Node3D
var _sickle_mesh: MeshInstance3D
var _tip_ring: MeshInstance3D
var _tip_ring_mat: ShaderMaterial
var _tip_sparks: CPUParticles3D

var _from := Vector3.ZERO
var _to := Vector3(0.0, 0.0, -3.0)
var _has_stretch := false


func _get_default_radius() -> float:
	return 1.0


func _get_natural_duration() -> float:
	return 2.0


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(_radius_val: float) -> void:
	# Constant-size interlocking forged chain links via MultiMeshInstance3D (handles up to 30m+).
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.mesh = EffectCache.get_chain_link_mesh()
	_multimesh.instance_count = MAX_LINKS
	_multimesh.visible_instance_count = 0

	_links_mm = MultiMeshInstance3D.new()
	_links_mm.name = "ChainLinks"
	_links_mm.multimesh = _multimesh
	_links_mm.material_override = EffectCache.get_chain_metal_material()
	_links_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_links_mm.extra_cull_margin = 34.0
	add_child(_links_mm)

	# Sickle head positioned at `to` pointing along the chain direction.
	_sickle_pivot = Node3D.new()
	_sickle_pivot.name = "SicklePivot"
	add_child(_sickle_pivot)

	_sickle_mesh = MeshInstance3D.new()
	_sickle_mesh.name = "SickleHead"
	_sickle_mesh.mesh = EffectCache.get_sickle_head_mesh()
	_sickle_mesh.material_override = EffectCache.get_sickle_blade_material()
	# Orient sickle hook vertically so its curved blade silhouette reads boldly from side views.
	_sickle_mesh.rotation.z = PI * 0.5
	_sickle_mesh.scale = Vector3.ONE * 1.32
	_sickle_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sickle_pivot.add_child(_sickle_mesh)

	# Glowing violet/orange energy collar ring around the sickle socket.
	_tip_ring_mat = ShaderMaterial.new()
	_tip_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_tip_ring_mat.set_shader_parameter("main_color", Color(0.76, 0.44, 1.0))
	_tip_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.62, 0.18))
	_tip_ring_mat.set_shader_parameter("ring_thickness", 0.26)
	_tip_ring_mat.set_shader_parameter("ring_radius", 0.72)
	_tip_ring_mat.set_shader_parameter("streak_count", 6.0)
	_tip_ring_mat.set_shader_parameter("streak_amp", 0.20)
	_tip_ring_mat.set_shader_parameter("spin_speed", 9.0)

	_tip_ring = MeshInstance3D.new()
	_tip_ring.mesh = EffectCache.get_unit_xy_quad()
	_tip_ring.material_override = _tip_ring_mat
	_tip_ring.scale = Vector3(0.32, 0.32, 1.0)
	_tip_ring.position = Vector3(0.0, 0.0, -0.05)
	_tip_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sickle_pivot.add_child(_tip_ring)

	# Trailing fox-fire sparks off the flying sickle head (28 particles <= 120).
	_tip_sparks = CPUParticles3D.new()
	_tip_sparks.name = "SickleSparks"
	_tip_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_tip_sparks.amount = 28
	_tip_sparks.lifetime = 0.32
	_tip_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_tip_sparks.emission_sphere_radius = 0.14
	_tip_sparks.direction = Vector3.BACK
	_tip_sparks.spread = 35.0
	_tip_sparks.gravity = Vector3(0.0, -1.2, 0.0)
	_tip_sparks.initial_velocity_min = 1.2
	_tip_sparks.initial_velocity_max = 3.2
	_tip_sparks.particle_flag_align_y = true
	_tip_sparks.scale_amount_min = 0.5
	_tip_sparks.scale_amount_max = 1.05
	_tip_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.6), Vector2(0.25, 1.0), Vector2(1.0, 0.0)
	])
	_tip_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.88, 0.42, 0.96)],
		[0.45, Color(1.0, 0.50, 0.14, 0.90)],
		[1.0, Color(0.72, 0.34, 0.98, 0.0)],
	])
	_tip_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sickle_pivot.add_child(_tip_sparks)


func stretch(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	_has_stretch = true
	if not _built:
		_built = true
		_build_effect(_radius)
	_apply_chain(_fade_alpha)


## Without the head the chain just hangs on what it caught.
func show_head(on: bool) -> void:
	if _sickle_pivot != null:
		_sickle_pivot.visible = on


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_tip_sparks.emitting = true
	if _has_stretch:
		_apply_chain(1.0)
	else:
		# Default preview fallback if play() is called before stretch().
		var origin := global_position if is_inside_tree() else Vector3.ZERO
		var fwd := -global_transform.basis.z if is_inside_tree() else Vector3.FORWARD
		_from = origin + Vector3(0.0, 1.1, 0.0)
		_to = _from + fwd * 4.0
		_apply_chain(1.0)


func _on_fade_begin() -> void:
	_tip_sparks.emitting = false


func _update_effect(_delta: float, _time: float, alpha: float) -> void:
	_apply_chain(alpha)


func _apply_chain(alpha: float) -> void:
	if _links_mm == null or _sickle_pivot == null:
		return

	var delta_vec := _to - _from
	var raw_len := delta_vec.length()
	if raw_len < 0.02:
		_multimesh.visible_instance_count = 0
		_sickle_pivot.visible = false
		return

	var dist := minf(raw_len, MAX_LENGTH)
	var dir := delta_vec / raw_len
	var end_pos := _from + dir * dist

	# Build a stable orthonormal basis whose -Z axis points from `from` toward `to`.
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	var basis_world := Basis.looking_at(dir, up_ref)

	var inv_xform := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var inv_basis := inv_xform.basis
	var local_basis := (inv_basis * basis_world).orthonormalized()
	var roll_90 := Basis(Vector3.FORWARD, PI * 0.5)

	# Keep links constant size; shrink smoothly only during fade-out.
	var link_scale := maxf(alpha, 0.01)
	var scale_vec := Vector3.ONE * link_scale

	# Place constant-size interlocking links from `from` up to the sickle collar.
	var chain_span := maxf(dist - 0.14, 0.0)
	var count := mini(int(ceilf(chain_span / LINK_SPACING)), MAX_LINKS)
	_multimesh.visible_instance_count = count

	for i in count:
		var d := (float(i) + 0.5) * LINK_SPACING
		if d > chain_span:
			d = chain_span
		var wp := _from + dir * d
		var lp := inv_xform * wp
		var b := local_basis if (i % 2 == 0) else (local_basis * roll_90)
		_multimesh.set_instance_transform(i, Transform3D(b.scaled(scale_vec), lp))

	# Position sickle head at `to` pointing cleanly along the chain.
	_sickle_pivot.visible = alpha > 0.02
	var local_end := inv_xform * end_pos
	_sickle_pivot.transform = Transform3D(local_basis.scaled(Vector3.ONE * maxf(alpha, 0.01)), local_end)
	_tip_ring_mat.set_shader_parameter("alpha_mul", alpha * 0.90)
