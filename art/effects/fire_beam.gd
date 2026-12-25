extends AbilityEffect
## Fismo fire beam: roaring anime hand blast from `from` to `to` (up to 60m, radius ~0.8).
## White-yellow core, spiralling orange flames, flared hand ball, and fiery splash at `to`.
## Near 2.5m is thinner and more transparent so the shooter looking from 0.4m above keeps clear aim.

const MAX_BEAM_LENGTH := 62.0
const NEAR_CLEAR_DIST := 2.5
const SPLASH_SPIKE_COUNT := 8

var _beam_root: Node3D
var _core_mesh: MeshInstance3D
var _core_mat: ShaderMaterial
var _spiral_a_mesh: MeshInstance3D
var _spiral_a_mat: ShaderMaterial
var _spiral_b_mesh: MeshInstance3D
var _spiral_b_mat: ShaderMaterial

var _origin_ball: MeshInstance3D
var _origin_flare: MeshInstance3D
var _origin_flare_mat: ShaderMaterial

var _impact_root: Node3D
var _impact_core: MeshInstance3D
var _impact_ring_a: MeshInstance3D
var _impact_ring_b: MeshInstance3D
var _impact_ring_mat: ShaderMaterial
var _impact_spikes: Array[MeshInstance3D] = []
var _impact_sparks: CPUParticles3D
var _impact_soot: CPUParticles3D

var _from := Vector3.ZERO
var _to := Vector3(0.0, 0.0, -14.0)
var _has_beam := false
var _own_view := false


func _get_default_radius() -> float:
	return 0.8


func _get_natural_duration() -> float:
	return 2.0


func _get_fade_duration() -> float:
	return 0.16


