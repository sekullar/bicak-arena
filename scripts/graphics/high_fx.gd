class_name HighFx
extends Node3D
## Additions of the high graphics quality to abilities and blows: light, sparks, smoke, debris,
## pressure waves, scorch marks and shaking. Purely visual; nothing here exists in low quality.

const SMOKE: Shader = preload("res://art/high/smoke.gdshader")
const SPARK: Shader = preload("res://art/high/spark.gdshader")
const FLARE: Shader = preload("res://art/high/flare.gdshader")
const WAVE: Shader = preload("res://art/high/wave.gdshader")

const WIND := Color(0.45, 0.95, 1.0)
const FIRE := Color(1.0, 0.42, 0.08)
const DUST := Color(0.27, 0.22, 0.18)
const SOOT := Color(0.10, 0.085, 0.08)
const VIOLET := Color(0.66, 0.25, 1.0)
const BLOOD := Color(1.0, 0.07, 0.08)
const VOLT := Color(1.0, 0.80, 0.22)
const RAGE := Color(1.0, 0.20, 0.08)
const AZURE := Color(0.18, 0.52, 1.0)
const SHADE := Color(0.14, 0.95, 0.45)
const GLOOM := Color(0.03, 0.07, 0.06)

## What each effect gets. `hold` stays as long as the effect; the others burst once.
## light: energy, sparks/smoke/debris: number, wave/scorch: size in radii, shake: strength next to it,
## flare: factor of the flash, for effects right in front of the eyes.
const LOOKS := {
	"small_tornado": {"color": WIND, "hold": true, "light": 1.6, "smoke": 14, "tint": Color(0.70, 0.86, 0.90), "debris": 10, "shake": 0.25},
	"big_tornado": {"color": WIND, "hold": true, "light": 5.0, "smoke": 40, "tint": Color(0.62, 0.76, 0.82), "debris": 40, "sparks": 30, "shake": 0.75, "wave": 1.6},
	"dash_burst": {"color": WIND, "light": 2.5, "smoke": 8, "tint": Color(0.80, 0.92, 0.95), "wave": 1.8, "shake": 0.25},
	"wall_burst": {"color": WIND, "light": 3.0, "smoke": 10, "tint": Color(0.80, 0.92, 0.95), "wave": 2.0, "debris": 8, "shake": 0.3},
	"rock_shatter": {"color": Color(1.0, 0.75, 0.45), "light": 3.0, "smoke": 18, "tint": DUST, "debris": 34, "sparks": 16, "wave": 2.2, "shake": 0.8, "scorch": 1.4},
	"charge_trail": {"color": RAGE, "hold": true, "light": 2.5, "smoke": 16, "tint": DUST, "debris": 10, "shake": 0.4},
	"rage_aura": {"color": RAGE, "hold": true, "light": 3.0, "sparks": 26, "shake": 0.3},
	"ground_slam": {"color": FIRE, "light": 9.0, "smoke": 34, "tint": DUST, "debris": 70, "sparks": 60, "wave": 1.5, "shake": 1.3, "scorch": 1.1},
	"decoy_burst": {"color": VIOLET, "light": 4.0, "smoke": 22, "tint": Color(0.24, 0.16, 0.34), "sparks": 26, "wave": 1.6, "shake": 0.4},
	"vanish_puff": {"color": VIOLET, "light": 2.5, "smoke": 18, "tint": Color(0.24, 0.16, 0.34), "sparks": 12},
	"shadow_slash": {"color": VIOLET, "light": 7.0, "sparks": 44, "smoke": 8, "tint": Color(0.16, 0.08, 0.26), "wave": 1.8, "shake": 0.7},
	"lava_burst": {"color": FIRE, "light": 12.0, "smoke": 30, "tint": SOOT, "debris": 44, "sparks": 80, "wave": 1.6, "shake": 1.0, "scorch": 1.2, "heat": true},
	"lava_pool": {"color": FIRE, "hold": true, "light": 3.2, "sparks": 22, "smoke": 7, "tint": SOOT, "heat": true},
	"burning": {"color": FIRE, "hold": true, "light": 2.2, "sparks": 14, "smoke": 6, "tint": SOOT, "heat": true},
	"fire_shield": {"color": FIRE, "hold": true, "light": 2.6, "sparks": 16},
	"scythe_quake": {"color": FIRE, "light": 11.0, "smoke": 26, "tint": SOOT, "debris": 50, "sparks": 70, "wave": 1.5, "shake": 1.1, "scorch": 1.0, "heat": true},
	"beam_charge": {"color": FIRE, "hold": true, "light": 6.0, "sparks": 40, "shake": 0.5},
	"fire_beam": {"color": FIRE, "hold": true, "light": 7.0, "shake": 0.7},
	"feather_burst": {"color": VIOLET, "light": 4.0, "smoke": 16, "tint": Color(0.11, 0.06, 0.17), "sparks": 26, "wave": 1.8, "shake": 0.35},
	"flurry_tunnel": {"color": VIOLET, "hold": true, "light": 5.0, "sparks": 40, "shake": 0.5},
	"crow_cross": {"color": VIOLET, "light": 8.0, "sparks": 50, "wave": 2.0, "shake": 0.7},
	"giant_crow": {"color": VIOLET, "hold": true, "light": 9.0, "sparks": 60, "smoke": 30, "tint": Color(0.11, 0.06, 0.17), "shake": 1.0},
	"soul_mark": {"color": VIOLET, "hold": true, "light": 2.5, "sparks": 16},
	"claw_circle": {"color": BLOOD, "light": 5.0, "sparks": 50, "smoke": 10, "tint": Color(0.28, 0.02, 0.04), "wave": 1.4, "shake": 0.5},
	"blood_cloud": {"color": BLOOD, "hold": true, "light": 1.6, "smoke": 18, "tint": Color(0.30, 0.02, 0.04)},
	"blood_mark": {"color": BLOOD, "hold": true, "light": 3.0, "sparks": 16},
	"blood_drain": {"color": BLOOD, "hold": true, "light": 4.0, "sparks": 24, "shake": 0.35},
	"electric_orb": {"color": VOLT, "hold": true, "light": 4.5, "sparks": 22},
	"orb_burst": {"color": VOLT, "light": 11.0, "sparks": 70, "smoke": 10, "tint": Color(0.30, 0.30, 0.36), "wave": 1.7, "shake": 0.7, "scorch": 0.8},
	"spark_trail": {"color": VOLT, "light": 5.0, "sparks": 30, "shake": 0.3},
	"charged": {"color": VOLT, "hold": true, "light": 2.0, "sparks": 12},
	"thunder_mark": {"color": VOLT, "hold": true, "light": 2.0, "sparks": 14},
	"thunder_strike": {"color": Color(0.80, 0.88, 1.0), "light": 26.0, "sparks": 90, "smoke": 22, "tint": Color(0.26, 0.26, 0.30), "debris": 34, "wave": 2.0, "shake": 1.25, "scorch": 1.0},
	"bounce_bolt": {"color": VOLT, "hold": true, "light": 10.0, "sparks": 60, "shake": 0.9},
	"iai_trail": {"color": AZURE, "light": 6.0, "sparks": 40, "smoke": 3, "tint": Color(0.62, 0.74, 0.90), "wave": 1.8, "shake": 0.4},
	"azure_cut": {"color": AZURE, "light": 5.5, "flare": 0.4, "sparks": 56, "wave": 1.5, "shake": 0.6},
	"parry_flash": {"color": Color(0.40, 0.70, 1.0), "light": 2.5, "flare": 0.3, "sparks": 40, "wave": 0.8, "shake": 0.4},
	"blade_wave": {"color": AZURE, "hold": true, "light": 5.0, "sparks": 60, "shake": 0.5},
	"dragon_charge": {"color": AZURE, "hold": true, "light": 7.0, "sparks": 44, "shake": 0.5},
	"dragon_gate": {"color": AZURE, "light": 9.0, "flare": 0.5, "sparks": 90, "smoke": 30, "tint": DUST, "debris": 60, "wave": 2.4, "shake": 1.2, "scorch": 1.3},
	"guard_shield": {"color": AZURE, "hold": true, "light": 0.9},
	"dragon": {"color": AZURE, "hold": true, "light": 6.5, "sparks": 70, "shake": 0.6},
	"shade_whirl": {"color": SHADE, "light": 5.0, "sparks": 50, "smoke": 14, "tint": GLOOM, "wave": 1.4, "shake": 0.5},
	"shade_burst": {"color": SHADE, "light": 3.5, "sparks": 24, "smoke": 22, "tint": GLOOM, "wave": 1.5, "shake": 0.25},
	"shade_cut": {"color": SHADE, "light": 4.5, "flare": 0.35, "sparks": 44, "smoke": 10, "tint": GLOOM, "wave": 1.6, "shake": 0.7},
	"sharp_aura": {"color": SHADE, "hold": true, "light": 1.6, "sparks": 16},
}
const SHAKE_REACH := 26.0
const MOST_LIGHTS := 24

