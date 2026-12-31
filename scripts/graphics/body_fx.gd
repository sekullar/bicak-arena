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
const TRAIL_SECONDS := 0.24
const TRAIL_SECONDS_HEAVY := 0.34
## Speed of a blade's point against the body, in metres per second, from which on it draws light, and at which it is full.
const TRAIL_PACE := Vector2(2.2, 7.5)
## How long before the hit the light may begin.
const TRAIL_LEAD := 0.12
const TRAIL_LEAD_HEAVY := 0.20
const WHITE_SECONDS := 0.10
const TRAIL_ROWS := 28
## Beyond this distance the light is drawn coarser and nothing small flies off the blades.
const FINE := 12.0
## Glowing line on the ground.
const TRACK: Shader = preload("res://art/high/ember_track.gdshader")
const TRACK_SECONDS := 1.0
const STRUCK_SECONDS := 0.55
const AURA_SECONDS := 0.75
const BURN_SECONDS := 1.5
## Farther away nobody sees dust or images.
const SIGHT := 45.0

## Burning versions by shader.
static var _burn_shaders: Dictionary[Shader, Shader] = {}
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
var _trail := ArrayMesh.new()
var _trail_node: MeshInstance3D
var _trail_material := ShaderMaterial.new()
## Per blade the latest [age, point, base, strength] in the world.
var _paths: Array[Array] = []
## Paths of earlier swings, which fade on their own.
var _left_paths: Array[Array] = []
var _swinging := false
## Time of the swing against its hit, and how strongly the blades draw at the moment.
var _clock := INF
var _power := 0.0
## The blades have come to rest after the hit; whatever moves them now is no blow.
var _spent := false
var _white := 0.0
var _rows := TRAIL_ROWS
var _close := true
var _theme := {}
var _embers: Embers
var _petals: Petals
var _light: OmniLight3D
var _aura := 0.0
var _struck := 0.0
var _struck_color := Color.WHITE
var _aura_shown := 0.0
var _last_gesture: StringName = &""
## Lines on the ground: arrays of [age, place, half width].
var _tracks: Array[Array] = []
var _track_mesh := ImmediateMesh.new()
var _track_material := ShaderMaterial.new()
## The line that still grows: 0 none, 1 blade, 2 feet.
var _tracking := 0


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
	_track_material.shader = TRACK
	var tracks := MeshInstance3D.new()
	tracks.mesh = _track_mesh
	tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracks.custom_aabb = _trail_node.custom_aabb
	add_child(tracks)
	_embers = Embers.create()
	add_child(_embers)
	_theme = BlowTheme.of_script(model)
	_petals = Petals.create(_theme)
	add_child(_petals)
	_trail_material.set_shader_parameter("glow", 2.4)
	_trail_material.set_shader_parameter("left", 1.0)
	_trail_material.set_shader_parameter("strands", _theme.strands)
	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.omni_attenuation = 1.4
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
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
	_close = camera == null or camera.global_position.distance_to(at) < FINE
	_rows = TRAIL_ROWS if _close else TRAIL_ROWS / 2
	_strike_out(clampf(1.0 - _velocity.length() / 5.0, 0.0, 1.0))
	_sway(delta, velocity)
	_kick_dust(at, near)
	_leave_ghosts(delta, velocity, near)
	_draw_blades(delta)
	_glow(delta, velocity)
	_draw_tracks(delta, velocity, near)


func _forget(at: Vector3) -> void:
	_last_at = at
	_velocity = Vector3.ZERO
	_paths.clear()
	_left_paths.clear()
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
		if model._sculpture != null and part == model._sculpture.mesh:
			var still := model._sculpture.frozen(material)
			ghost.add_child(still)
			still.global_transform = model._sculpture.global_transform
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

