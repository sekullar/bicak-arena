class_name CharacterModel
extends Node3D
## Shared third-person cartoon character controller: motion, attacks, hit flash, death confetti, highlight.

## Smaller parts throw no shadow of their own, in metres.
const SHADOW_SIZE := 0.16
const HIT_FLASH_DURATION := 0.15
## A flash that does not cover the reaction.
const SHORT_FLASH := 0.05
const DEATH_COLLAPSE_DURATION := 0.34
const BODY_SHADER: Shader = preload("res://art/toon/toon.gdshader")
## Abilities in which the weapon cuts.
const CUTTING: Array[StringName] = [&"iai", &"twin_cut", &"claws", &"flurry", &"shadow", &"soul_crow", &"slam", &"umbra", &"feast", &"dragon"]

var _built := false
var _body_root: Node3D
var _meshes: Array[MeshInstance3D] = []
var _original_materials: Array[Material] = []
var _toon_materials: Array[ShaderMaterial] = []
var _highlight_material: ShaderMaterial
var _confetti: CPUParticles3D

var _speed := 0.0
var _on_floor := true
var _look_pitch := 0.0
var _walk_phase := 0.0
var _idle_time := 0.0

var _attack_active := false
var _attack_heavy := false
var _attack_time := 0.0
var _attack_duration := 0.32
var _attack_hand := 1

var _gesture := &""
var _gesture_time := 0.0
var _gesture_length := 1.0
var _gesture_hold := -1.0
var _struggle := 0.0
var _struggling := false

var _hit_timer := 0.0
var _flash_length := HIT_FLASH_DURATION
## Seconds for which the body still stands still because a blade is stuck in it.
var _held_left := 0.0
var _recoil := 0.0
var _recoil_time := 0.0
var _recoil_side := 1.0
## Where the last blow pushes the body, flat and in the space of this model. Zero without a direction.
var _recoil_way := Vector3.ZERO
var _sliding := false
var _slide_time := 0.0
## The way a killed body goes: direction, metres and the height of the ground there.
var _fall_way := Vector3.ZERO
var _fall_length := 0.0
var _fall_height := 0.0
var _dead := false
var _death_timer := 0.0
var _death_popped := false
var _highlighted := false
var _cloaked := false
## Only exists with high quality.
var _fx: BodyFx
var _shaded := false
## The sculpted body, only with high quality and once its files are loaded.
# Joints; a sculpted body follows them.
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _left_forearm: Node3D
var _right_forearm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_shin: Node3D
var _right_shin: Node3D

var _sculpture: SkinnedBody
var _sculpture_wanted := false
## Moves less often where nobody can tell: far away and outside of the picture.
var thrifty := false
var _saved := 0.0
var _stuck := 0.0
static var _cloak_material: ShaderMaterial


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_body_root = Node3D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)

	_highlight_material = ToonMaterial.create_highlight()
	_build_character(_body_root)

	_meshes = MeshMerger.merge(_meshes, get_script().resource_path)
	for mesh_node in _meshes:
		_original_materials.append(mesh_node.material_override)
		# Buckles and buttons lie in the shadow of the body anyway; each one would be drawn again for it.
		if mesh_node.mesh != null and mesh_node.mesh.get_aabb().get_longest_axis_size() * mesh_node.scale.x < SHADOW_SIZE:
			mesh_node.set_meta(&"small", true)

	_build_confetti()
	_apply_highlight_state()
	_apply_pose(0.0)


## False while the sculpted body is still being loaded.
func is_dressed() -> bool:
	return not Graphics.high or _sculpture != null or not SkinnedBody.exists(_skin_key())


## Middle of the face, for portraits.
func head_position() -> Vector3:
	return _head.global_position + _head.global_basis.y * 0.16


