class_name HorrorWolfArms
extends Node3D
## The own arms of the one who plays the wolf: pumping in a run, drawn back before a leap, thrown
## out ahead in it, and tearing down in turn at whoever lies beneath.

## The layer of the own hands, as in the game.
const HAND_LAYER := 1 << 1

var _arms: Array[Node3D] = []
var _time := 0.0
var _stride := 0.0
var _landed := 0.0
var _was_flying := false
var _strike := -1.0
var _held := 0.0
var _hand := -1.0
var _blows := 0
## [hand, which of its two blows] -> what the body does in it.
var _paths: Dictionary = {}
var _stuck := 0.0
var _skeletons: Array[Skeleton3D] = []
var _streaks := HorrorClawTrail.new()


## A strike with the next arm in turn.
func swipe(hand: float) -> void:
	_strike = 0.0
	_hand = hand
	_blows += 1


## Takes over from the body how its arms travel in each blow. Without it the hand-set strike stays.
func learn(from: HorrorCreature) -> void:
	_paths.clear()
	if from == null or not from.is_node_ready():
		return
	for hand: float in [-1.0, 1.0]:
		for count: int in [0, 2]:
			var blow := from.blow_of(hand, count)
			# The hook goes low past the view: its own arm sees the slash instead, falling at a slant.
			var low: bool = blow[0] == "punch"
			var path := from.trace(from.blow_of(hand, 0) if low else blow, hand)
			if path.is_empty():
				_paths.clear()
				return
			_paths[[hand, count / 2]] = _fit(path, hand, hand * 0.75 if low else 0.0)


## The body leans and turns with its blow, the eye does not: the path is drawn in and laid so that the claws pass
## right before the middle of the view when they land.
func _fit(path: Dictionary, hand: float, slant: float) -> Dictionary:
	var hit := roundi(HorrorCreature.TRACE * HorrorMoves.CONTACT / HorrorMoves.STRIKE)
	var landing: Vector3 = Vector3(-hand * 0.04, -0.17, -0.86) - (path.way[hit] as Vector3) * 0.42
	var from: Vector3 = path.at[hit]
	for i in path.at.size():
		var off: Vector3 = ((path.at[i] - from) * 0.55).rotated(Vector3.BACK, slant)
		var place := landing + off
		# Never so near the eye that it is all there is to see: what comes from behind comes past the side.
		var near := clampf((place.z + 0.42) / 0.3, 0.0, 1.0)
		place.z = minf(place.z, -0.3)
		place.x += hand * near * 0.3
		place.y = lerpf(place.y, minf(place.y, -0.12), near)
		path.at[i] = place
		path.way[i] = (path.way[i] as Vector3).rotated(Vector3.BACK, slant * 0.5)
	path.rake = (path.rake as Vector3).rotated(Vector3.BACK, slant)
	return path


func _path() -> Dictionary:
	return _paths.get([_hand, _blows / 2 % 2], {})


## Pitch, yaw and roll the view takes with the blow: gathered against it, then thrown after it.
func sway() -> Vector3:
	if _strike < 0.0:
		return Vector3.ZERO
	var rake: Vector3 = _path().get("rake", Vector3(-_hand, -0.4, 0.0))
	var much: float = HorrorMoves.along(SWAY, _strike)
	return Vector3(rake.y * 0.085, -rake.x * 0.07, -rake.x * 0.06) * much


## How far the body throws itself after the claws.
func lunge() -> float:
	return HorrorMoves.along(LUNGE, _strike) if _strike >= 0.0 else 0.0


## From below the view, as after a landing.
func rise() -> void:
	_landed = 1.0


## The claws have met flesh: they hang in it for an instant.
func stick() -> void:
	_stuck = 0.09


const SWAY := [[0.0, 0.0], [0.15, -0.6], [0.28, 1.0], [0.4, 0.55], [0.75, 0.0]]
const LUNGE := [[0.0, 0.0], [0.14, -0.05], [0.28, 0.14], [0.45, 0.08], [0.75, 0.0]]
const STRIKE_AT := [[0.0, Vector3(0.44, -0.38, -0.3)], [0.16, Vector3(0.62, 0.04, -0.3)], [0.26, Vector3(0.1, -0.14, -0.7)],
		[0.36, Vector3(-0.32, -0.34, -0.6)], [0.52, Vector3(-0.22, -0.44, -0.48)], [0.75, Vector3(0.42, -0.4, -0.24)]]
const STRIKE_TURN := [[0.0, Vector3(0.35, 0.3, -0.4)], [0.16, Vector3(0.95, 0.35, -1.1)], [0.26, Vector3(0.25, 0.55, -0.5)],
		[0.36, Vector3(-0.45, 0.95, 0.2)], [0.52, Vector3(-0.4, 0.8, 0.1)], [0.75, Vector3(0.3, 0.3, -0.35)]]
