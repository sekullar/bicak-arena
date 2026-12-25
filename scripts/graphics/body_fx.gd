class_name BodyFx
extends Node3D
## What the high quality adds to the movement of a character seen from outside: weight, the light of the
## blades, dust under the feet, images left behind by a dash, and a body that burns away. Purely visual.

const SURFACE: Shader = preload("res://art/high/surface.gdshader")
const GHOST: Shader = preload("res://art/high/ghost.gdshader")
const DUST_COLOR := Color(0.42, 0.38, 0.33)
## Faster than any sprint, in metres per second. Beyond the second value it was a jump to another place.
const RUSH := Vector2(19.0, 75.0)
const GHOST_GAP := 0.045
const GHOST_SECONDS := 0.30
const TRAIL_SECONDS := 0.15
const TRAIL_ROWS := 28
const BURN_SECONDS := 1.5
## Farther away nobody sees dust or images.
const SIGHT := 45.0

static var _burn_shader: Shader
## Point and base of the weapon below its node, by model script and node name.
static var _blades: Dictionary[String, PackedVector3Array] = {}

var model: CharacterModel
## Place of the model below its parent.
var home := Transform3D.IDENTITY
var _lean := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _squash := 0.0
var _squash_speed := 0.0
var _last_at := Vector3.INF
var _velocity := Vector3.ZERO
var _was_on_floor := true
var _fall := 0.0
var _last_yaw := 0.0
var _ghost_wait := 0.0
var _burnt := -1.0
var _burning: Array[ShaderMaterial] = []
## Flames and glass cannot burn; they vanish one after another.
var _others: Array[MeshInstance3D] = []
var _dust: GPUParticles3D
var _trail := ImmediateMesh.new()
var _trail_node: MeshInstance3D
var _trail_material := ShaderMaterial.new()
## Per blade the latest [age, point, base] in the world.
var _paths: Array[Array] = []
var _swinging := false


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	_trail_material.shader = preload("res://art/toon/slash.gdshader")
	_trail_node = MeshInstance3D.new()
	_trail_node.mesh = _trail
	_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail_node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(_trail_node)
	_build_dust()


func _build_dust() -> void:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.22
	move.direction = Vector3.UP
	move.spread = 75.0
	move.initial_velocity_min = 0.3
	move.initial_velocity_max = 1.1
	move.gravity = Vector3.UP * 0.5
	move.damping_min = 0.8
	move.damping_max = 1.6
	move.scale_min = 0.45
	move.scale_max = 1.0
	move.scale_curve = HighFx._curve([Vector2(0.0, 0.35), Vector2(0.4, 0.85), Vector2(1.0, 1.2)])
	move.color_ramp = HighFx._ramp([[0.0, Color(DUST_COLOR, 0.0)], [0.12, Color(DUST_COLOR, 0.34)], [1.0, Color(DUST_COLOR, 0.0)]])
	var plate := QuadMesh.new()
	plate.material = HighFx._shared(HighFx.SMOKE)
	_dust = GPUParticles3D.new()
	_dust.amount = 14
	_dust.lifetime = 0.75
	_dust.local_coords = false
	_dust.process_material = move
	_dust.draw_pass_1 = plate
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.visibility_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	_dust.emitting = false
	add_child(_dust)


## Called by the model after its pose of the frame stands.
func advance(delta: float) -> void:
	if delta <= 0.0 or not model.is_inside_tree():
		return
	var at := model.global_position
	if _last_at == Vector3.INF or (at - _last_at).length() / delta > RUSH.y:
		_forget(at)
	var velocity := (at - _last_at) / delta
	_last_at = at
	var camera := get_viewport().get_camera_3d()
	var near := camera == null or camera.global_position.distance_to(at) < SIGHT
	_strike_out(clampf(1.0 - _velocity.length() / 5.0, 0.0, 1.0))
	_sway(delta, velocity)
	_kick_dust(at, near)
	_leave_ghosts(delta, velocity, near)
	_draw_blades(delta)


func _forget(at: Vector3) -> void:
	_last_at = at
	_velocity = Vector3.ZERO
	_paths.clear()
	_fall = 0.0