func _process(delta: float) -> void:
	if not _built:
		return
	if thrifty:
		_saved += delta
		if _saved < _pause_between():
			return
		delta = _saved
		_saved = 0.0

	var passed := delta
	var held := _held_left > 0.0
	_held_left = maxf(_held_left - passed, 0.0)
	if held and not _attack_active and _gesture == &"":
		# What the body does by itself goes on: an own blow must not be shown late.
		delta = 0.0
	_idle_time += delta
	_slide_time = _slide_time + delta if _sliding else 0.0
	_struggle = move_toward(_struggle, 1.0 if _struggling else 0.0, delta * 6.0)
	if _gesture != &"":
		_gesture_time += delta
		if _gesture_hold >= 0.0:
			_gesture_time = minf(_gesture_time, _gesture_hold)
		if _gesture_time >= _gesture_length:
			_gesture = &""

	if _hit_timer > 0.0:
		_hit_timer = maxf(_hit_timer - passed, 0.0)
		# Pure white for the first frames, then it fades.
		var flash := minf(_hit_timer / (_flash_length * 0.65), 1.0)
		ToonMaterial.set_flash(_toon_materials, flash)

	_follow_quality()
	if _dead and _fx != null:
		_death_timer += delta
		if not _death_popped and not _fx.burn(delta, _death_timer):
			_death_popped = true
			_body_root.visible = false
		return
	if _dead:
		_death_timer += delta
		var collapse_t := clampf(_death_timer / DEATH_COLLAPSE_DURATION, 0.0, 1.0)
		var ease_t := collapse_t * collapse_t
		_body_root.position.y = lerpf(0.0, -0.38, ease_t)
		_body_root.rotation.x = lerpf(0.0, 1.38, ease_t)
		if _fall_way != Vector3.ZERO:
			_body_root.basis = Basis(Vector3.UP.cross(_fall_way), 1.38 * (1.0 - pow(1.0 - collapse_t, 2.0)))
			_body_root.position = Vector3(0.0, _body_root.position.y, 0.0) + thrown(_death_timer)
		_body_root.scale = Vector3.ONE * lerpf(1.0, 0.72, ease_t)
		if not _death_popped and _death_timer >= DEATH_COLLAPSE_DURATION:
			_death_popped = true
			_body_root.visible = false
			if _confetti != null:
				_confetti.restart()
				_confetti.emitting = true
		return

	if _recoil > 0.0:
		_recoil_time += passed
		if held:
			_recoil_time = minf(_recoil_time, FULL_LEAN)
		_apply_recoil()

	if is_stuck():
		_stuck -= delta
	elif _attack_active:
		_attack_time += delta
		if _attack_time >= _attack_duration:
			_attack_active = false
			_attack_time = 0.0

	if _ward_state != 0:
		_ward_time += delta
		_ward_left -= delta
		if _ward_left <= 0.0 or _attack_active or _gesture != &"":
			_ward_state = 0
	_apply_pose(delta)
	if _fx != null:
		_fx.advance(delta)
	if _sculpture != null:
		_sculpture.follow(delta)


## Seconds between two movements of the body.
func _pause_between() -> float:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _dead or not _built:
		return 0.0
	var at := global_position + Vector3.UP
	var far := camera.global_position.distance_to(at)
	if far > 3.5 and not (camera.is_position_in_frustum(at) or camera.is_position_in_frustum(at + camera.global_basis.x * 1.5)
			or camera.is_position_in_frustum(at - camera.global_basis.x * 1.5)):
		# Its shadow may still be seen.
		return 0.03 if far < 12.0 else 0.10
	if far < 9.0:
		return 0.0
	# Only fast screens skip anything below 18 metres.
	return 0.009 if far < 18.0 else (0.022 if far < 35.0 else 0.033)


func _follow_quality() -> void:
	_follow_skin()
	if Graphics.high == (_fx != null):
		return
	if Graphics.high:
		_fx = BodyFx.new()
		_fx.model = self
		_fx.home = transform
		add_child(_fx)
	else:
		transform = _fx.home
		_fx.queue_free()
		_fx = null
		_apply_highlight_state()


## Name of the sculpted body in art/characters/skins, or nothing.
func _skin_key() -> String:
	return ""