## The LocalPlayer, set by CombatEffects; receives the shaking. Without its type, because the
## effects are loaded by the abilities, which the player needs as well.
static var local: Node
static var _lights := 0
static var _warm := false
static var _scorch: Texture2D

var _source: AbilityEffect
var _light: OmniLight3D
var _energy := 0.0
var _streams: Array[GPUParticles3D] = []
var _tremor := 0.0
var _age := 0.0


## Called for every ability effect that starts.
static func enhance(effect: AbilityEffect) -> void:
	if not Graphics.high or not is_instance_valid(effect) or not effect.is_inside_tree() or effect.has_meta("high_fx"):
		return
	var key := effect.scene_file_path.get_file().get_basename()
	if not LOOKS.has(key):
		return
	effect.set_meta("high_fx", true)
	var look: Dictionary = LOOKS[key]
	var size := clampf(effect._radius, 0.8, 9.0)
	# Particles around the own eyes would only cover the view.
	var covered := effect.has_meta("spare")
	if look.has("hold"):
		var fx := HighFx.new()
		fx._source = effect
		effect.add_child(fx)
		fx._hold(look, size, covered)
		if look.has("wave") and not covered:
			wave(effect.get_parent(), effect.global_position + Vector3.UP, size * look.wave, look.color)
		return
	var place := effect.global_position
	var stage: Node = effect.get_tree().current_scene if effect.get_tree().current_scene != null else effect.get_parent()
	burst(stage, place, look, size, covered)