## A cut comes from the legs: the older bodies step into it and turn their shoulders farther.
func _strike_out(still: float) -> void:
	if model.get("_moves") != null or model.get("_hips") == null:
		return
	var hips: Node3D = model.get("_hips")
	hips.position.z = 0.0
	if not model._attack_active or model._dead:
		return
	var time := model._attack_time
	var whole := model._get_attack_duration(model._attack_heavy)
	var impact := whole * (0.28 if model._attack_heavy else 0.22)
	var back := smoothstep(0.0, impact * 0.5, time) * (1.0 - smoothstep(impact * 0.5, impact, time))
	var out := smoothstep(impact * 0.5, impact, time) * (1.0 - smoothstep(whole * 0.5, whole, time))
	if model._attack_heavy:
		out *= 1.3
	var torso: Node3D = model.get("_torso")
	torso.rotation.y *= 1.0 + 0.4 * (back + out)
	torso.rotation.x += 0.10 * back - 0.14 * out
	if not model._on_floor:
		return
	hips.position.z = (0.06 * back - 0.13 * out) * still
	var knees := model.get("_left_shin") != null
	hips.position.y -= (0.030 * back + (0.080 if knees else 0.030) * out) * still
	var left: Node3D = model.get("_left_leg")
	var right: Node3D = model.get("_right_leg")
	left.rotation.x += (0.12 * back + (0.52 if knees else 0.34) * out) * still
	right.rotation.x -= (0.10 * back + (0.34 if knees else 0.30) * out) * still
	if knees:
		(model.get("_left_shin") as Node3D).rotation.x -= (0.20 * back + 0.46 * out) * still
		(model.get("_right_shin") as Node3D).rotation.x -= (0.16 * back + 0.24 * out) * still


## The body leans into its acceleration and into curves, and sinks in when it lands.
func _sway(delta: float, velocity: Vector3) -> void:
	var before := _velocity
	_velocity = _velocity.lerp(velocity, 1.0 - exp(-14.0 * delta))
	var stand := (model.get_parent() as Node3D).global_basis.orthonormalized() * home.basis if model.get_parent() is Node3D else home.basis
	var inside := stand.inverse()
	var push := inside * ((_velocity - before) / delta)
	var pace := inside * _velocity
	var yaw := stand.get_euler().y
	var turning := clampf(wrapf(yaw - _last_yaw, -PI, PI) / delta, -9.0, 9.0)
	_last_yaw = yaw
	var grounded := 1.0 if model._on_floor else 0.35
	var goal := Vector3(clampf(push.z * 0.0055, -0.20, 0.20), 0.0,
			clampf(-push.x * 0.0055 - pace.x * 0.006, -0.20, 0.20) + clampf(turning * clampf(-pace.z / 12.0, 0.0, 1.0) * 0.020, -0.16, 0.16)) * grounded
	if model._dead:
		goal = Vector3.ZERO
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.008)
		_lean_speed += ((goal - _lean) * 170.0 - _lean_speed * 17.0) * step
		_lean += _lean_speed * step
		_squash_speed += (-_squash * 330.0 - _squash_speed * 22.0) * step
		_squash += _squash_speed * step
		left -= step
	if model._on_floor and not _was_on_floor and _fall > 3.0:
		_squash_speed -= clampf(_fall * 0.16, 0.6, 3.2)
	_was_on_floor = model._on_floor
	_fall = maxf(-velocity.y, 0.0) if not model._on_floor else 0.0
	var size := clampf(_squash, -0.16, 0.10)
	model.transform = home * Transform3D(Basis.from_euler(_lean).scaled(Vector3(1.0 - size * 0.55, 1.0 + size, 1.0 - size * 0.55)), Vector3.ZERO)


func _kick_dust(at: Vector3, near: bool) -> void:
	_dust.global_position = at + Vector3.UP * 0.12
	_dust.emitting = near and _burnt < 0.0 and model.is_visible_in_tree() and model._on_floor and not model._dead and not model._cloaked and _velocity.length() > 6.5


func _leave_ghosts(delta: float, velocity: Vector3, near: bool) -> void:
	_ghost_wait -= delta
	if not near or velocity.length() < RUSH.x or _ghost_wait > 0.0 or model._dead or model._cloaked or not model.is_visible_in_tree():
		return
	_ghost_wait = GHOST_GAP
	var material := ShaderMaterial.new()
	material.shader = GHOST
	material.set_shader_parameter("tint", _light_color())
	var ghost := Node3D.new()
	add_child(ghost)
	for part in model._meshes:
		if not part.is_visible_in_tree():
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = part.global_transform
	var tween := ghost.create_tween()
	tween.tween_method(func(left: float) -> void: material.set_shader_parameter("left", left), 0.75, 0.0, GHOST_SECONDS)
	tween.tween_callback(ghost.queue_free)


## Colour of the light around this character.
func _light_color() -> Color:
	return model.light_color()


#region Blades

func _draw_blades(delta: float) -> void:
	_trail.clear_surfaces()
	var cutting := model.is_cutting() and not model._dead and not model._cloaked and model.is_visible_in_tree()
	for path in _paths:
		for row: Array in path:
			row[0] += delta
		while not path.is_empty() and path[0][0] > TRAIL_SECONDS:
			path.pop_front()
	if cutting:
		if not _swinging:
			_paths.clear()
		var nodes := model.weapon_nodes()
		while _paths.size() < nodes.size():
			_paths.append([])
		for i in nodes.size():
			var blade := _blade_of(nodes[i])
			if blade.size() == 2:
				_paths[i].append([0.0, nodes[i].global_transform * blade[0], nodes[i].global_transform * blade[1]])
	_swinging = cutting
	var color := _light_color()
	var drawn := false
	for path in _paths:
		if path.size() < 3 or (path[0][1] as Vector3).distance_to(path[-1][1]) < 0.35:
			continue
		if not drawn:
			drawn = true
			_trail_material.set_shader_parameter("tint", color)
			_trail_material.set_shader_parameter("glow", 2.4)
			_trail_material.set_shader_parameter("left", 1.0 if cutting else 1.0 - path[-1][0] / TRAIL_SECONDS)
		_draw_path(path)


