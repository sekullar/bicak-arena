class_name HorrorCreature
extends Node3D
## What others see of a survivor or the wolf: a skinned model whose bones are moved by code.
## Its own origin is where the feet are. The game sets the position, the surface under the feet
## (floor, wall or ceiling) and the way it heads; the animation happens in the nodes below.

## Seconds the wolf gathers itself before it leaves the ground, and seconds it flies.
const WINDUP := 0.42
const FLIGHT := 0.45
## Seconds in which a body falls dead.
const DYING := 2.2
## The landing that soaks the leap up.
const LAND := 0.55
## The whole of it.
## Seconds to roll over on the floor.
const ROLL := 0.5
## Steps a blow is taken down in, and where the eyes are in its own space.
const TRACE := 30
const TRACE_EYE := Vector3(0.0, 1.62, -0.3)
const LEAP := WINDUP + FLIGHT + LAND
## Mixamo's clips are not ours to publish: the folder is ignored by git, and without it the older
## movements stand in.
const MIXAMO := "res://horror/models/mixamo/%s_mixamo.glb"
## The half of the tearing scene that belongs to this body.
const TAKEDOWN := "res://horror/models/mixamo/%s_takedown.glb"
## A survivor has more parts to play: held up by the witch, held by the mimic, and the mimic itself in this body.
const PREY_SCENES := ["res://horror/models/mixamo/kacan_lifted.glb", "res://horror/models/mixamo/kacan_embraced.glb",
	"res://horror/models/mixamo/kacan_embrace.glb"]
## Further blows with the claws.
const MORE_BLOWS := "res://horror/models/mixamo/%s_blows.glb"
## Seconds into those clips where the blow starts, lands and is over. Left paw, then right.
const BLOWS := {-1.0: ["swipe", 0.67, 1.3, 1.85], 1.0: ["punch", 0.07, 0.33, 0.83]}
## The werewolf's own, one after the other, when the second file is there: down over the head, across, across from the
## other side, and a short hook. The stretch up to the contact runs about as fast as it was played.
const COMBO := {-1.0: [["swipe", 0.97, 1.31, 1.85], ["slash_left", 0.75, 1.04, 1.6]],
	1.0: [["slash", 0.75, 1.04, 1.6], ["punch", 0.07, 0.31, 0.83]]}
## Seconds a survivor reels from a blow, and how much of the clip that takes.
const HURT := 0.7
const HURT_PART := 0.62
## Seconds a roar lasts.
const CRY := 2.6

var wolf := false
## Which hunter it is; only looked at when `wolf` is set.
var kind := HorrorRules.Kind.WOLF
## Set every frame by the game.
var speed := 0.0
var crouched := false
var prone := false
## Survivor held by the wolf: kicks and flails.
var struggling := false
## Wolf on its prey, or reeling from a knife.
var mauling := false
## Head thrown back, jaws wide, over the prey.
var roaring := false
## Seen from a hand's breadth: the head keeps still enough to be looked in the face.
var steady := false
var stunned := false
## Up of the surface under the feet, and the way the body heads along it.
var surface := Vector3.UP
var heading := Vector3.FORWARD
## 1 at the moment it crashes into its prey, gone soon after.
var slam := 0.0
## Where the head turns to, in the world; INF for nowhere.
var look := Vector3.INF
## Seconds into a claw strike; negative when there is none.
var swipe := -1.0
## Which arm strikes: -1 left, 1 right.
var swipe_hand := 1.0
## How many blows it has dealt: they take turns.
var blows := 0
## The blow has met something: the arm hangs there for an instant.
var stuck := 0.0
## Seconds into the round of tearing, shared by hunter and prey; negative for none.
var beat := -1.0
## Seconds into the scene of a wolf tearing at its prey, for both of them; negative outside of it.
var scene := -1.0
## Which clip it plays in it.
var scene_clip := ""
## Lies where it fell for good.
var dead := false
## Seconds into a swing of the survivor's knife; negative without one. And whether the torch burns.
var slash := -1.0
var lit := false
var _lens: StandardMaterial3D
## Bones whose part has been torn off.
var torn: Array[String] = []
## Seconds since a claw struck it; negative when none did lately.
var hurt := -1.0
## Which way a blow bends it: the next one is another.
var hurt_kind := "hit"
## Seconds into a roar over the fallen or a howl; negative without one. Moving breaks it off.
var cry := -1.0
## Seconds since a pounce began; negative when there is none.
var pounce := -1.0
## The witch's long arm: where it points in the world, how far it is raised (0..1), whether it holds somebody,
## and whether it has broken out of its own length (HorrorLongArm).
var reach_at := Vector3.INF
var reach_out := 0.0
var reach_holds := false
var reach_broken := false
## Metres the body still is below the floor it comes out of.
var sunk := 0.0
## 0..1: how bloody the body is, or the hands of a hunter.
var blood := 0.0
## By which hunters make out their prey; clear for none.
var glow := Color(0, 0, 0, 0)

