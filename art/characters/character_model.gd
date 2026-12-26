class_name CharacterModel
extends Node3D
## Shared third-person cartoon character controller: motion, attacks, hit flash, death confetti, highlight.

## Smaller parts throw no shadow of their own, in metres.
const SHADOW_SIZE := 0.16
const HIT_FLASH_DURATION := 0.15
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
var _recoil := 0.0
var _recoil_time := 0.0
var _recoil_side := 1.0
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

	_idle_time += delta
	_struggle = move_toward(_struggle, 1.0 if _struggling else 0.0, delta * 6.0)
	if _gesture != &"":
		_gesture_time += delta
		if _gesture_hold >= 0.0:
			_gesture_time = minf(_gesture_time, _gesture_hold)
		if _gesture_time >= _gesture_length:
			_gesture = &""

	if _hit_timer > 0.0:
		_hit_timer = maxf(_hit_timer - delta, 0.0)
		var flash := _hit_timer / HIT_FLASH_DURATION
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
		_body_root.scale = Vector3.ONE * lerpf(1.0, 0.72, ease_t)
		if not _death_popped and _death_timer >= DEATH_COLLAPSE_DURATION:
			_death_popped = true
			_body_root.visible = false
			if _confetti != null:
				_confetti.restart()
				_confetti.emitting = true
		return

	if _recoil > 0.0:
		_recoil_time += delta
		_apply_recoil()

	if _attack_active:
		_attack_time += delta
		if _attack_time >= _attack_duration:
			_attack_active = false
			_attack_time = 0.0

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


## Direction of a weapon in a hand below the body root; `along` is the way of its hilt in the weapon.
func _hilt(arm: Node3D, forearm: Node3D, weapon: Basis, along := Vector3.UP) -> Vector3:
	return (_hips.basis * _torso.basis * arm.basis * forearm.basis * weapon * along).normalized()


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
			ResourceLoader.load_threaded_request(file)
		waiting = waiting or ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS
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


func is_cutting() -> bool:
	# The way back to the stance is no cut.
	return _attack_active and _attack_time < _get_attack_duration(_attack_heavy) * 0.6 or _gesture in CUTTING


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