func _draw_path(path: Array) -> void:
	var rows: Array = []
	for i in TRAIL_ROWS + 1:
		var at := float(i) / TRAIL_ROWS * (path.size() - 1)
		var k := mini(int(at), path.size() - 2)
		var four: Array = [path[maxi(k - 1, 0)], path[k], path[k + 1], path[mini(k + 2, path.size() - 1)]]
		var base := (four[1][2] as Vector3).cubic_interpolate(four[2][2], four[0][2], four[3][2], at - k)
		# The point runs on a circle around the hand, not along the chords.
		var from: Vector3 = four[1][1] - four[1][2]
		var to: Vector3 = four[2][1] - four[2][2]
		var way := from.cubic_interpolate(to, four[0][1] - four[0][2], four[3][1] - four[3][2], at - k)
		rows.append([base + way.normalized() * lerpf(from.length(), to.length(), at - k), base])
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _trail_material)
	for i in TRAIL_ROWS:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
			_trail.surface_set_uv(Vector2(float(i + corner.x) / TRAIL_ROWS, corner.y))
			_trail.surface_add_vertex(rows[i + corner.x][corner.y])
	_trail.surface_end()


## The point is what lies farthest from the hand; the light reaches down to a third of the blade.
func _blade_of(weapon: Node3D) -> PackedVector3Array:
	var key := "%s/%s" % [model.get_script().resource_path, weapon.get_path_to(model)]
	key += weapon.name
	if _blades.has(key):
		return _blades[key]
	var far := Vector3.ZERO
	for part: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or part.mesh is ImmediateMesh:
			continue
		var place := weapon.global_transform.affine_inverse() * part.global_transform
		for surface in part.mesh.get_surface_count():
			for point: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var here := place * point
				if here.length_squared() > far.length_squared():
					far = here
	_blades[key] = PackedVector3Array([far, far * 0.35]) if far != Vector3.ZERO else PackedVector3Array()
	return _blades[key]

#endregion

#region Death

func start_burning() -> void:
	if _burn_shader == null:
		_burn_shader = Shader.new()
		var code := SURFACE.code
		var head := code.find(";", code.find("render_mode")) + 1
		var end := code.rfind("}")
		_burn_shader.code = code.substr(0, head) + "\n#include \"res://art/high/burn_away.gdshaderinc\"\n" + code.substr(head, end - head) \
				+ "\tEMISSION += burn(v_local_pos + vec3(0.37));\n}\n"
	_burnt = 0.0
	_burning.clear()
	var made := {}
	var ember := _light_color()
	for part in model._meshes:
		var own := part.material_override as ShaderMaterial
		if own == null or own.shader != CharacterModel.BODY_SHADER:
			if part.visible:
				_others.append(part)
			continue
		if not made.has(own):
			var copy: ShaderMaterial = own.duplicate()
			copy.shader = _burn_shader
			copy.next_pass = null
			copy.set_shader_parameter("ember", ember)
			made[own] = copy
			_burning.append(copy)
		part.material_override = made[own]


## Falls over backwards and burns away. Returns false once nothing is left.
func burn(delta: float, time: float) -> bool:
	if _burnt < 0.0:
		start_burning()
	_burnt = clampf((time - 0.22) / BURN_SECONDS, 0.0, 1.0)
	for material in _burning:
		material.set_shader_parameter("burnt", _burnt)
	for i in _others.size():
		_others[i].visible = _burnt < 0.25 + 0.5 * i / _others.size()
	var body := model._body_root
	# Knees give way first, then the back meets the ground and springs a little.
	var fall := clampf(time / 0.46, 0.0, 1.0)
	var landed := maxf(time - 0.46, 0.0)
	var angle := 1.42 * fall * fall - 0.10 * absf(sin(landed * 11.0)) * exp(-landed * 7.0)
	body.rotation = Vector3(angle, 0.0, 0.28 * smoothstep(0.0, 0.5, time) * model._recoil_side)
	body.position = Vector3(0.0, 0.10 * sin(PI * fall) + 0.10 * fall, 0.25 * fall)
	body.scale = Vector3.ONE
	advance(delta)
	return _burnt < 1.0


func reset() -> void:
	_burnt = -1.0
	for part in _others:
		part.visible = true
	_others.clear()
	_burning.clear()
	_last_at = Vector3.INF
	_lean = Vector3.ZERO
	_lean_speed = Vector3.ZERO
	_squash = 0.0
	_squash_speed = 0.0
	_paths.clear()
	_trail.clear_surfaces()

#endregion