func _build_effect(_radius_val: float) -> void:
	_beam_root = Node3D.new()
	_beam_root.name = "BeamRoot"
	add_child(_beam_root)

	var cyl := EffectCache.get_beam_cylinder_mesh()

	# Inner roaring white-yellow anime core (thinner & transparent in near 2.5m).
	_core_mat = ShaderMaterial.new()
	_core_mat.shader = EffectCache.FIRE_BEAM_CORE_SHADER
	_core_mat.set_shader_parameter("is_outer_spiral", 0.0)
	_core_mat.set_shader_parameter("near_clear_dist", NEAR_CLEAR_DIST)
	_core_mat.set_shader_parameter("near_radius_min", 0.16)
	_core_mat.set_shader_parameter("near_alpha_min", 0.05)
	_core_mat.set_shader_parameter("pulse_amp", 0.06)
	_core_mat.set_shader_parameter("alpha_mul", 1.0)

	_core_mesh = MeshInstance3D.new()
	_core_mesh.name = "BeamCore"
	_core_mesh.mesh = cyl
	_core_mesh.material_override = _core_mat
	_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core_mesh.extra_cull_margin = 64.0
	_beam_root.add_child(_core_mesh)

	# Primary spiralling cel-shaded orange-red flame helix around the core.
	_spiral_a_mat = ShaderMaterial.new()
	_spiral_a_mat.shader = EffectCache.FIRE_BEAM_CORE_SHADER
	_spiral_a_mat.set_shader_parameter("is_outer_spiral", 1.0)
	_spiral_a_mat.set_shader_parameter("near_clear_dist", NEAR_CLEAR_DIST)
	_spiral_a_mat.set_shader_parameter("near_radius_min", 0.20)
	_spiral_a_mat.set_shader_parameter("near_alpha_min", 0.04)
	_spiral_a_mat.set_shader_parameter("band_count", 3.0)
	_spiral_a_mat.set_shader_parameter("spiral_density", 0.44)
	_spiral_a_mat.set_shader_parameter("scroll_speed", 9.5)
	_spiral_a_mat.set_shader_parameter("pulse_amp", 0.09)
	_spiral_a_mat.set_shader_parameter("alpha_mul", 1.0)

	_spiral_a_mesh = MeshInstance3D.new()
	_spiral_a_mesh.name = "BeamSpiralA"
	_spiral_a_mesh.mesh = cyl
	_spiral_a_mesh.material_override = _spiral_a_mat
	_spiral_a_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spiral_a_mesh.extra_cull_margin = 64.0
	_beam_root.add_child(_spiral_a_mesh)

	# Secondary counter-twisting outer orange-red flame ribbon for roaring anime depth.
	_spiral_b_mat = ShaderMaterial.new()
	_spiral_b_mat.shader = EffectCache.FIRE_BEAM_CORE_SHADER
	_spiral_b_mat.set_shader_parameter("is_outer_spiral", 1.0)
	_spiral_b_mat.set_shader_parameter("near_clear_dist", NEAR_CLEAR_DIST)
	_spiral_b_mat.set_shader_parameter("near_radius_min", 0.22)
	_spiral_b_mat.set_shader_parameter("near_alpha_min", 0.02)
	_spiral_b_mat.set_shader_parameter("band_count", 2.0)
	_spiral_b_mat.set_shader_parameter("spiral_density", -0.32)
	_spiral_b_mat.set_shader_parameter("scroll_speed", 8.0)
	_spiral_b_mat.set_shader_parameter("pulse_amp", 0.11)
	_spiral_b_mat.set_shader_parameter("alpha_mul", 0.85)

	_spiral_b_mesh = MeshInstance3D.new()
	_spiral_b_mesh.name = "BeamSpiralB"
	_spiral_b_mesh.mesh = cyl
	_spiral_b_mesh.material_override = _spiral_b_mat
	_spiral_b_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spiral_b_mesh.extra_cull_margin = 64.0
	_beam_root.add_child(_spiral_b_mesh)

	# Compact blazing energy ball right between the hands (kept compact so camera 0.4m above sees cleanly over it).
	var ball_mesh := EffectCache.mesh("fismo_beam_origin_sphere", func() -> Mesh:
		return ToonSculpt.sculpted_lathe([
			[0.02, 0.02, -1.0, 0.0, 0.96],
			[0.72, 0.72, -0.70, 0.0, 1.04],
			[1.0, 1.0, 0.0, 0.0, 1.12],
			[0.72, 0.72, 0.70, 0.0, 1.04],
			[0.02, 0.02, 1.0, 0.0, 0.96],
		], 12, true, true, 0.05, 4.0, 0.0, 0.85)
	)
	_origin_ball = MeshInstance3D.new()
	_origin_ball.name = "OriginHandBall"
	_origin_ball.mesh = ball_mesh
	_origin_ball.material_override = EffectCache.get_beam_ball_material()
	_origin_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_root.add_child(_origin_ball)

	# Translucent flared anime blast bell opening outward from the hands along -Z.
	_origin_flare_mat = ShaderMaterial.new()
	_origin_flare_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_origin_flare_mat.set_shader_parameter("bottom_color", Color(1.0, 0.98, 0.78))
	_origin_flare_mat.set_shader_parameter("mid_color", Color(1.0, 0.56, 0.10))
	_origin_flare_mat.set_shader_parameter("top_color", Color(0.90, 0.16, 0.05))
	_origin_flare_mat.set_shader_parameter("highlight_color", Color(1.0, 1.0, 0.88))
	_origin_flare_mat.set_shader_parameter("scroll_speed", 6.5)
	_origin_flare_mat.set_shader_parameter("spin_speed", 4.0)
	_origin_flare_mat.set_shader_parameter("swirl_turns", 1.2)
	_origin_flare_mat.set_shader_parameter("band_count", 6.0)
	_origin_flare_mat.set_shader_parameter("band_fill", 0.52)
	_origin_flare_mat.set_shader_parameter("ink_edge", 0.08)
	_origin_flare_mat.set_shader_parameter("wobble_amp", 0.02)
	_origin_flare_mat.set_shader_parameter("opacity", 0.88)
	# Fade flared bell smoothly out when shooter camera is 0.4m above the hands!
	_origin_flare_mat.set_shader_parameter("cam_fade_near", 0.85)
	_origin_flare_mat.set_shader_parameter("cam_fade_far", 2.8)
	_origin_flare_mat.set_shader_parameter("cam_fade_min", 0.02)

	_origin_flare = MeshInstance3D.new()
	_origin_flare.name = "OriginBlastFlare"
	_origin_flare.mesh = EffectCache.get_beam_flare_mesh()
	_origin_flare.material_override = _origin_flare_mat
	_origin_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_root.add_child(_origin_flare)

	# Impact splash assembly mounted at `to`!
	_impact_root = Node3D.new()
	_impact_root.name = "ImpactSplash"
	_beam_root.add_child(_impact_root)

	_impact_core = MeshInstance3D.new()
	_impact_core.name = "ImpactCore"
	_impact_core.mesh = ball_mesh
	_impact_core.material_override = EffectCache.get_beam_ball_material()
	_impact_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_root.add_child(_impact_core)

	_impact_ring_mat = ShaderMaterial.new()
	_impact_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_impact_ring_mat.set_shader_parameter("main_color", Color(1.0, 0.44, 0.06))
	_impact_ring_mat.set_shader_parameter("core_color", Color(1.0, 0.96, 0.42))
	_impact_ring_mat.set_shader_parameter("ring_thickness", 0.22)
	_impact_ring_mat.set_shader_parameter("ring_radius", 0.82)
	_impact_ring_mat.set_shader_parameter("streak_count", 12.0)
	_impact_ring_mat.set_shader_parameter("streak_amp", 0.28)
	_impact_ring_mat.set_shader_parameter("spin_speed", 12.0)

	_impact_ring_a = MeshInstance3D.new()
	_impact_ring_a.mesh = EffectCache.get_unit_xy_quad()
	_impact_ring_a.material_override = _impact_ring_mat
	_impact_ring_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_root.add_child(_impact_ring_a)

	_impact_ring_b = MeshInstance3D.new()
	_impact_ring_b.mesh = EffectCache.get_unit_xy_quad()
	_impact_ring_b.material_override = _impact_ring_mat
	_impact_ring_b.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_impact_ring_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_root.add_child(_impact_ring_b)

	# 8 roaring flame splash spikes flaring radially back from the impact point!
	var hot_mat := EffectCache.get_lava_hot_material()
	var org_mat := EffectCache.get_lava_orange_material()
	_impact_spikes.clear()
	for i in SPLASH_SPIKE_COUNT:
		var sp := MeshInstance3D.new()
		sp.mesh = EffectCache.get_flame_tongue_mesh(i % 2)
		sp.material_override = hot_mat if (i % 2 == 0) else org_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_impact_root.add_child(sp)
		_impact_spikes.append(sp)

	# Violent fiery splash sparks spraying back from `to` (62 particles).
	_impact_sparks = CPUParticles3D.new()
	_impact_sparks.name = "ImpactSparks"
	_impact_sparks.mesh = EffectCache.get_particle_ember_mesh()
	_impact_sparks.amount = 62
	_impact_sparks.lifetime = 0.42
	_impact_sparks.preprocess = 0.15
	_impact_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_impact_sparks.emission_sphere_radius = 0.45
	_impact_sparks.direction = Vector3.BACK
	_impact_sparks.spread = 82.0
	_impact_sparks.gravity = Vector3(0.0, -5.0, 0.0)
	_impact_sparks.initial_velocity_min = 4.5
	_impact_sparks.initial_velocity_max = 11.0
	_impact_sparks.particle_flag_align_y = true
	_impact_sparks.scale_amount_min = 0.85
	_impact_sparks.scale_amount_max = 1.95
	_impact_sparks.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.7), Vector2(0.22, 1.0), Vector2(1.0, 0.0)
	])
	_impact_sparks.color_ramp = _make_gradient([
		[0.0, Color(1.0, 0.98, 0.65, 1.0)],
		[0.38, Color(1.0, 0.50, 0.06, 0.96)],
		[0.80, Color(0.86, 0.14, 0.04, 0.82)],
		[1.0, Color(0.16, 0.10, 0.12, 0.0)],
	])
	_impact_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_root.add_child(_impact_sparks)

	# Dark black soot puffs billowing from impact point (30 particles; total = 92 <= 120).
	_impact_soot = CPUParticles3D.new()
	_impact_soot.name = "ImpactSoot"
	_impact_soot.mesh = EffectCache.get_particle_puff_mesh()
	_impact_soot.amount = 30
	_impact_soot.lifetime = 0.58
	_impact_soot.preprocess = 0.15
	_impact_soot.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_impact_soot.emission_sphere_radius = 0.55
	_impact_soot.direction = Vector3.UP
	_impact_soot.spread = 110.0
	_impact_soot.gravity = Vector3(0.0, 2.4, 0.0)
	_impact_soot.initial_velocity_min = 1.8
	_impact_soot.initial_velocity_max = 4.8
	_impact_soot.damping_min = 3.5
	_impact_soot.damping_max = 6.0
	_impact_soot.scale_amount_min = 0.9
	_impact_soot.scale_amount_max = 2.0
	_impact_soot.scale_amount_curve = _make_curve([
		Vector2(0.0, 0.3), Vector2(0.30, 1.0), Vector2(1.0, 0.0)
	])
	_impact_soot.color_ramp = _make_gradient([
		[0.0, Color(0.28, 0.12, 0.08, 0.72)],
		[0.38, Color(0.10, 0.08, 0.11, 0.68)],
		[1.0, Color(0.06, 0.05, 0.08, 0.0)],
	])
	_impact_soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_impact_root.add_child(_impact_soot)