## Lays the ability pose over the finished pose of the frame. Arm angles: 0 hangs
## down, 1.5 points forward, 2.5 is overhead.
func _apply_gesture(torso: Node3D, arms: Array[Node3D], forearms: Array[Node3D], legs: Array[Node3D]) -> void:
	if _struggle > 0.0:
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var beat := _idle_time * 17.0 + i * 2.1
			arms[i].rotation = arms[i].rotation.lerp(Vector3(2.3 + sin(beat) * 0.6, 0.0, side * (0.7 + cos(beat) * 0.3)), _struggle)
			legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(beat * 0.8) * 0.9, _struggle)
		torso.rotation.z += sin(_idle_time * 9.0) * 0.35 * _struggle
	if _gesture == &"":
		return
	var time := _gesture_time
	var weight := smoothstep(0.0, 0.08, time) * (1.0 - smoothstep(_gesture_length - 0.16, _gesture_length, time))
	var bend := 0.0
	var raise := 1.5
	var spread := 0.1
	var fold := 0.2
	var twist := 0.0
	match _gesture:
		&"crouch":
			bend = -0.95
			raise = 1.15
		&"wall":
			raise = 1.75
			fold = 0.5
		&"cast":
			raise = lerpf(0.8, 1.6, smoothstep(0.14, 0.26, time)) + sin(time * 26.0) * 0.3
			bend = lerpf(0.2, -0.25, smoothstep(0.14, 0.26, time))
		&"cast_big":
			raise = lerpf(2.7, 1.3, smoothstep(0.36, 0.48, time))
			bend = lerpf(0.3, -0.35, smoothstep(0.36, 0.48, time))
			spread = 0.45
		&"lift":
			var up := smoothstep(0.24, 0.60, time)
			var out := smoothstep(0.70, 0.80, time)
			bend = lerpf(lerpf(-1.05, 0.22, up), -0.45, out)
			raise = lerpf(lerpf(1.0, 2.75, up), 1.3, out)
			spread = 0.25
		&"roar":
			bend = 0.32
			raise = 2.1
			spread = 0.85 + sin(time * 50.0) * 0.05
			fold = 1.0
		&"charge":
			bend = -0.75
			raise = 0.5
			spread = 0.4
		&"decoy":
			var push := smoothstep(0.18, 0.28, time)
			raise = lerpf(1.1, 1.65, push)
			fold = lerpf(1.4, 0.05, push)
			bend = lerpf(0.15, -0.3, push)
		&"vanish":
			raise = 2.0
			fold = 1.7
			bend = -0.25
		&"hook":
			raise = lerpf(2.6, 1.5, smoothstep(0.2, 0.32, time)) + sin(_idle_time * 22.0) * 0.12
			spread = 0.35
		&"shadow":
			var rip := smoothstep(0.35, 0.5, time)
			raise = lerpf(1.7, 1.2, rip)
			spread = lerpf(-0.6, 1.1, rip)
			fold = lerpf(0.9, 0.1, rip)
		&"erupt":
			var out := smoothstep(0.18, 0.28, time)
			raise = lerpf(2.5, 0.9, out)
			spread = lerpf(0.1, 1.1, out)
			bend = lerpf(0.25, -0.3, out)
		&"shield":
			raise = 1.7
			spread = 0.5 + sin(time * 14.0) * 0.35
		&"ignite":
			raise = 1.25
			fold = 0.9
		&"slam":
			var down := smoothstep(0.24, 0.36, time)
			raise = lerpf(2.75, 0.8, down)
			bend = lerpf(0.3, -0.75, down)
		&"beam":
			var thrust := smoothstep(0.58, 0.68, time)
			raise = lerpf(0.35, 1.55, thrust) + sin(_idle_time * 45.0) * 0.02
			spread = lerpf(0.1, -0.2, thrust)
			fold = lerpf(1.3, 0.05, thrust)
			bend = lerpf(0.2, -0.28, thrust)
		&"phase":
			raise = lerpf(2.0, 0.6, smoothstep(0.1, 0.25, time))
			spread = lerpf(-0.4, 0.7, smoothstep(0.1, 0.25, time))
			fold = 1.1
			bend = -0.4
		&"flurry":
			raise = 1.45 + sin(time * 31.0) * 0.35
			spread = cos(time * 31.0) * 0.8
			bend = -0.55
		&"soul_crow":
			var tear := smoothstep(0.42, 0.52, time)
			raise = lerpf(1.75, 1.3, tear)
			spread = lerpf(-0.65, 1.2, tear)
			fold = lerpf(0.8, 0.05, tear)
			bend = lerpf(0.2, -0.25, tear)
		&"claws":
			raise = 0.35
			spread = 1.45
			twist = -TAU * smoothstep(0.02, 0.40, time)
			bend = -0.12
			# The turn ends where it began, so nothing may be blended back.
			weight = 1.0 if time > 0.08 else weight
		&"pounce":
			var bite := smoothstep(0.42, 0.56, time)
			raise = lerpf(2.5, 0.9, bite)
			spread = lerpf(0.55, -0.35, bite)
			fold = lerpf(0.3, 0.9, bite)
			bend = -0.7
		&"cloud":
			raise = lerpf(0.9, 2.2, smoothstep(0.08, 0.28, time))
			spread = lerpf(-0.6, 1.1, smoothstep(0.08, 0.28, time))
			fold = 0.7
			bend = 0.15
		&"feast":
			var tear := smoothstep(0.46, 0.56, time)
			raise = lerpf(1.7, 1.2, tear) + sin(_idle_time * 40.0) * 0.03
			spread = lerpf(0.75, -0.45, tear)
			fold = lerpf(0.5, 1.2, tear)
			bend = lerpf(0.2, -0.45, tear)
		&"orb":
			var hurl := smoothstep(0.10, 0.20, time)
			raise = lerpf(2.6, 1.3, hurl)
			fold = lerpf(1.2, 0.1, hurl)
			bend = lerpf(0.28, -0.35, hurl)
		&"spark":
			raise = lerpf(1.7, -0.5, smoothstep(0.04, 0.12, time))
			spread = 0.35
			bend = -0.95
		&"thunder":
			var fall := smoothstep(0.20, 0.30, time)
			raise = lerpf(3.0, 1.0, fall)
			spread = 0.3
			bend = lerpf(0.25, -0.35, fall)
		&"bounce":
			var burst := smoothstep(0.32, 0.42, time)
			raise = lerpf(0.5, 1.6, burst) + sin(_idle_time * 60.0) * 0.03
			spread = lerpf(0.9, -0.1, burst)
			fold = lerpf(1.4, 0.0, burst)
			bend = lerpf(0.3, -0.4, burst)
		&"ride":
			# Head first, see the model for the rest of the body.
			raise = 2.85 + sin(_idle_time * 50.0) * 0.04
			spread = 0.12
		&"iai", &"guard", &"twin_cut", &"dragon":
			# See Hanz's model.
			return
		&"shade":
			var out := smoothstep(0.08, 0.17, time)
			raise = lerpf(1.0, 1.65, out)
			spread = lerpf(-0.5, 0.15, out)
			fold = lerpf(1.5, 0.05, out)
			bend = lerpf(0.2, -0.3, out)
		&"sharpen":
			raise = 1.5 + sin(time * 38.0) * 0.12
			spread = -0.55 + 0.5 * smoothstep(0.32, 0.46, time)
			fold = 0.9
		&"umbra":
			var burst := smoothstep(0.28, 0.40, time)
			raise = lerpf(1.7, -0.6, burst)
			spread = lerpf(-0.6, 0.5, burst)
			fold = lerpf(1.2, 0.1, burst)
			bend = lerpf(0.1, -0.85, burst)
	torso.rotation.x = lerpf(torso.rotation.x, bend, weight)
	torso.rotation.y = lerpf(torso.rotation.y, twist, weight)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		arms[i].rotation = arms[i].rotation.lerp(Vector3(raise, 0.0, spread * side), weight)
		forearms[i].rotation = forearms[i].rotation.lerp(Vector3(fold, 0.0, 0.0), weight)


func play_attack(heavy: bool) -> void:
	_ensure_built()
	_gesture = &""
	if _dead:
		return
	_attack_active = true
	_attack_heavy = heavy
	_attack_time = 0.0
	_attack_duration = _get_attack_duration(heavy)
	if not heavy:
		_attack_hand = -_attack_hand


## Snaps back, squashes and wobbles upright again. `strength` is 0 to 1.
func _apply_recoil() -> void:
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


func play_hit(strength := 0.5) -> void:
	_ensure_built()
	if _dead:
		return
	_recoil = clampf(strength, 0.2, 1.0)
	_recoil_time = 0.0
	_recoil_side = -_recoil_side
	_hit_timer = HIT_FLASH_DURATION
	ToonMaterial.set_flash(_toon_materials, 1.0)


func play_death() -> void:
	_ensure_built()
	if _dead:
		return
	_dead = true
	_recoil = 0.0
	_death_timer = 0.0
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
	_death_timer = 0.0
	_death_popped = false
	_attack_active = false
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


func _build_character(_root: Node3D) -> void:
	pass


func _apply_pose(_delta: float) -> void:
	pass