## Shows one of everything below the floor, so that the graphics card prepares it before the first fight.
static func warm_up(stage: Node, at: Vector3) -> void:
	if _warm or not Graphics.high or DisplayServer.get_name() == "headless":
		return
	_warm = true
	for key: String in ["lava_burst", "thunder_strike"]:
		var look: Dictionary = LOOKS[key].duplicate()
		look.shake = 0.0
		burst(stage, at, look, 0.8)
	Petals.burst(stage, at, Vector3.UP, BlowTheme.of("windy"), 4, 1.0)
	var ground := GroundBlow.new()
	stage.add_child(ground)
	ground.global_position = at
	ground._start(BlowTheme.of("windy"), 0.8, false)
	var fx := HighFx.new()
	stage.add_child(fx)
	fx.global_position = at
	fx._hold({"color": WIND, "light": 0.1, "sparks": 4, "smoke": 4, "debris": 4}, 0.8, false)
	fx._end_after(1.0)


static func burst(stage: Node, at: Vector3, look: Dictionary, size: float, covered := false) -> void:
	var fx := HighFx.new()
	stage.add_child(fx)
	fx.global_position = at
	fx._burst(look, size, covered)


## Sparks, light and dust where a blade meets a body.
static func strike(stage: Node, at: Vector3, away: Vector3, strong: bool, color: Color) -> void:
	var fx := HighFx.new()
	stage.add_child(fx)
	fx.global_position = at
	fx._add_light(color, 5.0 if strong else 2.2, 6.0 if strong else 3.5)
	fx._flare(color, 1.05 if strong else 0.65)
	# The hit itself is white, whatever struck.
	fx._flare(Color.WHITE, 0.65 if strong else 0.42, 0.07)
	var hot := fx._sparks(color, 46 if strong else 18, 0.12, 13.0 if strong else 8.0, 0.5)
	(hot.process_material as ParticleProcessMaterial).direction = (away + Vector3.UP * 0.4).normalized()
	(hot.process_material as ParticleProcessMaterial).spread = 65.0
	if strong:
		wave(stage, at, 1.7, color)
	fx._end_after(1.2)