## Nodes whose parts stay visible over the sculpted body.
func _skin_keeps() -> Array[Node3D]:
	return weapon_nodes()


## Values for body.gdshader.
func _skin_look() -> Dictionary:
	return {}


## Whether the old body has legs without knees.
func has_stiff_legs() -> bool:
	return false


## Half the depth of the trunk, which keeps a cape away.
func skin_width() -> float:
	return 0.17


## Height of the hips with straight legs, or 0 if the model plants its feet itself.
func skin_stand() -> float:
	return 0.0


## From the elbow to the middle of the closed hand.
func lower_arm() -> float:
	return 0.285


## Turn of every joint of a sculpted tail against the one before.
func tail_bends(count: int) -> Array[Basis]:
	var bends: Array[Basis] = []
	bends.resize(count)
	bends.fill(Basis.IDENTITY)
	return bends


## Shares the turn of a joint among several joints of a sculpted tail.
static func _share_bend(turn: Vector3, among: int) -> Basis:
	return Basis.from_euler(turn / among)


## Adapts the model to its sculpted body, and back.
func _on_skin(_on: bool) -> void:
	pass


## A part that only the sculpted body needs, such as a weapon that belongs to a sleeve otherwise.
func _add_skin_part(parent: Node3D, mesh: Mesh, material: Material, node_name: String) -> void:
	_original_materials.append(material)
	_add_part(parent, mesh, material, node_name)


## Direction of the hilt in the left (0) or right (1) hand below the body root, or nothing for an open hand.
func held_axis(_side: int) -> Vector3:
	return Vector3.ZERO


## How far the hilt lies beside the end of the forearm, in the frame of the forearm.
func hilt_offset(_side: int) -> Vector3:
	return Vector3.ZERO


func _follow_skin() -> void:
	if Graphics.high == (_sculpture != null) or _dead:
		return
	if not Graphics.high:
		_remove_skin()
		return
	var key := _skin_key()
	if not SkinnedBody.exists(key):
		return
	var waiting := false
	for file in SkinnedBody.files_of(key):
		if ResourceLoader.has_cached(file):
			continue
		if not _sculpture_wanted:
			BackgroundLoads.request(file)
		waiting = waiting or BackgroundLoads.is_loading(file)
	_sculpture_wanted = true
	if not waiting:
		_wear_skin(key)


func _wear_skin(key: String) -> void:
	_sculpture = SkinnedBody.new()
	_on_skin(true)
	_sculpture.wear(self, key, _skin_keeps(), _skin_look())
	_meshes.append(_sculpture.mesh)
	_original_materials.append(_sculpture.material)
	_toon_materials.append(_sculpture.material)
	_apply_highlight_state()


func _remove_skin() -> void:
	var at := _meshes.find(_sculpture.mesh)
	_meshes.remove_at(at)
	_original_materials.remove_at(at)
	_toon_materials.erase(_sculpture.material)
	_sculpture.take_off()
	_sculpture = null
	_sculpture_wanted = false
	_on_skin(false)


## Nodes whose farthest point draws light during a cut.
func weapon_nodes() -> Array[Node3D]:
	return []


## Time of the blow against the moment of its hit, or INF without a blow.
func swing_clock() -> float:
	return _attack_time - _get_attack_impact(_attack_heavy) if _attack_active else INF


## The blade sticks in what it hit.
func is_stuck() -> bool:
	return _stuck > 0.0 and _attack_active


## The blow of this moment has met a body: the weapon sticks for a blink, and its light turns white.
func land_blow(strong: bool) -> void:
	if _dead or not _attack_active or absf(swing_clock()) > 0.16:
		return
	_stuck = 0.065 if strong else 0.035
	if _fx != null:
		_fx.whiten()


## High quality: glows for a moment in the colour of the blow it received.
func ignite(color: Color, strong: bool) -> void:
	if _fx != null:
		_fx.ignite(color, strong)


## Colour of the light behind the blades.
func light_color() -> Color:
	return _get_confetti_colors()[0]


