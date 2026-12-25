extends AbilityEffect
## Morvi feather burst (transform / teleport): black and violet feathers burst out, tumble down inside a dark swirl.

const DEFAULT_RADIUS := 1.2
const SOLID_COUNT := 12

var _scale_factor := 1.0
var _flash: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _swirl: MeshInstance3D
var _swirl_mat: ShaderMaterial
var _spirals: Array[MeshInstance3D] = []
var _solids: Array[MeshInstance3D] = []
var _s_vel: Array[Vector3] = []
var _s_spin: Array[Vector3] = []
var _s_size: Array[float] = []
var _s_landed: Array[bool] = []
var _black: CPUParticles3D
var _violet: CPUParticles3D
var _wisps: CPUParticles3D


func _get_default_radius() -> float:
	return DEFAULT_RADIUS


func _get_natural_duration() -> float:
	return 0.9


func _get_fade_duration() -> float:
	return 0.25


func _build_effect(radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.5, 2.5)

	# Short magenta pop at the heart of the burst (small so it never blinds).
	var flash_mesh := EffectCache.mesh("morvi_flash_sphere", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.5
		m.height = 1.0
		m.radial_segments = 12
		m.rings = 6
		return m
	)
	_flash = MeshInstance3D.new()
	_flash.name = "Pop"
	_flash.mesh = flash_mesh
	_flash.material_override = EffectCache.get_morvi_glow_material()
	_flash.position.y = 0.95
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)

	# Dark violet shock ring on the ground.
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = EffectCache.SHOCKWAVE_RING_SHADER
	_ring_mat.set_shader_parameter("main_color", Color(0.46, 0.14, 0.86))
	_ring_mat.set_shader_parameter("core_color", Color(0.98, 0.58, 1.0))
	_ring_mat.set_shader_parameter("ring_thickness", 0.14)
	_ring_mat.set_shader_parameter("ring_radius", 0.82)
	_ring_mat.set_shader_parameter("streak_count", 9.0)
	_ring_mat.set_shader_parameter("streak_amp", 0.25)
	_ring_mat.set_shader_parameter("spin_speed", -6.0)
	_ring = MeshInstance3D.new()
	_ring.name = "GroundRing"
	_ring.mesh = EffectCache.get_unit_floor_quad()
	_ring.material_override = _ring_mat
	_ring.position.y = 0.04
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	# Dark swirl shell (thin, see-through near the camera).
	var shell_mesh := EffectCache.mesh("morvi_burst_shell", func() -> Mesh:
		return EffectCache.build_funnel_mesh(PackedVector2Array([
			Vector2(0.30, 0.02),
			Vector2(0.50, 0.45),
			Vector2(0.76, 0.95),
			Vector2(0.98, 1.45),
			Vector2(1.08, 1.85),
		]), 24)
	)
	_swirl_mat = ShaderMaterial.new()
	_swirl_mat.shader = EffectCache.WIND_SWIRL_SHADER
	_swirl_mat.set_shader_parameter("bottom_color", Color(0.20, 0.07, 0.36))
	_swirl_mat.set_shader_parameter("mid_color", Color(0.10, 0.03, 0.20))
	_swirl_mat.set_shader_parameter("top_color", Color(0.04, 0.01, 0.09))
	_swirl_mat.set_shader_parameter("highlight_color", Color(0.92, 0.42, 1.0))
	_swirl_mat.set_shader_parameter("scroll_speed", 5.0)
	_swirl_mat.set_shader_parameter("spin_speed", -3.2)
	_swirl_mat.set_shader_parameter("swirl_turns", 2.6)
	_swirl_mat.set_shader_parameter("band_count", 4.0)
	_swirl_mat.set_shader_parameter("band_fill", 0.4)
	_swirl_mat.set_shader_parameter("ink_edge", 0.06)
	_swirl_mat.set_shader_parameter("wobble_amp", 0.03)
	_swirl_mat.set_shader_parameter("opacity", 0.86)
	_swirl_mat.set_shader_parameter("cam_fade_near", 1.0)
	_swirl_mat.set_shader_parameter("cam_fade_far", 2.6)
	_swirl_mat.set_shader_parameter("cam_fade_min", 0.1)
	_swirl = MeshInstance3D.new()
	_swirl.name = "DarkSwirl"
	_swirl.mesh = shell_mesh
	_swirl.material_override = _swirl_mat
	_swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_swirl)

	# Two plum toon ribbons winding up inside the swirl.
	var rib_a := EffectCache.mesh("morvi_burst_ribbon_a", func() -> Mesh:
		return EffectCache.build_spiral_ribbon(0.55, 0.95, 0.05, 1.8, 1.7, 0.0, 0.05, 26, 0.9)
	)
	var rib_b := EffectCache.mesh("morvi_burst_ribbon_b", func() -> Mesh:
		return EffectCache.build_spiral_ribbon(0.45, 0.85, 0.15, 1.7, 1.5, PI, 0.04, 26, 0.9)
	)
	for rm in [rib_a, rib_b]:
		var mi := MeshInstance3D.new()
		mi.mesh = rm
		mi.material_override = EffectCache.get_morvi_plum_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_spirals.append(mi)

	# Solid toon feathers that fly out and tumble down.
	var feather_mesh := EffectCache.get_morvi_blade_feather_mesh()
	_solids.clear()
	_s_vel.clear()
	_s_spin.clear()
	_s_size.clear()
	_s_landed.clear()
	for i in SOLID_COUNT:
		var mi := MeshInstance3D.new()
		mi.name = "Feather%d" % i
		mi.mesh = feather_mesh
		mi.material_override = EffectCache.get_morvi_purple_material() if i % 3 == 0 else EffectCache.get_morvi_plum_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_solids.append(mi)
		_s_vel.append(Vector3.ZERO)
		_s_spin.append(Vector3.ZERO)
		_s_size.append(1.0)
		_s_landed.append(false)

	# Flat particle feathers: black-plum and violet (28 + 28), plus dark wisps (18): 74 total.
	_black = _make_feather_particles("BlackFeathers", 28, [
		[0.0, Color(0.42, 0.20, 0.60, 1.0)],
		[0.65, Color(0.30, 0.14, 0.44, 1.0)],
		[1.0, Color(0.16, 0.07, 0.26, 0.0)],
	])
	_violet = _make_feather_particles("VioletFeathers", 28, [
		[0.0, Color(1.0, 0.55, 1.0, 1.0)],
		[0.65, Color(0.78, 0.32, 1.0, 1.0)],
		[1.0, Color(0.46, 0.16, 0.86, 0.0)],
	])

	_wisps = CPUParticles3D.new()
	_wisps.name = "DarkWisps"
	_wisps.mesh = EffectCache.get_particle_puff_mesh()
	_wisps.one_shot = true
	_wisps.explosiveness = 0.8
	_wisps.amount = 18
	_wisps.lifetime = 0.6
	_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_wisps.emission_sphere_radius = 0.35
	_wisps.direction = Vector3.UP
	_wisps.spread = 70.0
	_wisps.gravity = Vector3(0.0, 0.6, 0.0)
	_wisps.initial_velocity_min = 1.0
	_wisps.initial_velocity_max = 2.4
	_wisps.damping_min = 2.0
	_wisps.damping_max = 3.0
	_wisps.scale_amount_min = 0.5
	_wisps.scale_amount_max = 0.95
	_wisps.scale_amount_curve = _make_curve([Vector2(0.0, 0.4), Vector2(0.3, 1.0), Vector2(1.0, 0.0)])
	_wisps.color_ramp = _make_gradient([
		[0.0, Color(0.34, 0.14, 0.52, 0.85)],
		[0.5, Color(0.16, 0.06, 0.28, 0.7)],
		[1.0, Color(0.06, 0.02, 0.12, 0.0)],
	])
	_wisps.position.y = 0.9
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wisps)