static func death(stage: Node, at: Vector3, color: Color) -> void:
	burst(stage, at, {"color": color.lightened(0.2), "light": 9.0, "sparks": 70, "smoke": 16, "tint": color.darkened(0.72),
			"debris": 18, "wave": 1.6, "shake": 0.8}, 1.8)


static func rumble(at: Vector3, strength: float) -> void:
	if local == null or not is_instance_valid(local) or local.camera == null or not local.camera.is_inside_tree():
		return
	var near: float = 1.0 - local.camera.global_position.distance_to(at) / SHAKE_REACH
	if near > 0.0:
		local.add_shake(strength * near * near)


static func wave(stage: Node, at: Vector3, size: float, color: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = WAVE
	material.set_shader_parameter("tint", color)
	var ring := _quad(stage, at, material, size * 2.0)
	ring.sorting_offset = -4.0
	var tween := ring.create_tween()
	tween.tween_method(func(age: float) -> void: material.set_shader_parameter("age", age), 0.0, 1.0, 0.42)
	tween.tween_callback(ring.queue_free)


static func _quad(stage: Node, at: Vector3, material: Material, size: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)
	node.global_position = at
	node.global_basis = Basis.from_scale(Vector3.ONE * size)
	return node


func _burst(look: Dictionary, size: float, covered: bool) -> void:
	var color: Color = look.color
	if look.has("light"):
		_add_light(color, look.light, size * 3.0 + 3.0)
	rumble(global_position, look.get("shake", 0.0))
	if look.has("scorch"):
		_mark_ground(size * look.scorch, look.has("heat"))
	if not covered:
		if look.has("light"):
			_flare(color, (size * 1.5 if look.light > 5.0 else size * 0.9) * look.get("flare", 1.0))
		if look.has("sparks"):
			_sparks(color, look.sparks, size * 0.35, 5.0 + size * 2.4, 0.95)
		if look.has("smoke"):
			_smoke(look, size, true)
		if look.has("debris"):
			_debris(look.debris, size, true)
		if look.has("wave"):
			wave(get_parent(), global_position + Vector3.UP * 0.6, size * look.wave, color)
	_end_after(3.2)


func _hold(look: Dictionary, size: float, covered: bool) -> void:
	_energy = look.get("light", 0.0)
	if _energy > 0.0:
		_add_light(look.color, _energy, size * 2.4 + 3.5, false)
	_tremor = look.get("shake", 0.0)
	if covered:
		return
	if look.has("sparks"):
		var bits := _sparks(look.color, look.sparks, size * 0.6, 1.6 + size * 0.5, 1.0, false)
		(bits.process_material as ParticleProcessMaterial).gravity = Vector3.UP * 1.6
		_streams.append(bits)
	if look.has("smoke"):
		_streams.append(_smoke(look, size, false))
	if look.has("debris"):
		_streams.append(_debris(look.debris, size, false))


func _process(delta: float) -> void:
	_age += delta
	if _source == null:
		return
	var strength := 0.0 if _source._stopping else _source._fade_alpha
	if _light != null:
		_light.light_energy = _energy * strength * (0.82 + 0.18 * sin(_age * 31.0) * sin(_age * 17.3)) * minf(_age * 6.0, 1.0)
	if strength < 0.99:
		for stream in _streams:
			stream.emitting = false
	elif _tremor > 0.0:
		rumble(global_position, _tremor * 0.7)


func _exit_tree() -> void:
	if _light != null:
		_light = null
		_lights -= 1


func _add_light(color: Color, energy: float, reach: float, fading := true) -> void:
	if _lights >= MOST_LIGHTS:
		return
	_lights += 1
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = reach
	_light.omni_attenuation = 1.3
	_light.light_volumetric_fog_energy = 2.5
	_light.position = Vector3.UP * 0.9
	add_child(_light)
	if fading:
		var tween := create_tween()
		tween.tween_property(_light, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _flare(color: Color, size: float, seconds := 0.2) -> void:
	var material := ShaderMaterial.new()
	material.shader = FLARE
	material.set_shader_parameter("color", color)
	var node := _quad(self, global_position + Vector3.UP * 0.2, material, size * 2.0)
	var tween := node.create_tween()
	tween.tween_method(func(left: float) -> void: material.set_shader_parameter("power", left), 1.0, 0.0, seconds)
	tween.tween_callback(node.queue_free)


func _stream(amount: int, seconds: float, once: bool, material: ParticleProcessMaterial, mesh: Mesh) -> GPUParticles3D:
	var node := GPUParticles3D.new()
	node.amount = amount
	node.lifetime = seconds
	node.one_shot = once
	node.explosiveness = 0.92 if once else 0.0
	node.process_material = material
	node.draw_pass_1 = mesh
	node.local_coords = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
	add_child(node)
	node.emitting = true
	return node


static func _ramp(stops: Array) -> GradientTexture1D:
	var texture := GradientTexture1D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops.map(func(stop: Array) -> float: return stop[0]))
	gradient.colors = PackedColorArray(stops.map(func(stop: Array) -> Color: return stop[1]))
	texture.gradient = gradient
	return texture


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var texture := CurveTexture.new()
	texture.curve = AbilityEffect._make_curve(points)
	return texture


func _sparks(color: Color, amount: int, radius: float, speed: float, seconds: float, once := true) -> GPUParticles3D:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = radius
	move.direction = Vector3.UP
	move.spread = 100.0
	move.initial_velocity_min = speed * 0.25
	move.initial_velocity_max = speed
	move.gravity = Vector3.DOWN * 11.0
	move.damping_min = 0.5
	move.damping_max = 3.0
	move.particle_flag_align_y = true
	move.scale_min = 0.5
	move.scale_max = 1.5
	move.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(0.5, 0.75), Vector2(1.0, 0.0)])
	move.color_ramp = _ramp([[0.0, color.lightened(0.5)], [0.35, color], [1.0, Color(color.darkened(0.4), 0.0)]])
	var streak := QuadMesh.new()
	streak.size = Vector2(0.05, 0.42)
	streak.material = _shared(SPARK)
	return _stream(amount, seconds, once, move, streak)