const MODELS := ["kurt", "cadi", "taklitci"]
const SIZES := [2.1, 2.05, 1.85]
const EYE_COLOURS := [Color(1.0, 0.55, 0.08), Color(0.8, 0.86, 0.62), Color(1.0, 0.12, 0.06)]
## The witch's are clouded over: a dim shine, so that the eye itself stays to be seen.
const EYE_POWERS := [1.0, 0.22, 1.0]

var _skins: Array[ShaderMaterial] = []
var _meshes: Array[MeshInstance3D] = []
var _model: Node3D
var _skeleton: Skeleton3D
var _frame := Node3D.new()
var _pivot := Node3D.new()
var _phase := 0.0
var _low := 0.0
var _flat := 0.0
## 1 on the back, 0 on the belly, while it rolls over on the floor.
var _roll := 0.0
var _drag := 0.0
var _time := 0.0
var _turning := Quaternion.IDENTITY
var _rig: HorrorWolfRig
var _clips: HorrorClips
var _ruled := 0.0
var _fallen := 0.0
var _air := 0.0
var _eyes: Array[StandardMaterial3D] = []
var _tilt := 0.0
var _streaks: HorrorClawTrail


func _init(is_wolf := false, which := HorrorRules.Kind.WOLF) -> void:
	wolf = is_wolf
	kind = which
	scene_clip = "maul" if wolf else "mauled"


func _ready() -> void:
	var named: String = MODELS[kind] if wolf else "kacan"
	var path := "res://horror/models/%s.glb" % named
	_model = (load(path) as PackedScene).instantiate()
	# Both come about one unit tall, centred, looking towards +z.
	var size: float = SIZES[kind] if wolf else 1.75
	_model.scale = Vector3.ONE * size
	_model.position.y = size * 0.5
	var turned := Node3D.new()
	turned.rotation.y = PI
	turned.add_child(_model)
	_pivot.add_child(turned)
	_frame.add_child(_pivot)
	add_child(_frame)
	var found := _model.find_children("*", "Skeleton3D", true, false)
	_skeleton = found[0] if not found.is_empty() else null
	if wolf:
		_rig = HorrorWolfRig.new(_skeleton, _frame) if kind == HorrorRules.Kind.WOLF else HorrorFiendRig.new(_skeleton, _frame)
		_light_eyes()
	_dress()
	if _skeleton != null:
		var paths := ["res://horror/models/%s_anim.glb" % named] if not _fiend() else []
		var better := MIXAMO % named
		if ResourceLoader.exists(better):
			paths.append(better)
		for more: String in [TAKEDOWN % named, MORE_BLOWS % named] + ([] if wolf else PREY_SCENES):
			if ResourceLoader.exists(more):
				paths.append(more)
		_clips = HorrorClips.new(_skeleton, paths, size)
		if not wolf:
			_fill_hands()