func set_motion(speed: float, on_floor: bool) -> void:
	_speed = maxf(speed, 0.0)
	_on_floor = on_floor


func set_sliding(on: bool) -> void:
	_sliding = on


func set_look_pitch(pitch: float) -> void:
	_look_pitch = clampf(pitch, -1.2, 1.2)


## Lets a held gesture run to its end.
func release_gesture() -> void:
	_gesture_hold = -1.0


func play_gesture(gesture: StringName, seconds: float, hold_at := -1.0) -> void:
	_attack_active = false
	_gesture = gesture
	_gesture_time = 0.0
	_gesture_length = seconds
	_gesture_hold = hold_at


## Arms and legs flail while something carries the character around.
func set_struggling(on: bool) -> void:
	_struggling = on


## Arms and legs of someone who is carried around.
func _flail(arms: Array[Node3D], legs: Array[Node3D]) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var beat := _idle_time * 17.0 + i * 2.1
		arms[i].rotation = arms[i].rotation.lerp(Vector3(2.3 + sin(beat) * 0.6, 0.0, side * (0.7 + cos(beat) * 0.3)), _struggle)
		legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(beat * 0.8) * 0.9, _struggle)
	_torso.rotation.z += sin(_idle_time * 9.0) * 0.35 * _struggle


func play_attack(heavy: bool) -> void:
	_ensure_built()
	_gesture = &""
	if _dead:
		return
	_attack_active = true
	_stuck = 0.0
	_attack_heavy = heavy
	_attack_time = 0.0
	_attack_duration = _get_attack_duration(heavy)
	if not heavy:
		_attack_hand = -_attack_hand


## Snaps back, squashes and wobbles upright again. `strength` is 0 to 1.
func _apply_recoil() -> void:
	if _recoil_way != Vector3.ZERO:
		_apply_push()
		return
	var fade := exp(-_recoil_time * 7.0)
	if fade < 0.03:
		_recoil = 0.0
		fade = 0.0
	var wobble := cos(_recoil_time * 22.0) * fade * _recoil
	var rattle := sin(_recoil_time * 95.0) * maxf(1.0 - _recoil_time / 0.12, 0.0) * _recoil
	_body_root.rotation = Vector3(wobble * 0.55, 0.0, wobble * 0.4 * _recoil_side)
	_body_root.position = Vector3(rattle * 0.09, 0.0, wobble * 0.12)
	# Real bodies are thrown back instead of being squeezed.
	var soft := 0.25 if _fx != null else 1.0
	_body_root.scale = Vector3(1.0 + wobble * 0.16 * soft, 1.0 - wobble * 0.2 * soft, 1.0 + wobble * 0.16 * soft)
	if _fx != null:
		_body_root.rotation.y = wobble * 0.5 * _recoil * _recoil_side


## Seconds until the body leans the farthest.
const FULL_LEAN := 0.02


## The body stands still in the middle of the blow.
func hold_still(seconds: float) -> void:
	_held_left = seconds


## How far the body gives way to the last blow, from 1 down to 0 with one small swing past the middle.
## `later` lets a part follow the others.
func _give(later := 0.0) -> float:
	var time := _recoil_time - later
	if _recoil <= 0.0 or time < 0.0:
		return 0.0
	return minf(time / FULL_LEAN, 1.0) * exp(-time * lerpf(9.0, 5.5, _recoil)) * cos(time * 8.5) * _recoil


## The whole body is knocked along the push; the rest of the movement is in the joints of `ActingModel`.
func _apply_push() -> void:
	if _recoil_time > 0.8:
		_recoil = 0.0
	var give := _give()
	var rattle := sin(_recoil_time * 95.0) * maxf(1.0 - _recoil_time / 0.10, 0.0) * _recoil
	var side := Vector3.UP.cross(_recoil_way)
	_body_root.basis = Basis(side, give * 0.24)
	_body_root.position = _recoil_way * give * 0.17 + side * rattle * 0.05
	if _held_left > 0.0:
		_body_root.position += side * sin(_held_left * 150.0) * 0.03 * _recoil
	_body_root.scale = Vector3.ONE