func _smoke(look: Dictionary, size: float, once: bool) -> GPUParticles3D:
	var tint: Color = look.get("tint", DUST)
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	move.emission_ring_axis = Vector3.UP
	move.emission_ring_radius = size * (0.55 if once else 0.8)
	move.emission_ring_inner_radius = 0.0
	move.emission_ring_height = 0.4
	move.direction = Vector3.UP
	move.spread = 70.0
	move.initial_velocity_min = 0.8
	move.initial_velocity_max = 2.2 + size * 0.6
	move.radial_velocity_min = 0.3 if once else 0.0
	move.radial_velocity_max = size * 0.7 if once else 0.2
	move.gravity = Vector3.UP * 1.5
	move.damping_min = 1.0
	move.damping_max = 2.4
	move.scale_min = 1.2 + size * 0.3
	move.scale_max = 2.2 + size * 0.55
	move.scale_curve = _curve([Vector2(0.0, 0.3), Vector2(0.3, 0.8), Vector2(1.0, 1.25)])
	move.color_ramp = _ramp([[0.0, Color(tint, 0.0)], [0.07, Color(tint, 0.85 if once else 0.5)], [0.45, Color(tint, 0.5 if once else 0.3)], [1.0, Color(tint, 0.0)]])
	var plate := QuadMesh.new()
	plate.size = Vector2.ONE
	plate.material = _shared(SMOKE, look.color if look.has("heat") else Color.BLACK)
	return _stream(look.smoke, 2.4 if once else 1.3, once, move, plate)