## The knife in the right hand, the torch in the left: the same as in the own view.
func _fill_hands() -> void:
	var model := (load("res://horror/models/hand.glb") as PackedScene).instantiate()
	var knife := BoneAttachment3D.new()
	knife.bone_name = "hand_R"
	_skeleton.add_child(knife)
	for part: String in ["fish_knife_blade", "fish_knife_handle"]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = (model.find_child(part, true, false) as MeshInstance3D).mesh
		# Along the bone's -Z, which is ahead when the arm hangs.
		mesh.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3.ONE * 0.062), Vector3(0.0, 0.055, -0.01))
		knife.add_child(mesh)
	model.free()
	var torch := BoneAttachment3D.new()
	torch.bone_name = "hand_L"
	_skeleton.add_child(torch)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.03, 0.035)
	black.metallic = 0.6
	black.roughness = 0.45
	_lens = StandardMaterial3D.new()
	_lens.albedo_color = Color(0.7, 0.68, 0.6)
	_lens.emission_enabled = true
	_lens.emission = Color(1.0, 0.93, 0.8)
	for part: Array in [[0.013, 0.013, 0.11, 0.05, black], [0.022, 0.014, 0.03, 0.118, black], [0.019, 0.019, 0.004, 0.134, _lens]]:
		var mesh := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = part[0]
		tube.bottom_radius = part[1]
		tube.height = part[2]
		tube.radial_segments = 12
		tube.material = part[4]
		mesh.mesh = tube
		mesh.position = Vector3(0.0, part[3], 0.0)
		torch.add_child(mesh)


## The torch held out ahead, and the knife drawn across when it is swung.
func _hold(delta: float) -> void:
	if _lens != null:
		_lens.emission_energy_multiplier = 5.0 if lit else 0.0
	if slash >= 0.0:
		slash += delta
		if slash > 0.45:
			slash = -1.0
	if prone or dead or struggling or _in_scene():
		return
	if lit:
		_aim("upper_arm_L", "forearm_L", Vector3(0.32, -0.9, 0.3).normalized(), 0.8)
		_aim("forearm_L", "hand_L", Vector3(-0.12, 0.02, 1.0).normalized(), 0.92)
	if slash >= 0.0:
		var into := smoothstep(0.0, 0.08, slash) * (1.0 - smoothstep(0.32, 0.45, slash))
		var over := smoothstep(0.1, 0.26, slash)
		_aim("upper_arm_R", "forearm_R", Vector3(-0.75, 0.45, 0.35).lerp(Vector3(0.15, -0.35, 0.95), over).normalized(), into)
		_aim("forearm_R", "hand_R", Vector3(-0.4, 0.85, 0.35).lerp(Vector3(0.75, -0.25, 0.6), over).normalized(), into)


## The eyes burn: the first thing seen of it in the dark.
func _light_eyes() -> void:
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var made := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if made == null or not made.resource_name.begins_with("eye_in"):
				continue
			var burning := made.duplicate() as StandardMaterial3D
			burning.emission_enabled = true
			burning.emission = Color(1.0, 0.55, 0.08)
			burning.emission_texture = made.albedo_texture
			burning.emission_energy_multiplier = 3.0
			mesh.set_surface_override_material(i, burning)
			_eyes.append(burning)


func _fiend() -> bool:
	return wolf and kind != HorrorRules.Kind.WOLF


## A second skin for blood, burning eyes and the glow. The wolf's fur takes none: its cards are too many.
func _dress() -> void:
	if wolf and not _fiend():
		return
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		HorrorHide.dress(mesh, kind if _fiend() else HorrorHide.SURVIVOR)
		var skin := HorrorBlood.skin(_fiend())
		if _fiend():
			skin.set_shader_parameter("eye_colour", EYE_COLOURS[kind])
			skin.set_shader_parameter("eye_power", EYE_POWERS[kind])
			mesh.material_overlay = skin
		_skins.append(skin)
		_meshes.append(mesh)


func _show_skin() -> void:
	for i in _skins.size():
		var skin := _skins[i]
		if not wolf:
			# Nothing to show: not drawn at all.
			_meshes[i].material_overlay = skin if blood > 0.01 or glow.a > 0.0 else null
			skin.set_shader_parameter("glow", glow)
		else:
			skin.set_shader_parameter("eye_power", EYE_POWERS[kind] * 2.4 if pounce >= 0.0 and pounce < WINDUP + FLIGHT or reach_out > 0.0 else EYE_POWERS[kind] * (0.8 + 0.2 * sin(_time * 7.0) * sin(_time * 3.1)))
		skin.set_shader_parameter("blood", blood)


func clips_rule() -> float:
	return _ruled


func has_skeleton() -> bool:
	return _skeleton != null


## Something that turns with the body.
func carry(what: Node3D) -> void:
	_frame.add_child(what)