## The light follows the blades through the whole movement: it grows with their speed, thins out while they slow
## down, and what they left behind goes out piece by piece, even when the next blow has begun.
func _draw_blades(delta: float) -> void:
	if _trail.get_surface_count() > 0:
		_trail.clear_surfaces()
	_white = move_toward(_white, 0.0, delta / WHITE_SECONDS)
	var heavy := model._attack_heavy
	var life := delta / (TRAIL_SECONDS_HEAVY if heavy else TRAIL_SECONDS)
	for paths: Array[Array] in [_paths, _left_paths]:
		for path in paths:
			for row: Array in path:
				row[0] += life
			while not path.is_empty() and path[0][0] >= 1.0:
				path.pop_front()
	_left_paths = _left_paths.filter(func(path: Array) -> bool: return not path.is_empty())
	var shown := not model._dead and not model._cloaked and model.is_visible_in_tree()
	var clock := model.swing_clock()
	var gesture := model._gesture in CharacterModel.CUTTING
	if clock < _clock - 0.02 or gesture and not _swinging:
		_spent = false
		_power = 0.0
		_leave_paths()
	_clock = clock
	var lead := TRAIL_LEAD_HEAVY if heavy else TRAIL_LEAD
	var cutting := shown and (gesture or clock != INF and clock >= -lead and not _spent)
	if cutting and not model.is_stuck():
		_follow_blades(delta, clock, gesture)
	elif not cutting:
		if _swinging:
			_leave_paths()
		_power = 0.0
	_swinging = cutting
	if not shown:
		return
	_trail_material.set_shader_parameter("tint", _theme.color)
	_trail_material.set_shader_parameter("white", _white)
	for paths: Array[Array] in [_left_paths, _paths]:
		for path in paths:
			if path.size() < 3:
				continue
			# Along the way: after a full turn the ends meet again.
			var way := 0.0
			for i in path.size() - 1:
				way += (path[i][1] as Vector3).distance_to(path[i + 1][1])
			if way > 0.35:
				_draw_path(path)


func _leave_paths() -> void:
	for path in _paths:
		if path.size() > 2:
			_left_paths.append(path)
	_paths.clear()


func _follow_blades(delta: float, clock: float, gesture: bool) -> void:
	var nodes := model.weapon_nodes()
	while _paths.size() < nodes.size():
		_paths.append([])
	var goal := 1.0 if gesture else 0.0
	var places: Array[PackedVector3Array] = []
	for i in nodes.size():
		var blade := _blade_of(nodes[i])
		if blade.size() != 2:
			places.append(PackedVector3Array())
			continue
		places.append(PackedVector3Array([nodes[i].global_transform * blade[0], nodes[i].global_transform * blade[1]]))
		if not _paths[i].is_empty():
			var pace := ((places[i][0] - (_paths[i][-1][1] as Vector3)) / delta - _velocity).length()
			goal = maxf(goal, smoothstep(TRAIL_PACE.x, TRAIL_PACE.y, pace))
	_power = goal if goal > _power else move_toward(_power, goal, delta * 7.0)
	if not gesture and clock > 0.06 and _power < 0.05:
		_spent = true
		return
	for i in nodes.size():
		if places[i].is_empty():
			continue
		if not _paths[i].is_empty():
			var before: Vector3 = _paths[i][-1][1]
			_embers.along(before, places[i][0], delta, _theme.color, (30.0 if model._attack_heavy else 15.0) * _power)
			if _close:
				_petals.along(before, places[i][0], delta, _power)
		_paths[i].append([0.0, places[i][0], places[i][1], _power])


## The blade has met a body: for a blink its light is pure white.
func whiten() -> void:
	_white = 1.0


## The blade lights up what is around it, and power runs over the body.
## The body glows in the colour of the one who struck it and cools down again.
func ignite(color: Color, strong: bool) -> void:
	_struck_color = color
	_struck = maxf(_struck, 1.0 if strong else 0.6)