## `push` is the direction of the blow in the world.
func play_hit(strength := 0.5, push := Vector3.ZERO) -> void:
	_ensure_built()
	if _dead:
		return
	_recoil_way = _own_way(push)
	_recoil = clampf(strength, 0.2, 1.3)
	_recoil_time = 0.0
	_recoil_side = -_recoil_side
	_flash_length = SHORT_FLASH if Feel.has_weight() and _recoil_way != Vector3.ZERO else HIT_FLASH_DURATION
	_hit_timer = _flash_length
	ToonMaterial.set_flash(_toon_materials, 1.0)


## A direction of the world, flat, in the space of this model.
func _own_way(push: Vector3) -> Vector3:
	push.y = 0.0
	if push.length() < 0.05 or not is_inside_tree():
		return Vector3.ZERO
	var way := global_basis.inverse() * push
	way.y = 0.0
	return way.normalized()


## Metres a body flies when the push that kills it is this strong.
const THROW_RANGE := Vector2(1.0, 2.6)
const THROW_SECONDS := 0.5


## How far a killed body goes: not through walls and not over an edge.
func _plan_fall(push: Vector3) -> void:
	_fall_way = _own_way(push)
	_fall_length = 0.0
	_fall_height = 0.0
	if _fall_way == Vector3.ZERO:
		return
	var way := (push * Vector3(1.0, 0.0, 1.0)).normalized()
	var space := get_world_3d().direct_space_state
	var chest := global_position + Vector3.UP * 0.9
	var most := remap(clampf(push.length(), 1.5, 14.0), 1.5, 14.0, THROW_RANGE.x, THROW_RANGE.y)
	# The body ends up lying with its head this far ahead of its feet.
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + way * (most + 1.6), Melee.WORLD_MASK))
	if not wall.is_empty():
		most = maxf(chest.distance_to(wall.position) - 1.6, 0.0)
	while _fall_length < most:
		var next := minf(_fall_length + 0.4, most)
		var at := chest + way * next
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 1.7, Melee.WORLD_MASK))
		if ground.is_empty():
			return
		_fall_length = next
		_fall_height = ground.position.y - global_position.y


## Where the killed body is after `time`, in the space of this model.
func thrown(time: float) -> Vector3:
	var part := clampf(time / THROW_SECONDS, 0.0, 1.0)
	var gone := 1.0 - (1.0 - part) * (1.0 - part)
	return _fall_way * _fall_length * gone + Vector3.UP * (_fall_height * gone + sin(PI * part) * 0.10 * _fall_length)


func play_death(push := Vector3.ZERO) -> void:
	_ensure_built()
	if _dead:
		return
	if _held_left > 0.0:
		_recoil_time = FULL_LEAN
		_apply_pose(0.0)
		if _sculpture != null:
			_sculpture.follow(0.0)
	_dead = true
	_plan_fall(push)
	_recoil = 0.0
	# A body that is held falls when the blade lets go of it.
	_death_timer = -_held_left
	_held_left = 0.0
	_death_popped = false
	_attack_active = false
	_hit_timer = 0.0
	ToonMaterial.set_flash(_toon_materials, 0.0)


func reset_pose() -> void:
	_ensure_built()
	_gesture = &""
	_struggle = 0.0
	_struggling = false
	_dead = false
	_recoil = 0.0
	_recoil_way = Vector3.ZERO
	_fall_way = Vector3.ZERO
	_held_left = 0.0
	_sliding = false
	_death_timer = 0.0
	_death_popped = false
	_attack_active = false
	_ward_state = 0
	_attack_time = 0.0
	_hit_timer = 0.0
	_speed = 0.0
	_on_floor = true
	_look_pitch = 0.0
	_body_root.visible = true
	_body_root.position = Vector3.ZERO
	_body_root.rotation = Vector3.ZERO
	_body_root.scale = Vector3.ONE
	ToonMaterial.set_flash(_toon_materials, 0.0)
	if _fx != null:
		_fx.reset()
	if _confetti != null:
		_confetti.emitting = false
	_apply_highlight_state()
	_apply_pose(0.0)
	if _sculpture != null:
		_sculpture.follow(0.0)