const MAUL_AT_LEFT := [[0.0, Vector3(0.3, -0.27, -0.22)], [0.65, Vector3(0.34, -0.32, -0.26)], [1.15, Vector3(0.3, -0.28, -0.22)],
		[1.45, Vector3(0.52, 0.06, -0.26)], [1.66, Vector3(0.62, 0.16, -0.18)], [1.86, Vector3(0.04, -0.3, -0.46)],
		[2.0, Vector3(-0.22, -0.42, -0.36)], [2.4, Vector3(0.32, -0.28, -0.24)]]
const MAUL_AT_RIGHT := [[0.0, Vector3(0.3, -0.27, -0.22)], [0.65, Vector3(0.34, -0.32, -0.26)], [1.15, Vector3(0.3, -0.28, -0.22)],
		[1.45, Vector3(0.52, 0.06, -0.26)], [1.86, Vector3(0.55, 0.04, -0.26)], [2.14, Vector3(0.62, 0.16, -0.18)],
		[2.35, Vector3(0.04, -0.3, -0.46)], [2.5, Vector3(-0.22, -0.42, -0.36)], [2.8, Vector3(0.3, -0.27, -0.22)]]
const MAUL_TURN_LEFT := [[0.0, Vector3(-0.15, 0.12, -0.5)], [1.15, Vector3(-0.2, 0.12, -0.5)], [1.45, Vector3(0.9, 0.05, -0.9)],
		[1.66, Vector3(1.15, 0.2, -1.0)], [1.86, Vector3(-0.35, 0.4, -0.3)], [2.0, Vector3(-0.75, 0.7, 0.2)], [2.4, Vector3(-0.15, 0.12, -0.5)]]
const MAUL_TURN_RIGHT := [[0.0, Vector3(-0.15, 0.12, -0.5)], [1.15, Vector3(-0.2, 0.12, -0.5)], [1.45, Vector3(0.9, 0.05, -0.9)],
		[1.86, Vector3(0.85, 0.1, -0.9)], [2.14, Vector3(1.15, 0.2, -1.0)], [2.35, Vector3(-0.35, 0.4, -0.3)],
		[2.5, Vector3(-0.75, 0.7, 0.2)], [2.8, Vector3(-0.15, 0.12, -0.5)]]


## The witch's right hand far out: where it points as seen from the eye, how far it is raised, whether it holds, and whether the long arm is out.
var reach_at := Vector3.FORWARD
var reach_out := 0.0
var reach_holds := false
var reach_broken := false
## 0..1: what the last blows have left on the hands.
var blood := 0.0
var _skins: Array[ShaderMaterial] = []


func _init(kind := HorrorRules.Kind.WOLF) -> void:
	var size: float = HorrorCreature.SIZES[kind]
	var model := (load("res://horror/models/%s_kollar.glb" % HorrorCreature.MODELS[kind]) as PackedScene).instantiate()
	for name_: String in ["arm_left", "arm_right"]:
		var elbow := Node3D.new()
		var arm := model.find_child(name_, true, false) as MeshInstance3D
		# The mesh hangs under its own little skeleton: the two travel together.
		var skeleton := arm.get_parent() as Skeleton3D
		var rig: Node = skeleton
		while rig.get_parent() != model:
			rig = rig.get_parent()
		model.remove_child(rig)
		rig.owner = null
		(rig as Node3D).scale = Vector3.ONE * size
		arm.layers = HAND_LAYER
		if kind != HorrorRules.Kind.WOLF:
			HorrorHide.dress(arm, kind)
		var skin := HorrorBlood.skin(false)
		arm.material_overlay = skin
		_skins.append(skin)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elbow.add_child(rig)
		_skeletons.append(skeleton)
		add_child(elbow)
		_arms.append(elbow)
	model.free()
	_streaks.layers = HAND_LAYER
	_streaks.make_near()
	add_child(_streaks)