## Where a bone's joint is in the world, and how far the bone has turned from how the model was made.
func joint(bone: String) -> Transform3D:
	var index := _skeleton.find_bone(bone)
	var pose := _skeleton.get_bone_global_pose(index)
	var turned_by := pose.basis.orthonormalized() * _skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse()
	return Transform3D((_skeleton.global_transform.basis.orthonormalized() * turned_by).orthonormalized(),
			_skeleton.global_transform * pose.origin)


## Where the muzzle is in the world; on a body without one, borrowed by the mimic, where the face is.
func head_point() -> Vector3:
	if _rig == null:
		var skull := joint("head")
		return skull.origin + skull.basis * Vector3(0.0, 0.07, 0.12)
	return _rig.head_point()


## From the back onto the belly, the head staying where it is: `way` is where the head lies.
func turn_over(way: Vector3) -> void:
	heading = way
	snap()
	_flat = 1.0
	_roll = 1.0
	if _clips != null:
		_clips.begin("")
	# Posed at once: turned but still in the old pose, it would be seen the wrong way round for a frame.
	scene = -1.0
	struggling = false
	prone = true
	_process(0.0)


## The next blow, from the other hand than the last.
func strike() -> void:
	swipe = 0.0
	swipe_hand = -swipe_hand
	blows += 1


func blow_of(hand: float, count: int) -> Array:
	var side := -1.0 if hand < 0.0 else 1.0
	if kind == HorrorRules.Kind.WOLF and _clips.has("slash") and _clips.has("slash_left"):
		return COMBO[side][count / 2 % 2]
	return BLOWS[side]


## How the arm travels in a blow, for the own arms before the camera: from the start to the end of the strike
## the place of the elbow and the way the forearm points, as seen from its eyes, and which way the claws rake.
func trace(blow: Array, hand: float) -> Dictionary:
	if _clips == null or not _clips.has(blow[0]):
		return {}
	var suffix := "_L" if hand < 0.0 else "_R"
	var places: Array[Vector3] = []
	var ways: Array[Vector3] = []
	var hands: Array[Vector3] = []
	var length := _clips.length(blow[0])
	var back := global_transform.affine_inverse()
	_clips.begin(blow[0])
	for i in TRACE + 1:
		var now := HorrorMoves.STRIKE * i / TRACE
		var at: float = remap(now, 0.0, HorrorMoves.CONTACT, blow[1], blow[2]) if now < HorrorMoves.CONTACT \
				else remap(now, HorrorMoves.CONTACT, HorrorMoves.STRIKE, blow[2], blow[3])
		_clips.apply({blow[0]: 1.0}, 0.0, {blow[0]: at / length}, 10.0)
		_skeleton.force_update_all_bone_transforms()
		var elbow := back * joint("forearm" + suffix).origin
		var wrist := back * joint("hand" + suffix).origin
		places.append(elbow - TRACE_EYE)
		ways.append((wrist - elbow).normalized())
		hands.append(wrist)
	var hit := roundi(TRACE * HorrorMoves.CONTACT / HorrorMoves.STRIKE)
	return {"at": places, "way": ways, "rake": (hands[hit + 2] - hands[hit - 2]).normalized()}


func has_scene(clip := scene_clip) -> bool:
	return _clips != null and _clips.has(clip)


func _in_scene() -> bool:
	return scene >= 0.0 and has_scene()


## Into the scene at once, without easing: for a body that was not seen before.
func take_scene() -> void:
	_clips.begin(scene_clip)


## Knife and torch fall out of the hands, or are back in them.
func empty_hands(empty := true) -> void:
	for held in _skeleton.find_children("*", "BoneAttachment3D", false, false):
		(held as Node3D).visible = not empty


static var _headless: Dictionary = {}


## Takes off all that hangs on head and neck: the own body, seen from where its eyes would be. Shrinking the bone
## would leave the collar behind, drawn out into sheets before the eyes.
func behead() -> void:
	var gone: Array[int] = []
	for bone: String in ["head", "neck", "jaw"]:
		gone.append(_skeleton.find_bone(bone))
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or part.skin == null:
			continue
		if not _headless.has(part.mesh):
			_headless[part.mesh] = _without(part.mesh, part.skin, gone)
		part.mesh = _headless[part.mesh]