func _debris(amount: int, size: float, once: bool) -> GPUParticles3D:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = size * 0.5
	move.direction = Vector3.UP
	move.spread = 58.0
	move.initial_velocity_min = 3.0
	move.initial_velocity_max = 5.5 + size * 1.5
	move.gravity = Vector3.DOWN * 17.0
	move.angular_velocity_min = -500.0
	move.angular_velocity_max = 500.0
	move.angle_max = 360.0
	move.particle_flag_rotate_y = true
	move.scale_min = 0.3
	move.scale_max = 1.5
	move.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
	if not once:
		move.orbit_velocity_min = 0.4
		move.orbit_velocity_max = 0.9
		move.gravity = Vector3.DOWN * 5.0
	return _stream(amount, 1.25, once, move, _chunk())


## Broken piece of stone.
static func _chunk() -> Mesh:
	return EffectCache.mesh("high_chunk", func() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 6
		ball.rings = 3
		var arrays := ball.get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner in corners:
			var p := points[corner]
			var rough := 0.72 + 0.28 * sin(p.x * 17.0 + p.y * 9.0) * cos(p.z * 13.0)
			st.add_vertex(p * Vector3(0.17, 0.11, 0.14) * rough)
		st.generate_normals()
		var made := st.commit()
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.30, 0.27, 0.25)
		stone.roughness = 0.95
		made.surface_set_material(0, stone)
		return made)


static func _shared(shader: Shader, heat := Color.BLACK) -> ShaderMaterial:
	return EffectCache.material("high_%s_%s" % [shader.resource_path.get_file(), heat.to_html()], func() -> Material:
		var material := ShaderMaterial.new()
		material.shader = shader
		if shader == SMOKE:
			material.set_shader_parameter("heat", heat)
		return material) as ShaderMaterial


## Burnt spot that fades after a few seconds.
func _mark_ground(size: float, hot: bool) -> void:
	if _scorch == null:
		_scorch = _scorch_texture()
	var mark := Decal.new()
	mark.size = Vector3(size * 2.0, 1.6, size * 2.0)
	mark.texture_albedo = _scorch
	mark.modulate = Color(0.05, 0.04, 0.04)
	mark.albedo_mix = 0.85
	if hot:
		mark.texture_emission = _scorch
		mark.emission_energy = 0.0
	mark.cull_mask = 1
	mark.upper_fade = 0.6
	mark.lower_fade = 0.6
	get_parent().add_child(mark)
	mark.global_position = global_position
	mark.rotation.y = randf() * TAU
	var tween := mark.create_tween()
	tween.tween_interval(3.5)
	tween.tween_property(mark, "albedo_mix", 0.0, 2.5)
	tween.tween_callback(mark.queue_free)


static func _scorch_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var image := Image.create(192, 192, false, Image.FORMAT_RGBA8)
	for y in 192:
		for x in 192:
			var p := Vector2(x - 95.5, y - 95.5) / 95.5
			var spike := noise.get_noise_2d(p.angle() * 40.0, 7.0) * 0.45
			var alpha := smoothstep(1.0, 0.25, p.length() + spike + noise.get_noise_2d(x, y) * 0.35)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * smoothstep(1.0, 0.85, p.length())))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _end_after(seconds: float) -> void:
	create_tween().tween_callback(queue_free).set_delay(seconds)