## For the shooter: a slimmer beam that is solid right from the hands, so that it
## reads as a blast towards the crosshair instead of a ring around it.
func set_own_view() -> void:
	_own_view = true
	for material: ShaderMaterial in [_core_mat, _spiral_a_mat, _spiral_b_mat]:
		material.set_shader_parameter("near_clear_dist", 1.6)
		material.set_shader_parameter("near_radius_min", 0.45)
		material.set_shader_parameter("near_alpha_min", 0.75)
		material.set_shader_parameter("cam_fade_min", 0.8)
	_origin_ball.hide()
	_origin_flare.hide()


func set_beam(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	_has_beam = true
	if not _built:
		_built = true
		_build_effect(_radius)
	_apply_beam(_elapsed, _fade_alpha)


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_impact_sparks.emitting = true
	_impact_soot.emitting = true
	if _has_beam:
		_apply_beam(0.0, 1.0)
	else:
		var origin := global_position if is_inside_tree() else Vector3.ZERO
		var fwd := -global_transform.basis.z if is_inside_tree() else Vector3.FORWARD
		_from = origin + Vector3(0.0, 1.2, 0.0)
		_to = _from + fwd * 14.0
		_apply_beam(0.0, 1.0)


func _on_fade_begin() -> void:
	_impact_sparks.emitting = false
	_impact_soot.emitting = false


func _update_effect(_delta: float, time: float, alpha: float) -> void:
	_apply_beam(time, alpha)


func _apply_beam(time: float, alpha: float) -> void:
	if _beam_root == null:
		return

	var delta_vec := _to - _from
	var raw_len := delta_vec.length()
	if raw_len < 0.05:
		_beam_root.visible = false
		return

	_beam_root.visible = alpha > 0.02
	var dist := minf(raw_len, MAX_BEAM_LENGTH)
	var dir := delta_vec / raw_len

	# Orient BeamRoot at `from` with local -Z pointing toward `to`.
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	var basis_world := Basis.looking_at(dir, up_ref)
	var inv_xform := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var local_basis := (inv_xform.basis * basis_world).orthonormalized()
	var local_from := inv_xform * _from
	_beam_root.transform = Transform3D(local_basis, local_from)

	# Subtle energetic anime roar pulse + crisp startup snap.
	var intro := 1.0 - pow(1.0 - clampf(time / 0.09, 0.0, 1.0), 2.5)
	var roar := 1.0 + sin(time * 34.0) * 0.07
	var r := _radius * intro * roar * lerpf(0.25, 1.0, alpha)

	var tube := r * (0.85 if _own_view else 1.0)
	# The target must stay visible through it.
	var own_alpha := 0.6 if _own_view else 1.0

	# Beam core and dual counter-spiralling orange flame sheaths along -Z to `dist`.
	_core_mesh.scale = Vector3(tube * 0.62, tube * 0.62, dist)
	_core_mat.set_shader_parameter("beam_length", dist)
	_core_mat.set_shader_parameter("alpha_mul", alpha * own_alpha)

	_spiral_a_mesh.scale = Vector3(tube * 1.12, tube * 1.12, dist)
	_spiral_a_mat.set_shader_parameter("beam_length", dist)
	_spiral_a_mat.set_shader_parameter("alpha_mul", alpha * lerpf(own_alpha, 1.0, 0.4))

	_spiral_b_mesh.scale = Vector3(tube * 1.32, tube * 1.32, dist)
	_spiral_b_mat.set_shader_parameter("beam_length", dist)
	_spiral_b_mat.set_shader_parameter("alpha_mul", alpha * 0.82)

	# Compact flared hand ball at `from` (radius <= 0.22m so camera 0.4m above sees cleanly past it).
	var hand_r := minf(r * 0.28, 0.22) * (1.0 + sin(time * 28.0) * 0.08)
	_origin_ball.scale = Vector3.ONE * maxf(hand_r, 0.005)
	_origin_ball.rotation = Vector3(time * 6.0, time * 8.0, time * 4.5)

	var flare_r := r * 0.88
	_origin_flare.scale = Vector3(flare_r, flare_r, minf(dist * 0.45, 2.05))
	_origin_flare.rotation.z = time * 5.2
	_origin_flare_mat.set_shader_parameter("alpha_mul", alpha * 0.90)

	# Fiery splash explosion right at `to` (local z = -dist).
	_impact_root.position = Vector3(0.0, 0.0, -dist)
	var imp_s := r * 1.18 * (1.0 + sin(time * 30.0) * 0.10)
	_impact_core.scale = Vector3.ONE * maxf(imp_s, 0.01)
	_impact_core.rotation = Vector3(-time * 7.0, time * 9.0, time * 5.0)

	var imp_ring_s := r * 2.45 * (0.90 + 0.18 * sin(time * 24.0))
	_impact_ring_a.scale = Vector3(imp_ring_s, imp_ring_s, 1.0)
	_impact_ring_b.scale = Vector3(imp_ring_s * 0.92, imp_ring_s * 0.92, 1.0)
	_impact_ring_mat.set_shader_parameter("alpha_mul", alpha * 0.92)

	for i in SPLASH_SPIKE_COUNT:
		var a := TAU * float(i) / float(SPLASH_SPIKE_COUNT) + time * 4.5
		var sp := _impact_spikes[i]
		var flick := 0.85 + 0.25 * sin(time * 26.0 + float(i) * 1.3)
		var sp_len := r * 2.25 * flick * alpha
		var sp_w := r * 1.15 * alpha
		# Fan flames radially outward and back (+Z) from the impact surface!
		var b := Basis(Vector3.FORWARD, a) * Basis(Vector3.RIGHT, 0.58)
		sp.basis = b.scaled(Vector3(maxf(sp_w, 0.01), maxf(sp_len, 0.01), maxf(sp_w, 0.01)))
		sp.position = Vector3(cos(a) * r * 0.25, sin(a) * r * 0.25, 0.08)