func _without(from: Mesh, skin: Skin, gone: Array[int]) -> Mesh:
	var binds: Dictionary = {}
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = _skeleton.find_bone(skin.get_bind_name(i))
		if bone in gone:
			binds[i] = true
	var made := ArrayMesh.new()
	for surface in from.get_surface_count():
		var arrays := from.surface_get_arrays(surface)
		var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / maxi(count, 1)
		var cut := PackedByteArray()
		cut.resize(count)
		for i in bones.size():
			if weights[i] > 0.08 and binds.has(bones[i]):
				cut[i / each] = 1
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if cut[index[i]] + cut[index[i + 1]] + cut[index[i + 2]] == 0:
				kept.append(index[i])
				kept.append(index[i + 1])
				kept.append(index[i + 2])
		if kept.is_empty():
			# The surfaces keep their numbers, and with them their materials.
			kept = PackedInt32Array([0, 0, 0])
		arrays[Mesh.ARRAY_INDEX] = kept
		var custom: bool = arrays[Mesh.ARRAY_CUSTOM0] != null
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
				HorrorHide.flags(each == 8) if custom else (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0))
		made.surface_set_material(surface, from.surface_get_material(surface))
	return made


## Takes the surface and heading at once, without easing into them.
func snap() -> void:
	_turning = _wanted_turn()
	_frame.basis = Basis(_turning)


func _wanted_turn() -> Quaternion:
	var up := surface.normalized()
	var ahead := heading - up * heading.dot(up)
	if ahead.length() < 0.05:
		ahead = Vector3.UP - up * up.y
	if ahead.length() < 0.05:
		ahead = Vector3.FORWARD - up * Vector3.FORWARD.dot(up)
	ahead = ahead.normalized()
	return Basis(ahead.cross(up), up, -ahead).orthonormalized().get_rotation_quaternion()


func _process(delta: float) -> void:
	if _skeleton == null or not is_visible_in_tree():
		return
	_time += delta
	_turning = _turning.slerp(_wanted_turn(), 1.0 - exp(-13.0 * delta))
	_low = lerpf(_low, 1.0 if crouched else 0.0, 1.0 - exp(-10.0 * delta))
	_flat = lerpf(_flat, 1.0 if prone else 0.0, 1.0 - exp(-9.0 * delta))
	if pounce >= 0.0:
		pounce += delta
		if pounce > WINDUP + FLIGHT + LAND or mauling:
			pounce = -1.0
	_leap_frame(delta)
	if swipe >= 0.0:
		swipe += delta * (0.12 if stuck > 0.0 else 1.0)
		stuck = maxf(stuck - delta, 0.0)
		if swipe > HorrorMoves.STRIKE:
			swipe = -1.0
	# The eyes flare while it gathers: the warning of what comes.
	for eye in _eyes:
		eye.emission_energy_multiplier = 9.0 if pounce >= 0.0 and pounce < WINDUP + FLIGHT else 3.0
	var breath := sin(_time * 1.8)
	if hurt >= 0.0:
		hurt += delta
		if hurt > HURT:
			hurt = -1.0
	# Who dies lying does not get up for it.
	if dead and _fallen == 0.0 and _flat > 0.4:
		_fallen = DYING
	_fallen = _fallen + delta if dead else 0.0
	if cry >= 0.0:
		cry += delta
		if cry > CRY or speed > 1.2 or pounce >= 0.0 or swipe >= 0.0 or mauling or stunned or surface.y < 0.9:
			cry = -1.0
	if wolf:
		_rig.pose(self, delta)
		_wolf_clips(delta)
	else:
		var stride := clampf(speed / 3.0, 0.0, 1.0)
		_phase = fmod(_phase + delta * speed * 2.3, TAU)
		_skeleton.reset_bone_poses()
		_move_person(stride, breath)
		_person_clips(delta)
		_hold(delta)
	if kind == HorrorRules.Kind.WOLF and wolf and not mauling:
		# The face stays on the prey while the shoulders go down.
		var bare := 0.0
		if swipe >= 0.0:
			bare = smoothstep(0.0, 0.1, swipe) * (1.0 - smoothstep(0.5, HorrorMoves.STRIKE, swipe))
		if bare > 0.0:
			_aim("neck", "head", Vector3(0.0, 0.42, 0.9).normalized(), bare * 0.75)
	if _fiend():
		(_rig as HorrorFiendRig).stretch(reach_at, reach_out if reach_at.is_finite() else 0.0, reach_broken)
	_show_skin()
	if wolf:
		_drag_claws(delta)
	# Torn off: the bone shrunk to nothing takes its flesh with it.
	for bone in torn:
		_skeleton.set_bone_pose_scale(_skeleton.find_bone(bone), Vector3.ONE * 0.001)