func _glow(delta: float, velocity: Vector3) -> void:
	var gesture: StringName = model._gesture
	if gesture != _last_gesture and gesture != &"" and gesture != &"inspect" and not model._cloaked:
		_aura = 1.0
	_last_gesture = gesture
	if velocity.length() > RUSH.x and not model._cloaked:
		_aura = maxf(_aura, 0.8)
	_aura = 0.0 if model._dead or model._cloaked else move_toward(_aura, 0.0, delta / AURA_SECONDS)
	_struck = 0.0 if model._dead or model._cloaked else move_toward(_struck, 0.0, delta / STRUCK_SECONDS)
	var shown := maxf(_aura, _struck)
	if shown != _aura_shown:
		_aura_shown = shown
		ToonMaterial.set_aura(model._toon_materials, _struck_color if _struck > _aura else _light_color(), shown * shown)
	var wanted := 0.0
	if _swinging and not _paths.is_empty() and not _paths[0].is_empty():
		wanted = (4.5 if model._attack_heavy else 2.6) * _power + 5.0 * _white
		_light.global_position = _paths[0][-1][1]
	elif _aura > 0.0:
		wanted = 3.0 * _aura
		_light.global_position = model.global_position + Vector3.UP
	_light.light_energy = lerpf(_light.light_energy, wanted, 1.0 - exp(-22.0 * delta))
	_light.visible = _light.light_energy > 0.05
	_light.light_color = _theme.color if _swinging else _light_color()


func _draw_tracks(delta: float, velocity: Vector3, near: bool) -> void:
	_track_mesh.clear_surfaces()
	for track in _tracks.duplicate():
		for row: Array in track:
			row[0] += delta / TRACK_SECONDS
		while not track.is_empty() and track[0][0] >= 1.0:
			track.pop_front()
		if track.is_empty():
			_tracks.erase(track)
	var ground := model.global_position.y + 0.035
	var now := 0
	var place := Vector3.ZERO
	if near and model._on_floor and not model._dead and not model._cloaked and model.is_visible_in_tree():
		if _swinging and model._attack_heavy and model._attack_time > model._attack_duration * 0.16 and not _paths.is_empty() and not _paths[0].is_empty():
			var point: Vector3 = _paths[0][-1][1]
			# Slow parts of the movement leave nothing.
			if point.y - ground < 1.5 and _paths[0].size() > 1 and point.distance_to(_paths[0][-2][1]) > 6.0 * delta:
				now = 1
				place = Vector3(point.x, ground, point.z)
		elif velocity.length() > RUSH.x and velocity.length() < RUSH.y:
			now = 2
			place = Vector3(model.global_position.x, ground, model.global_position.z)
	if now != 0:
		if now != _tracking or _tracks.is_empty():
			_tracks.append([])
		var line: Array = _tracks[-1]
		if line.is_empty() or (line[-1][1] as Vector3).distance_to(place) > 0.05:
			line.append([0.0, place, 0.07 if now == 1 else 0.13])
	_tracking = now
	_track_material.set_shader_parameter("tint", _theme.color)
	for rough in _tracks:
		if rough.size() < 2:
			continue
		var track := _rounded(rough)
		var length := 0.0
		_track_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _track_material)
		for i in track.size():
			var along: Vector3 = track[mini(i + 1, track.size() - 1)][1] - track[maxi(i - 1, 0)][1]
			var aside := along.cross(Vector3.UP).normalized() * (track[i][2] as float)
			length += (track[i][1] as Vector3).distance_to(track[maxi(i - 1, 0)][1])
			for side: float in [-1.0, 1.0]:
				_track_mesh.surface_set_color(Color(track[i][0], 0.0, 0.0, 1.0))
				_track_mesh.surface_set_uv(Vector2(length, side * 0.5 + 0.5))
				_track_mesh.surface_add_vertex(track[i][1] + aside * side)
		_track_mesh.surface_end()


## Between the frames the way was a curve.
static func _rounded(track: Array) -> Array:
	var fine: Array = []
	for i in track.size() - 1:
		var before: Array = track[maxi(i - 1, 0)]
		var after: Array = track[mini(i + 2, track.size() - 1)]
		for k in 5:
			var x := k / 5.0
			fine.append([lerpf(track[i][0], track[i + 1][0], x), (track[i][1] as Vector3).cubic_interpolate(track[i + 1][1], before[1], after[1], x), track[i][2]])
	fine.append(track[-1])
	return fine