## windup runs 0 to 1 before the leap (below 0: none).
func move(delta: float, speed: float, windup: float, flying: bool, mauling: bool) -> void:
	_time += delta
	blood = maxf(blood - delta * 0.02, 0.0)
	for skin in _skins:
		skin.set_shader_parameter("blood", blood)
	_held = _held + delta if mauling else 0.0
	# Over a prey the whole pair is drawn in towards the eye: the same on screen, never inside its body.
	scale = Vector3.ONE * (0.4 if mauling else 1.0)
	if _strike >= 0.0:
		_strike += delta * (0.12 if _stuck > 0.0 else 1.0)
		_stuck = maxf(_stuck - delta, 0.0)
		if _strike >= HorrorMoves.STRIKE:
			_strike = -1.0
	_stride += delta * clampf(speed * 1.5, 0.0, 14.0)
	if _was_flying and not flying:
		_landed = 1.0
	_was_flying = flying
	_landed = maxf(_landed - delta * 4.0, 0.0)
	var run := clampf(speed / 7.0, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var wave := sin(_stride + i * PI)
		# Where the elbow sits and how the forearm points, in the view.
		var at := Vector3(side * 0.42, -0.4, -0.24)
		var turn := Vector3(0.3, side * 0.3, -side * 0.35)
		at += Vector3(0.0, maxf(wave, 0.0) * 0.14 - 0.02, -wave * 0.24) * run
		turn.x += wave * 0.4 * run
		at.y += sin(_time * 2.4 + i) * 0.008
		var follow := 14.0
		var raked := Quaternion.IDENTITY
		var raking := 0.0
		if windup >= 0.0:
			at = Vector3(side * 0.56, -0.3, -0.3)
			turn = Vector3(0.95, side * 0.1, -side * 0.9)
			follow = 22.0
		if flying:
			# Both arms shoot out, claws spread, closing on what is ahead.
			at = Vector3(side * 0.52, -0.3, -0.62 + sin(_time * 40.0 + i) * 0.012)
			turn = Vector3(0.5, side * 0.34, -side * 0.9)
			follow = 30.0
		var curl := 0.3 + sin(_time * 1.4 + i * 2.0) * 0.12 + maxf(wave, 0.0) * run * 0.3
		var spread := 0.15
		if windup >= 0.0:
			curl = 0.95
		if flying:
			curl = -0.45
			spread = 1.0
		if mauling:
			var now := fmod(_held, HorrorMoves.BEAT)
			var place: Vector3 = HorrorMoves.along(MAUL_AT_LEFT if i == 0 else MAUL_AT_RIGHT, now, HorrorMoves.BEAT)
			var lie: Vector3 = HorrorMoves.along(MAUL_TURN_LEFT if i == 0 else MAUL_TURN_RIGHT, now, HorrorMoves.BEAT)
			at = Vector3(place.x * side, place.y, place.z)
			turn = Vector3(lie.x, lie.y * side, lie.z * side)
			curl = HorrorMoves.along(HorrorWolfRig.MAUL_CURL_LEFT if i == 0 else HorrorWolfRig.MAUL_CURL_RIGHT, now, HorrorMoves.BEAT)
			spread = 0.6
			follow = 30.0
		if _strike >= 0.0 and side == _hand:
			var into := smoothstep(0.0, 0.12, _strike) * (1.0 - smoothstep(0.42, 0.7, _strike))
			var place: Vector3 = HorrorMoves.along(STRIKE_AT, _strike)
			var lie: Vector3 = HorrorMoves.along(STRIKE_TURN, _strike)
			var path := _path()
			if path.is_empty():
				at = at.lerp(Vector3(place.x * side, place.y, place.z), into)
				turn = turn.lerp(Vector3(lie.x, lie.y * side, lie.z * side), into)
			else:
				var step := _strike / HorrorMoves.STRIKE * HorrorCreature.TRACE
				var low := mini(int(step), HorrorCreature.TRACE - 1)
				at = at.lerp((path.at[low] as Vector3).lerp(path.at[low + 1], step - low), into)
				var way: Vector3 = (path.way[low] as Vector3).slerp(path.way[low + 1], step - low).normalized()
				# The palm faces the way the claws rake.
				var back := -(path.rake as Vector3).slide(way)
				if back.length() > 0.05:
					raked = Basis.looking_at(way, back.normalized()).get_rotation_quaternion()
					raking = into
			curl = lerpf(curl, HorrorMoves.along(HorrorWolfRig.STRIKE_CURL, _strike), into)
			spread = lerpf(spread, 1.0, into)
			follow = 90.0 if raking > 0.0 else 45.0
		if i == 1 and reach_out > 0.0:
			curl = 0.9 if reach_holds else -0.3
			spread = 1.0
		HorrorMoves.fingers(_skeletons[i], "", curl, spread, _time + i)
		at.y -= _landed * 0.16
		turn.x -= _landed * 0.5
		var blend := 1.0 - exp(-follow * delta)
		_arms[i].position = _arms[i].position.lerp(at, blend)
		_arms[i].quaternion = _arms[i].quaternion.normalized().slerp(Quaternion.from_euler(turn).slerp(raked, raking), blend)
		if i == 1:
			_stretch()
	var tearing := _strike > HorrorMoves.CONTACT - 0.1 and _strike < HorrorMoves.CONTACT + 0.16 and is_visible_in_tree()
	_streaks.follow(delta, HorrorClawTrail.tips(_skeletons[0 if _hand < 0.0 else 1], "") if tearing else PackedVector3Array())


## Turns the right arm to `reach_at`; its hand is gone from it while the long arm grows out of the wrist.
func _stretch() -> void:
	var skeleton := _skeletons[1]
	var hand := skeleton.find_bone("hand")
	# The wolf's arms have no such joint, and no long arm either.
	if hand < 0:
		return
	if reach_out > 0.0:
		_arms[1].position = _arms[1].position.lerp(Vector3(0.34, -0.3, -0.24), reach_out)
		var way := reach_at - _arms[1].position
		if way.length() > 0.1 and absf(way.normalized().y) < 0.99:
			_arms[1].basis = _arms[1].basis.orthonormalized().slerp(Basis.looking_at(way), reach_out)
	skeleton.set_bone_pose_scale(hand, Vector3.ONE * (0.001 if reach_broken and reach_out > 0.0 else 1.0))


## Where the long arm grows out of the right one.
func wrist() -> Vector3:
	var skeleton := _skeletons[1]
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand")).origin