## The claws leave streaks in the air while they tear through it.
func _drag_claws(delta: float) -> void:
	if _streaks == null:
		_streaks = HorrorClawTrail.new()
		add_child(_streaks)
	var tearing := swipe > HorrorMoves.CONTACT - 0.12 and swipe < HorrorMoves.CONTACT + 0.16
	_streaks.follow(delta, HorrorClawTrail.tips(_skeleton, "_L" if swipe_hand < 0.0 else "_R") if tearing else PackedVector3Array())


func _person_clips(delta: float) -> void:
	var wanted := {}
	var once := {}
	if dead:
		wanted["death"] = 1.0
		once["death"] = _fallen / DYING
	elif _in_scene():
		wanted[scene_clip] = 1.0
		once[scene_clip] = scene / _clips.length(scene_clip)
	elif not struggling and not prone:
		var reel := 0.0
		if hurt >= 0.0:
			var kind := hurt_kind if _clips.has(hurt_kind) else "hit"
			# Running legs keep running: only the body gives way.
			reel = lerpf(1.0, 0.45, smoothstep(1.0, 4.0, speed)) * (1.0 - smoothstep(HURT - 0.2, HURT, hurt))
			wanted[kind] = reel
			once[kind] = hurt / HURT * HURT_PART
		if crouched:
			var going := smoothstep(0.15, 0.8, speed)
			wanted["crouch_walk"] = going
			wanted["crouch_idle"] = 1.0 - going
		else:
			var going := smoothstep(0.15, 0.9, speed)
			var jog := smoothstep(1.5, 2.6, speed)
			var sprint := smoothstep(4.0, 5.5, speed)
			wanted["idle"] = 1.0 - going
			wanted["walk"] = going * (1.0 - jog)
			wanted["jog"] = going * jog * (1.0 - sprint)
			wanted["sprint"] = going * sprint
			if _clips.has("look"):
				# Standing about, it looks over its shoulder.
				var still := 1.0 - going
				var glance := smoothstep(0.3, 0.6, sin(_time * 0.45))
				wanted["idle"] = still * (1.0 - glance)
				wanted["look"] = still * glance
		for name_: String in ["idle", "look", "walk", "jog", "sprint", "crouch_walk", "crouch_idle"]:
			if wanted.has(name_):
				wanted[name_] *= 1.0 - reel
	_ruled = _clips.apply(wanted, speed, once, delta)
	# The clips stand, crouch and fall by themselves: the code's own leaning gives way to them.
	if not struggling:
		_pivot.rotation.x *= 1.0 - _ruled
		_pivot.position *= 1.0 - _ruled


## The paws and the leap come from the clips, and with Mixamo's set standing and striking too;
## tearing stays with the code.
func _wolf_clips(delta: float) -> void:
	var wanted := {}
	var once := {}
	var free := not mauling and not roaring and not stunned and slam < 0.05
	var full := _clips.has("swipe")
	if _in_scene():
		wanted[scene_clip] = 1.0
		once[scene_clip] = scene / _clips.length(scene_clip)
	elif _fiend() and (surface.y < 0.5 or reach_out > 0.0):
		# On walls and with the arm drawn out the pose of the code is the whole of it.
		pass
	elif free and swipe >= 0.0:
		if full:
			var blow := blow_of(swipe_hand, blows)
			var at: float = remap(swipe, 0.0, HorrorMoves.CONTACT, blow[1], blow[2]) if swipe < HorrorMoves.CONTACT \
					else remap(swipe, HorrorMoves.CONTACT, HorrorMoves.STRIKE, blow[2], blow[3])
			wanted[blow[0]] = 1.0
			once[blow[0]] = at / _clips.length(blow[0])
	elif pounce >= 0.0 and pounce < LEAP - 0.2:
		# The leap is set by hand, paw by paw: Mixamo's flies upright, like a man off a wall.
		pass
	elif free and cry >= 0.0:
		# For the wolf the pose of the code: Mixamo's roar tucks its head under.
		if _fiend() and full:
			wanted["roar"] = 1.0
			once["roar"] = cry / CRY
	elif free:
		var going := smoothstep(0.4, 1.2, speed)
		var run := smoothstep(2.8, 4.4, speed)
		# The witch glides.
		if kind != HorrorRules.Kind.WITCH:
			wanted["walk"] = going * (1.0 - run)
			wanted["run" if full else "gallop"] = going * run
		if full:
			wanted["idle"] = 1.0 - going
	_ruled = _clips.apply(wanted, speed, once, delta)
	if _ruled > 0.01 and not _in_scene():
		# The head still seeks its prey, and keeps upright on walls, over whatever the clip does.
		_rig._watch(self, delta)