func set_highlight(on: bool) -> void:
	_ensure_built()
	_highlighted = on
	_apply_highlight_state()


## Nearly invisible, see cloak.gdshader.
func set_cloaked(on: bool) -> void:
	_ensure_built()
	if on != _cloaked:
		_cloaked = on
		_apply_highlight_state()


## A living shadow, see ShadeFigure.
func set_shaded(on: bool) -> void:
	_ensure_built()
	_shaded = on
	_apply_highlight_state()


## Turns a blade away while guarding.
func parry() -> void:
	pass


## 0 while there is no parry, 1 with the weapon held up, 2 while it hangs low after one that met nothing.
var _ward_state := 0
var _ward_left := 0.0
var _ward_time := 0.0


func raise_weapon(seconds: float) -> void:
	_start_parry(1, seconds + 0.1)


## Holds on a moment longer, and the blow goes through the arms.
func meet_blade() -> void:
	_start_parry(1, 0.22)


func lower_weapon(seconds: float) -> void:
	_start_parry(2, seconds)


func drop_parry() -> void:
	_ward_state = 0


func _start_parry(state: int, seconds: float) -> void:
	_ensure_built()
	if _dead:
		return
	_attack_active = false
	_gesture = &""
	if state != _ward_state:
		_ward_time = 0.0
	_ward_state = state
	_ward_left = seconds


func _apply_highlight_state() -> void:
	if _cloak_material == null:
		_cloak_material = ShaderMaterial.new()
		_cloak_material.shader = preload("res://art/toon/cloak.gdshader")
	for i in _meshes.size():
		_meshes[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _cloaked or _meshes[i].has_meta(&"small") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if _highlighted:
			_meshes[i].material_override = _highlight_material
		elif _cloaked:
			_meshes[i].material_override = _cloak_material
		elif _shaded:
			_meshes[i].material_override = ShadeFigure.material()
		else:
			_meshes[i].material_override = _original_materials[i]


func _register_material(mat: ShaderMaterial) -> ShaderMaterial:
	_toon_materials.append(mat)
	return mat


func _add_part(
	parent: Node3D,
	mesh: Mesh,
	material: Material,
	node_name: String,
	pos := Vector3.ZERO,
	rot_deg := Vector3.ZERO
) -> MeshInstance3D:
	var mi := ToonMesh.make_instance(mesh, material, node_name, pos, rot_deg)
	parent.add_child(mi)
	_meshes.append(mi)
	return mi


func _build_confetti() -> void:
	var particles := CPUParticles3D.new()
	particles.name = "DeathConfetti"
	particles.position = Vector3(0.0, 0.95, 0.0)
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.emitting = false
	particles.amount = 42
	particles.lifetime = 0.95
	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 115.0
	particles.initial_velocity_min = 3.2
	particles.initial_velocity_max = 7.2
	particles.gravity = Vector3(0.0, -9.5, 0.0)
	particles.angular_velocity_min = -420.0
	particles.angular_velocity_max = 420.0
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.4

	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.11)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.vertex_color_use_as_albedo = true
	quad.material = pmat
	particles.mesh = quad

	var grad := Gradient.new()
	var palette := _get_confetti_colors()
	grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	grad.colors = palette
	particles.color_initial_ramp = grad

	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	particles.color_ramp = fade

	add_child(particles)
	_confetti = particles


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(0.2, 0.9, 0.85),
		Color(1.0, 0.85, 0.2),
		Color(1.0, 0.4, 0.35),
		Color(0.95, 0.98, 1.0),
	])


func _get_attack_duration(_heavy: bool) -> float:
	return 0.32


func _get_attack_impact(heavy: bool) -> float:
	return _get_attack_duration(heavy) * 0.25


func _build_character(_root: Node3D) -> void:
	pass


func _apply_pose(_delta: float) -> void:
	pass