func _make_feather_particles(node_name: String, count: int, ramp: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = node_name
	p.mesh = EffectCache.get_morvi_feather_mesh()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.9
	p.lifetime_randomness = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP
	p.spread = 120.0
	p.gravity = Vector3(0.0, -3.4, 0.0)
	p.initial_velocity_min = 2.4
	p.initial_velocity_max = 5.2
	p.damping_min = 1.6
	p.damping_max = 2.8
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.particle_flag_align_y = true
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.scale_amount_curve = _make_curve([Vector2(0.0, 0.3), Vector2(0.1, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.2)])
	p.color_ramp = _make_gradient(ramp)
	p.position.y = 0.9
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _on_play(_duration_val: float, radius_val: float) -> void:
	_scale_factor = clampf(radius_val / DEFAULT_RADIUS, 0.5, 2.5)
	var s := _scale_factor
	for p in [_black, _violet]:
		(p as CPUParticles3D).initial_velocity_min = 2.4 * s
		(p as CPUParticles3D).initial_velocity_max = 5.2 * s
		(p as CPUParticles3D).scale_amount_min = 0.7 * s
		(p as CPUParticles3D).scale_amount_max = 1.25 * s
	_wisps.initial_velocity_min = 1.0 * s
	_wisps.initial_velocity_max = 2.4 * s
	_emit_burst(_black)
	_emit_burst(_violet)
	_emit_burst(_wisps)

	# Reset the solid feathers: golden-angle fan so every direction is covered.
	for i in SOLID_COUNT:
		var a := float(i) * 2.39996 + 0.4
		var lift := 0.35 + 0.55 * fposmod(float(i) * 0.618, 1.0)
		var speed := (3.0 + 2.4 * fposmod(float(i) * 0.381, 1.0)) * s
		_s_vel[i] = Vector3(cos(a) * speed, lift * speed * 0.9 + 1.2, sin(a) * speed)
		var spin_axis := Vector3(sin(float(i) * 1.7), cos(float(i) * 2.3), sin(float(i) * 3.1 + 1.0)).normalized()
		_s_spin[i] = spin_axis * (6.0 + 6.0 * fposmod(float(i) * 0.47, 1.0))
		_s_size[i] = (0.85 + 0.6 * fposmod(float(i) * 0.713, 1.0)) * s
		_s_landed[i] = false
		var mi := _solids[i]
		mi.position = Vector3(0.0, 0.9, 0.0)
		mi.basis = Basis(spin_axis, float(i)).scaled(Vector3.ONE * 0.01)
		mi.visible = true
	_update_visuals(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	_black.emitting = false
	_violet.emitting = false
	_wisps.emitting = false


func _update_effect(delta: float, time: float, alpha: float) -> void:
	_update_visuals(delta, time, alpha)


func _update_visuals(delta: float, time: float, alpha: float) -> void:
	var t := clampf(time / maxf(_duration, 0.01), 0.0, 1.0)
	var s := _scale_factor

	# Pop: grows and vanishes in ~0.16 s.
	var pop_t := clampf(time / 0.16, 0.0, 1.0)
	var pop_s := sin(pop_t * PI) * 0.62 * s
	_flash.scale = Vector3.ONE * maxf(pop_s, 0.001)
	_flash.visible = pop_t < 0.99 and time > 0.0

	# Ground ring races out to the full radius.
	var rt := clampf(time / 0.42, 0.0, 1.0)
	var r_ease := 1.0 - pow(1.0 - rt, 3.0)
	var rr := lerpf(0.25, 1.2, r_ease) * s
	_ring.scale = Vector3(rr, 1.0, rr)
	_ring_mat.set_shader_parameter("alpha_mul", clampf((1.0 - rt) * 1.2, 0.0, 1.0) * alpha)
	_ring.visible = rt < 0.99

	# Swirl: widens, rises and thins out.
	var sw_in := clampf(time / 0.1, 0.0, 1.0)
	var sw_env := sw_in * (1.0 - pow(t, 2.2)) * alpha
	var sw_r := lerpf(0.5, 1.12, 1.0 - pow(1.0 - t, 2.0)) * s
	_swirl.scale = Vector3(sw_r, lerpf(0.55, 1.0, 1.0 - pow(1.0 - t, 2.0)), sw_r)
	_swirl.rotation.y = -time * 6.0
	_swirl_mat.set_shader_parameter("alpha_mul", clampf(sw_env, 0.0, 1.0))
	_swirl.visible = sw_env > 0.02
	for i in _spirals.size():
		var sp := _spirals[i]
		var dir := -1.0 if i == 0 else 1.0
		sp.rotation.y = dir * time * 8.0
		var sp_s := maxf(sw_env, 0.001)
		sp.scale = Vector3(sw_r * 0.95, lerpf(0.6, 1.0, t) * sp_s, sw_r * 0.95)
		sp.visible = sw_env > 0.06

	# Solid feathers: toss, drag, fall, flutter on the ground, then shrink away.
	var fade_s := clampf(alpha, 0.0, 1.0)
	var grow := clampf(time / 0.07, 0.0, 1.0)
	for i in SOLID_COUNT:
		var mi := _solids[i]
		if delta > 0.0 and not _s_landed[i]:
			var v := _s_vel[i]
			v.y -= 10.0 * delta
			var drag := exp(-1.7 * delta)
			v.x *= drag
			v.z *= drag
			mi.position += v * delta
			_s_vel[i] = v
			var w := _s_spin[i]
			var ang := w.length() * delta
			if ang > 0.0001:
				mi.basis = (Basis(w.normalized(), ang) * mi.basis).orthonormalized()
			if mi.position.y <= 0.07 and v.y < 0.0:
				mi.position.y = 0.07
				_s_landed[i] = true
		var sz := _s_size[i] * grow * fade_s
		mi.basis = mi.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(sz, 0.001))
		mi.visible = sz > 0.02