## Turns `bone` so that the joint of `child` lies towards `way`.
func _aim(bone: String, child: String, way: Vector3, weight: float) -> void:
	var index := _skeleton.find_bone(bone)
	var pose := _skeleton.get_bone_global_pose(index)
	var now := (_skeleton.get_bone_global_pose(_skeleton.find_bone(child)).origin - pose.origin).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, way), weight)
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(index)).basis.orthonormalized()
	var basis := above.inverse() * (Basis(turn) * pose.basis.orthonormalized())
	_skeleton.set_bone_pose_rotation(index, basis.orthonormalized().get_rotation_quaternion())


## The whole beast rises along an arc in a leap, nose up going and nose down coming.
func _leap_frame(delta: float) -> void:
	var height := 0.0
	var tilt := 0.0
	if _fiend() and pounce >= WINDUP and pounce < WINDUP + FLIGHT:
		var t := (pounce - WINDUP) / FLIGHT
		# Off the floor it has the room to rise; from a wall or a ceiling it only tips.
		height = sin(t * PI) * 0.28 * maxf(surface.y, 0.0)
		tilt = cos(t * PI) * 0.5 * sin(minf(t * 4.0, 1.0) * PI / 2)
	_air = lerpf(_air, height, 1.0 - exp(-30.0 * delta))
	_tilt = lerpf(_tilt, tilt, 1.0 - exp(-20.0 * delta))
	var upright := Basis(_turning)
	# A clip of a leap pitches the body by itself.
	var tipped := upright * Basis(Vector3.RIGHT, _tilt * (1.0 - _ruled))
	# Tipped about its middle, not about its feet.
	var middle := Vector3(0.0, 0.9, 0.0)
	_frame.transform = Transform3D(tipped, upright * middle - tipped * middle + upright.y * (_air - sunk))


func _move_person(stride: float, breath: float) -> void:
	if _in_scene():
		_pivot.transform = Transform3D.IDENTITY
		return
	var swing := sin(_phase) * 0.6 * stride
	var kick := 1.0 if struggling else 0.0
	for side: String in ["L", "R"]:
		var sign_ := 1.0 if side == "L" else -1.0
		var step := swing * sign_
		var lift := maxf(cos(_phase) * sign_, 0.0) * stride
		var thrash := sin(_time * 13.0 + sign_ * 1.7) * kick
		_turn("thigh_" + side, -step - _low * 1.0 + thrash * 0.5)
		_turn("shin_" + side, lift * 1.1 + _low * 1.7 + maxf(thrash, 0.0) * 1.1)
		_turn("foot_" + side, -_low * 0.6)
		# The model came with its arms held out: let them hang.
		_turn("upper_arm_" + side, step * 0.7 - _flat * (2.4 + swing * 0.4 * sign_) + thrash * 0.8, 0.0, -0.32 * sign_)
		_turn("forearm_" + side, -0.2 - stride * 0.4 - _low * 0.4 - kick * (0.8 + 0.6 * sin(_time * 17.0 + sign_)))
	if struggling:
		_fight(maxf(beat, 0.0))
		return
	_pivot.position.z = 0.0
	if _flat > 0.5:
		_crawl(clampf(speed / 0.5, 0.0, 1.0))
	_turn("spine", stride * 0.08 + _low * 0.45 + breath * 0.015 + sin(_time * 9.0) * 0.12 * kick)
	_turn("neck", -_low * 0.3 - _flat * 0.6, sin(_time * 7.0) * 0.4 * kick)
	# Prone: the whole figure tips forward onto the floor.
	# All three set: rolling over leaves the others behind.
	_pivot.rotation = Vector3(-_flat * PI * 0.495, 0.0, 0.0)
	_pivot.position.x = 0.0
	_pivot.position.y = _flat * 0.12 - _low * 0.38 * (1.0 - _flat) + absf(sin(_phase)) * 0.03 * stride
	if _roll > 0.0:
		_roll = maxf(_roll - get_process_delta_time() / ROLL, 0.0)
		var axis := Vector3(0.0, 0.2, 0.0)
		var over := Transform3D(Basis(Vector3.BACK, PI * smoothstep(0.0, 1.0, _roll)), axis) * Transform3D(Basis.IDENTITY, -axis)
		_pivot.transform = over * _pivot.transform