func _draw_path(path: Array) -> void:
	# As fine as the way is long; every frame counts with twelve fighters around.
	var last := path.size() - 1
	var steps := mini(last * 3, _rows)
	var places := PackedVector3Array()
	var colors := PackedColorArray()
	var ways := PackedVector2Array()
	places.resize(steps * 2 + 2)
	colors.resize(steps * 2 + 2)
	ways.resize(steps * 2 + 2)
	var k := -1
	var before: Array
	var one: Array
	var two: Array
	var after: Array
	for i in steps + 1:
		var at := float(i) / steps * last
		var now := mini(int(at), last - 1)
		if now != k:
			k = now
			before = path[maxi(k - 1, 0)]
			one = path[k]
			two = path[k + 1]
			after = path[mini(k + 2, last)]
		var x := at - k
		var base := (one[2] as Vector3).cubic_interpolate(two[2], before[2], after[2], x)
		# The point runs on a circle around the hand, not along the chords.
		var from: Vector3 = one[1] - one[2]
		var to: Vector3 = two[1] - two[2]
		var way := from.cubic_interpolate(to, before[1] - before[2], after[1] - after[2], x)
		var old := lerpf(one[0], two[0], x)
		# What the blade left behind spreads and flutters while it goes out.
		var reach := lerpf(from.length(), to.length(), x) * (1.0 + old * (0.10 + 0.10 * sin(at * 1.9 + i * 0.7)))
		var life := Color(clampf(lerpf(one[3], two[3], x) * (1.0 - old), 0.0, 1.0), 0.0, 0.0)
		var along := float(i) / steps
		places[i * 2] = base + way.normalized() * reach
		places[i * 2 + 1] = base
		colors[i * 2] = life
		colors[i * 2 + 1] = life
		ways[i * 2] = Vector2(along, 0.0)
		ways[i * 2 + 1] = Vector2(along, 1.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = ways
	_trail.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_trail.surface_set_material(_trail.get_surface_count() - 1, _trail_material)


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

static func _burning_shader(plain: Shader) -> Shader:
	if not _burn_shaders.has(plain):
		var code := plain.code
		var head := code.find(";", code.find("render_mode")) + 1
		var end := code.rfind("}")
		var shader := Shader.new()
		shader.code = code.substr(0, head) + "\n#include \"res://art/high/burn_away.gdshaderinc\"\n" + code.substr(head, end - head) \
				+ "\tEMISSION += burn(v_local_pos + vec3(0.37));\n}\n"
		_burn_shaders[plain] = shader
	return _burn_shaders[plain]


func start_burning() -> void:
	_burnt = 0.0
	_burning.clear()
	var made := {}
	var ember := _light_color()
	for part in model._meshes:
		var own := part.material_override as ShaderMaterial
		if own == null or own.shader != CharacterModel.BODY_SHADER and own.shader != SkinnedBody.SHADER:
			if part.visible:
				_others.append(part)
			continue
		if not made.has(own):
			var copy: ShaderMaterial = own.duplicate()
			copy.shader = _burning_shader(SURFACE if own.shader == CharacterModel.BODY_SHADER else own.shader)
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
	if model._fall_way != Vector3.ZERO:
		# Swept off its feet: the body tips over at once.
		angle += 1.42 * (1.0 - (1.0 - fall) * (1.0 - fall) - fall * fall)
		body.basis = Basis(Vector3.UP.cross(model._fall_way), angle) * Basis(Vector3.UP, 0.5 * smoothstep(0.0, 0.5, time) * model._recoil_side)
		body.position = Vector3.UP * 0.10 * fall + model.thrown(time)
	body.scale = Vector3.ONE
	advance(delta)
	return _burnt < 1.0


func reset() -> void:
	_burnt = -1.0
	for part in _others:
		part.visible = true
	_others.clear()
	_burning.clear()
	_tracks.clear()
	_track_mesh.clear_surfaces()
	_tracking = 0
	_aura = 0.0
	_last_at = Vector3.INF
	_lean = Vector3.ZERO
	_lean_speed = Vector3.ZERO
	_squash = 0.0
	_squash_speed = 0.0
	_paths.clear()
	_left_paths.clear()
	_white = 0.0
	_trail.clear_surfaces()

#endregion