## Wounded on the belly: one arm after the other reaches out and drags the body after it, one leg helps, the
## other is only pulled along.
func _crawl(stride: float) -> void:
	_drag = fmod(_drag + get_process_delta_time() * speed * 4.2, TAU)
	for side: String in ["L", "R"]:
		var sign_ := 1.0 if side == "L" else -1.0
		var reach := sin(_drag) * sign_ * stride
		_turn("upper_arm_" + side, -2.35 - reach * 0.55, sign_ * 0.25 * maxf(-reach, 0.0), -0.32 * sign_)
		_turn("forearm_" + side, -0.35 - maxf(-reach, 0.0) * 1.1)
	_turn("thigh_L", -maxf(sin(_drag), 0.0) * 0.7 * stride, 0.0, 0.25 * stride)
	_turn("shin_L", maxf(sin(_drag), 0.0) * 1.2 * stride)
	_turn("thigh_R", 0.0, 0.0, 0.05 * sin(_drag))
	_turn("shin_R", 0.08)


## Flat on the back under the wolf: holding its jaws off, shielding the face, kicking.
func _fight(at: float) -> void:
	var bite := smoothstep(0.45, 0.65, at) * (1.0 - smoothstep(1.15, 1.35, at))
	var left := smoothstep(1.75, 2.0, at) * (1.0 - smoothstep(2.15, 2.3, at))
	var right := smoothstep(2.25, 2.5, at) * (1.0 - smoothstep(2.65, 2.85, at))
	var jerk := sin(_time * 38.0) * (bite * 0.05 + (left + right) * 0.09)
	for side: String in ["L", "R"]:
		var sign_ := 1.0 if side == "L" else -1.0
		var shield := left if side == "L" else right
		var shove := sin(_time * 9.0 + sign_) * 0.14
		# Both arms push against the throat above; a slash throws one across the face.
		_turn("upper_arm_" + side, -1.45 - bite * 0.2 + shove - shield * 0.8, sign_ * shield * 0.7, -0.15 * sign_)
		_turn("forearm_" + side, -0.45 - shield * 1.1 + bite * 0.25 - shove)
		var kick := maxf(sin(_time * 8.0 + (0.0 if side == "L" else PI)), 0.0) * (0.35 + bite * 0.8)
		_turn("thigh_" + side, -0.25 - kick * 0.7, 0.0, -0.12 * sign_)
		_turn("shin_" + side, 0.45 + kick * 1.1)
		_turn("foot_" + side, -0.2)
	_turn("spine", -0.1 - bite * 0.18 + jerk)
	_turn("neck", -bite * 0.25, (right - left) * 0.9 + sin(_time * 11.0) * 0.25 * bite)
	_pivot.rotation.x = PI * 0.47
	_pivot.position = Vector3(jerk * 0.6, 0.2 + absf(jerk), 0.0)


## Turns a bone away from its rest, around axes of the whole skeleton: `pitch` around the
## sideways one (positive tips the top forward), `yaw` around the upright one, `roll` around the one ahead.
func _turn(bone: String, pitch: float, yaw := 0.0, roll := 0.0) -> void:
	var index := _skeleton.find_bone(bone)
	if index < 0:
		return
	var rest := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	var whole := _skeleton.get_bone_global_rest(index).basis.get_rotation_quaternion()
	var turn := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, roll)
	_skeleton.set_bone_pose_rotation(index, rest * (whole.inverse() * turn * whole))
