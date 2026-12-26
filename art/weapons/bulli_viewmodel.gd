extends ViewmodelBase
## Bulli first-person viewmodel: heavy ox fists gripping massive two-handed axe-hammer.

const QUICK_IMPACT := 0.18
const QUICK_DURATION := 0.70
const HEAVY_IMPACT := 0.42
const HEAVY_DURATION := 1.35

const AXE_TURN := 58.0
## Low right, leaving the crosshair free.
const REST_POS := Vector3(0.25, -0.50, -0.48)
const REST_ROT := Vector3(-0.20, -0.12, -0.50)
const AXE_SCALE := 0.80
const FIST_SCALE := 1.45
const SHAFT_RADIUS := 0.039
## Where the fists hold the shaft.
const LEFT_GRIP := -0.15
const RIGHT_GRIP := 0.14

var _weapon_assembly: Node3D
var _axe: Node3D
var _left_fist: ViewHand
var _right_fist: ViewHand
var _left_arm: Arm
var _right_arm: Arm


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_equip_duration() -> float:
	return 0.75


func _get_heft() -> float:
	return 1.0


func _get_inspect_duration() -> float:
	return 5.5


## Moments of the inspection: the left hand lets go and the head sinks to the ground, he heaves it up with one arm
## until it tips over, catches it with both, weighs it, throws it on the shoulder and takes it up again.
const LETS_GO := 0.16
const THUD := 0.58
const HEAVE := Vector2(0.88, 1.72)
const CATCH := 2.34
const WEIGHED: Array[float] = [2.98, 3.30]
const THROWN := 3.76
const SHOULDERED := 4.04
const TAKEN := 5.02


func _shoulder(side: float) -> Vector3:
	return Vector3(0.48 * side, -0.44, 0.22)


## The right hand of the inspection carries the whole axe.
func _inspect_hand(time: float) -> Transform3D:
	var pose := HandAct.hand([
		[0.0, Vector3(0.30, -0.40, -0.46), Vector3(0.0, 6.0, 80.0), HOLD],
		# The head goes down like a stone and tears the arm with it.
		[0.34, Vector3(0.33, -0.42, -0.50), Vector3(0.0, -8.0, 80.0)],
		[THUD, Vector3(0.35, -0.54, -0.56), Vector3(-8.0, -38.0, 72.0)],
		[0.67, Vector3(0.35, -0.51, -0.54), Vector3(-4.0, -31.0, 72.0)],
		[HEAVE.x, Vector3(0.37, -0.54, -0.50), Vector3(-10.0, -37.0, 74.0), HOLD],
		# Slowly up, first the shoulder, then the elbow, the wrist last.
		[1.32, Vector3(0.38, -0.40, -0.56), Vector3(-6.0, -30.0, 78.0)],
		[HEAVE.y, Vector3(0.35, -0.27, -0.54), Vector3(2.0, 6.0, 84.0), HOLD],
		# Stands there for a breath and tips over.
		[1.92, Vector3(0.36, -0.26, -0.54), Vector3(0.0, 10.0, 88.0)],
		[2.10, Vector3(0.35, -0.26, -0.54), Vector3(4.0, 4.0, 66.0)],
		[CATCH, Vector3(0.35, -0.35, -0.51), Vector3(-8.0, -8.0, 8.0)],
		[CATCH + 0.13, Vector3(0.36, -0.46, -0.47), Vector3(-16.0, -12.0, -2.0)],
		[2.78, Vector3(0.34, -0.32, -0.51), Vector3(-4.0, 0.0, 14.0), HOLD],
		# Weighs it twice.
		[WEIGHED[0], Vector3(0.34, -0.36, -0.50), Vector3(-10.0, -6.0, 8.0)],
		[WEIGHED[0] + 0.16, Vector3(0.33, -0.28, -0.51), Vector3(2.0, 4.0, 26.0)],
		[WEIGHED[1], Vector3(0.34, -0.37, -0.50), Vector3(-10.0, -8.0, 10.0)],
		# Goes into the knees, then everything he has.
		[3.60, Vector3(0.30, -0.46, -0.50), Vector3(-12.0, -20.0, 30.0), HOLD],
		[THROWN, Vector3(0.36, -0.24, -0.56), Vector3(0.0, -2.0, 66.0)],
		[3.92, Vector3(0.36, -0.13, -0.50), Vector3(6.0, 14.0, 86.0)],
		[SHOULDERED, Vector3(0.36, -0.20, -0.37), Vector3(10.0, 24.0, 92.0)],
		[4.13, Vector3(0.37, -0.27, -0.35), Vector3(8.0, 18.0, 90.0)],
		[4.30, Vector3(0.36, -0.22, -0.36), Vector3(10.0, 22.0, 92.0)],
		[4.50, Vector3(0.36, -0.22, -0.36), Vector3(12.0, 23.0, 94.0)],
		# Out to the side and far forward, so that the head passes beside the face.
		[4.68, Vector3(0.46, -0.13, -0.58), Vector3(10.0, 14.0, 92.0)],
		[4.84, Vector3(0.42, -0.24, -0.64), Vector3(4.0, -14.0, 84.0)],
		[TAKEN, Vector3(0.32, -0.42, -0.54), Vector3(-6.0, 0.0, 82.0)],
		[5.5, Vector3(0.30, -0.40, -0.46), Vector3(0.0, 6.0, 80.0), HOLD],
	], time, 1.0, FIST_SCALE, _right_arm, _shoulder(1.0), Vector3(1.0, -0.6, 0.0), 0.03)
	# The arm shivers under the load.
	var strain := smoothstep(HEAVE.x, 1.2, time) * (1.0 - smoothstep(2.0, 2.15, time)) + 0.7 * _toss(time, 2.44, 2.85)
	pose.origin += Vector3(sin(time * 71.0), sin(time * 58.0 + 1.0), 0.0) * 0.0035 * strain
	pose.basis = pose.basis * Basis(Vector3.UP, sin(time * 47.0) * 0.012 * strain)
	return pose


## The axe in the right hand, with its edge to -Z.
func _inspect_carry(time: float) -> Transform3D:
	var along := HandAct.value([[0.0, RIGHT_GRIP, HOLD], [0.50, 0.10, HOLD], [1.9, 0.10, HOLD], [CATCH, -0.06, HOLD],
			[3.60, -0.06, HOLD], [3.92, 0.05, HOLD], [4.60, 0.05, HOLD], [TAKEN, RIGHT_GRIP, HOLD]], time)
	return HandAct.in_fist(1.0, FIST_SCALE, SHAFT_RADIUS, Vector3(0.0, along, 0.0), 0.42)


## The free left hand: swings back for balance, waits open for the falling shaft, later shakes the weight out.
func _inspect_left(time: float) -> Transform3D:
	var pose := HandAct.hand([
		[0.0, Vector3(0.10, -0.50, -0.44), Vector3(0.0, 0.0, 60.0), HOLD],
		[0.24, Vector3(0.20, -0.52, -0.40), Vector3(0.0, 0.0, 60.0)],
		[THUD, Vector3(0.44, -0.44, -0.38), Vector3(-10.0, 0.0, 50.0), HOLD],
		[HEAVE.x, Vector3(0.42, -0.50, -0.36), Vector3(-10.0, 0.0, 60.0), HOLD],
		[1.40, Vector3(0.40, -0.34, -0.44), Vector3(20.0, 0.0, 40.0)],
		[1.86, Vector3(0.36, -0.36, -0.48), Vector3(16.0, 0.0, 110.0)],
		[CATCH, Vector3(0.10, -0.46, -0.50), Vector3(8.0, 0.0, 165.0)],
		[3.80, Vector3(0.10, -0.22, -0.56), Vector3(6.0, 0.0, 110.0)],
		[4.06, Vector3(0.38, -0.24, -0.46), Vector3(26.0, 0.0, 60.0)],
		[4.50, Vector3(0.36, -0.30, -0.46), Vector3(4.0, 0.0, 50.0)],
		[4.84, Vector3(0.22, -0.46, -0.46), Vector3(10.0, 0.0, 80.0)],
		[5.5, Vector3(0.10, -0.50, -0.44), Vector3(0.0, 0.0, 60.0), HOLD],
	], time, -1.0, FIST_SCALE, _left_arm, _shoulder(-1.0), Vector3(-1.0, -0.6, 0.0))
	var numb := _part(time, 4.06, 4.16) * (1.0 - _part(time, 4.44, 4.70))
	pose.basis = pose.basis * Basis(Vector3.BACK, 0.32 * sin(time * 30.0) * numb) * Basis(Vector3.RIGHT, 0.20 * sin(time * 30.0 + 0.9) * numb)
	return pose


## How far the left hand is off the shaft, and where it takes it.
func _left_off(time: float) -> float:
	return smoothstep(LETS_GO, LETS_GO + 0.22, time) * (1.0 - smoothstep(CATCH - 0.12, CATCH, time) * (1.0 - smoothstep(3.84, 3.98, time))) \
			* (1.0 - smoothstep(TAKEN - 0.14, TAKEN, time))


func _left_grip(time: float) -> float:
	return 0.22 if time > 0.8 and time < 4.3 else LEFT_GRIP


func _build_viewmodel(rig_root: Node3D) -> void:
	var hide := _register_material(ToonMaterial.create(Color(0.90, 0.36, 0.20), 0.008, 0.0, 0.20, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(hide, ToonMaterial.Kind.FUR, 0.012)
	var leather := _register_material(ToonMaterial.create(Color(0.27, 0.18, 0.15), 0.008, 0.0, 0.18, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(leather, ToonMaterial.Kind.HIDE)
	var iron := _register_material(ToonMaterial.create_metal(Color(0.32, 0.35, 0.42), 0.008, 0.0))
	var brass := _register_material(ToonMaterial.create_metal(Color(0.96, 0.74, 0.18), 0.007, 0.0))

	_trail_color = Color(1.0, 0.93, 0.75)
	_weapon_assembly = Node3D.new()
	_weapon_assembly.name = "WeaponAssembly"
	rig_root.add_child(_weapon_assembly)

	# Massive two-handed axe-hammer scaled for chunky FPS weight without clipping near plane 0.05.
	var axe := WeaponBuilder.build_bulli_axe_hammer(_materials, _meshes, 0.46, 0.0)
	axe.scale = Vector3.ONE * AXE_SCALE
	axe.position = Vector3(0.0, -0.02, 0.0)
	# Turn axe head so both curved steel axe edge (left/front) and studded hammer block (right) read clearly!
	axe.rotation_degrees = Vector3(0.0, 58.0, 0.0)
	_disable_shadows_recursive(axe)
	_weapon_assembly.add_child(axe)
	_axe = axe

	var skin := _register_material(ToonMaterial.create(Color(0.80, 0.29, 0.16), 0.008, 0.0, 0.20, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(skin, ToonMaterial.Kind.FUR, 0.012)
	_right_fist = _build_fist(rig_root, 1.0, hide, leather, brass)
	_left_fist = _build_fist(rig_root, -1.0, hide, leather, brass)
	_right_arm = _build_arm(rig_root, hide, skin, leather, iron, brass)
	_left_arm = _build_arm(rig_root, hide, skin, leather, iron, brass)


func _build_fist(rig_root: Node3D, side: float, hide: Material, leather: Material, brass: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, hide, hide, leather)
	hand.scale = Vector3.ONE * FIST_SCALE
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.090, 0.014, 0.030), 0.008), brass, "KnuckleBand", Vector3(0.0, 0.018, -0.018))
	return hand


func _build_arm(
	rig_root: Node3D,
	hide: Material,
	skin: Material,
	leather: Material,
	iron: Material,
	brass: Material
) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.40
	arm.upper_length = 0.46
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	# Lathes run along +Y; turned so that they run along +Z, away from the hand.
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.060, -0.02), Vector2(0.074, 0.05), Vector2(0.104, 0.18), Vector2(0.110, 0.27), Vector2(0.088, 0.42),
	]), 14), hide, "Forearm", Vector3.ZERO, turn)
	_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.076, 0.03), Vector2(0.090, 0.05), Vector2(0.114, 0.18), Vector2(0.106, 0.20),
	]), 14), leather, "Bracer", Vector3.ZERO, turn)
	for band: float in [0.055, 0.165]:
		_add_part(arm.forearm, ToonMesh.lathe(PackedVector2Array([
			Vector2(0.084 + band * 0.17, band - 0.014), Vector2(0.094 + band * 0.17, band), Vector2(0.084 + band * 0.17, band + 0.014),
		]), 14), iron if band < 0.1 else brass, "Band", Vector3.ZERO, turn)
	_add_part(arm.upper, ToonMesh.lathe(PackedVector2Array([
		Vector2(0.070, -0.05), Vector2(0.098, 0.02), Vector2(0.122, 0.18), Vector2(0.126, 0.34), Vector2(0.120, 0.60),
	]), 14), skin, "UpperArm", Vector3.ZERO, turn)
	return arm


func _get_impact_time(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


## Every key: time, hands, where the head points, where the edge looks. The head is
## heavy: the hands lead, it trails behind, overtakes them at the blow and drags them on.
func _attack_pose(time: float) -> Array[Vector3]:
	var rest := Basis.from_euler(REST_ROT)
	var up := rest.y
	var edge := rest * _edge_axis()
	var impact := _get_impact_time(_attack_heavy)
	var keys: Array
	if _attack_heavy:
		# Dips, swings up behind the shoulder, hangs there and falls on the target.
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.11, Vector3(0.24, -0.62, -0.50), Vector3(-0.12, 0.80, -0.60), Vector3(-0.5, -0.4, -0.7)],
			[0.26, Vector3(0.32, -0.16, -0.38), Vector3(0.55, 0.80, 0.25), Vector3(-0.3, 0.3, -0.9)],
			[0.345, Vector3(0.28, -0.04, -0.32), Vector3(0.45, 0.55, 0.70), Vector3(-0.1, 0.8, -0.6), HOLD],
			[0.388, Vector3(0.17, -0.06, -0.50), Vector3(0.18, 0.97, -0.15), Vector3(-0.1, -0.1, -1.0)],
			[HEAVY_IMPACT, Vector3(0.08, -0.32, -0.52), Vector3(-0.10, 0.56, -0.82), Vector3(-0.1, -0.8, -0.55)],
		]
		if _connected:
			keys.append_array([
				[0.47, Vector3(0.07, -0.37, -0.53), Vector3(-0.12, 0.44, -0.89), Vector3(-0.1, -0.9, -0.45), HOLD],
				[0.56, Vector3(0.10, -0.33, -0.48), Vector3(-0.04, 0.52, -0.85), Vector3(-0.1, -0.85, -0.5)],
				[0.70, Vector3(0.24, -0.20, -0.40), Vector3(0.25, 0.95, -0.10), Vector3(-0.5, 0.0, -0.8), HOLD],
				[0.92, Vector3(0.28, -0.56, -0.50), Vector3(0.38, 0.88, -0.30), Vector3(-0.8, 0.2, -0.5)],
				[HEAVY_DURATION, REST_POS, up, edge, HOLD],
			])
		else:
			keys.append_array([
				[0.48, Vector3(0.00, -0.54, -0.55), Vector3(-0.20, -0.18, -0.96), Vector3(0.0, -1.0, 0.1)],
				[0.55, Vector3(-0.02, -0.60, -0.54), Vector3(-0.22, -0.34, -0.91), Vector3(0.0, -0.95, 0.3), HOLD],
				[0.62, Vector3(-0.01, -0.58, -0.52), Vector3(-0.21, -0.24, -0.95), Vector3(0.0, -1.0, 0.2), HOLD],
				[0.86, Vector3(0.14, -0.40, -0.46), Vector3(0.06, 0.62, -0.78), Vector3(-0.4, -0.7, -0.6)],
				[1.04, Vector3(0.27, -0.42, -0.44), Vector3(0.52, 0.85, -0.02), Vector3(-0.8, 0.4, -0.4)],
				[HEAVY_DURATION, REST_POS, up, edge, HOLD],
			])
	elif _attack_hand < 0:
		# Chop: from above the right shoulder down to the left hip.
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.10, Vector3(0.36, -0.26, -0.36), Vector3(0.62, 0.74, 0.28), Vector3(-0.5, 0.2, -0.85), HOLD],
			[0.145, Vector3(0.27, -0.20, -0.48), Vector3(0.42, 0.88, -0.24), Vector3(-0.6, 0.0, -0.8)],
			[QUICK_IMPACT, Vector3(0.12, -0.33, -0.52), Vector3(-0.16, 0.62, -0.77), Vector3(-0.7, -0.6, -0.4)],
		]
		if not _connected:
			keys.append_array([
				[0.245, Vector3(-0.04, -0.42, -0.52), Vector3(-0.60, 0.06, -0.80), Vector3(-0.5, -0.85, 0.2)],
				[0.33, Vector3(-0.12, -0.50, -0.48), Vector3(-0.80, -0.18, -0.58), Vector3(-0.2, -0.9, 0.4), HOLD],
				[0.47, Vector3(0.06, -0.52, -0.50), Vector3(-0.38, 0.52, -0.76), Vector3(-0.6, -0.6, -0.4)],
				[0.60, Vector3(0.25, -0.46, -0.50), Vector3(0.50, 0.84, -0.12), Vector3(-0.8, 0.3, -0.5)],
				[QUICK_DURATION, REST_POS, up, edge, HOLD],
			])
	else:
		# Backhand: the axe comes up from the left hip and flies over the right shoulder.
		keys = [
			[0.0, REST_POS, up, edge, HOLD],
			[0.10, Vector3(-0.10, -0.48, -0.42), Vector3(-0.86, 0.12, -0.45), Vector3(0.2, 0.7, -0.7), HOLD],
			[0.145, Vector3(-0.02, -0.42, -0.52), Vector3(-0.60, 0.26, -0.76), Vector3(0.5, 0.8, -0.1)],
			[QUICK_IMPACT, Vector3(0.10, -0.35, -0.53), Vector3(-0.06, 0.60, -0.80), Vector3(0.8, 0.5, 0.3)],
		]
		if not _connected:
			keys.append_array([
				[0.245, Vector3(0.24, -0.27, -0.50), Vector3(0.52, 0.76, -0.40), Vector3(0.8, -0.4, 0.4)],
				[0.33, Vector3(0.33, -0.25, -0.44), Vector3(0.80, 0.58, 0.02), Vector3(0.5, -0.7, 0.5), HOLD],
				[0.50, Vector3(0.31, -0.44, -0.48), Vector3(0.58, 0.80, -0.10), Vector3(-0.4, 0.2, -0.9)],
				[QUICK_DURATION, REST_POS, up, edge, HOLD],
			])
	if _connected and not _attack_heavy:
		# The edge bites, sticks for a moment and is wrenched free.
		var bite: Array = keys[-1]
		var push := (bite[3] as Vector3).normalized() * 0.035
		keys.append_array([
			[0.22, bite[1] + push, bite[2] + push * 2.0, bite[3], HOLD],
			[0.28, bite[1] + push * 0.6 + Vector3(0.0, -0.02, 0.05), bite[2], bite[3]],
			[0.40, Vector3(0.27, -0.34, -0.42), Vector3(0.40, 0.90, -0.05), Vector3(-0.7, 0.2, -0.6), HOLD],
			[QUICK_DURATION, REST_POS, up, edge, HOLD],
		])
	var hands: Array = []
	var head: Array = []
	for key: Array in keys:
		var hold := key.size() > 4
		hands.append([key[0], key[1], key[1]] + ([HOLD] if hold else []))
		head.append([key[0], (key[2] as Vector3).normalized(), (key[3] as Vector3).normalized()] + ([HOLD] if hold else []))
	# The head is late while it is pulled and early once it flies.
	var late := time
	if time < impact:
		late -= impact * 0.15 * sin(PI * time / impact)
	else:
		late += impact * 0.16 * sin(PI * minf((time - impact) / (impact * 1.2), 1.0))
	var at := sample_keys(hands, time)[0]
	var aim := sample_keys(head, late)
	var stretch := (time - impact) / (impact * 0.5)
	at.z -= 0.05 * exp(-stretch * stretch)
	return [at, _axe_basis(aim[0], aim[1]).get_euler()]


## The edge of the axe in the holder's space.
func _edge_axis() -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(AXE_TURN)) * Vector3.FORWARD


func _axe_basis(up: Vector3, edge: Vector3) -> Basis:
	var y := up.normalized()
	var z := y * edge.dot(y) - edge
	if z.length() < 0.02:
		z = y.cross(Vector3.RIGHT)
	z = z.normalized()
	return Basis(y.cross(z), y, z) * Basis(Vector3.UP, -deg_to_rad(AXE_TURN))


func _regrips(side: float) -> Array:
	match _gesture:
		&"inspect":
			return [2.70, 4.40] if side > 0.0 else []
		&"roar":
			return [0.02, 0.50]
		&"charge":
			return [0.03]
	return []


## Down to the rock, up over the head, then forward with the throw.
func _lift_hand(side: float) -> Vector3:
	var ground := _held_point(0 if side < 0.0 else 1, Vector3(0.34 * side, -0.62, -0.72))
	if _gesture_time < 0.24:
		ground.x += sin(_gesture_time * 90.0) * 0.012
	var above := Vector3(0.50 * side, 0.46, -0.62)
	var thrown := Vector3(0.26 * side, -0.12, -0.92)
	var raise := smoothstep(0.24, 0.62, _gesture_time)
	return ground.lerp(above, raise).lerp(thrown, smoothstep(0.70, 0.80, _gesture_time))


func _gesture_camera(time: float) -> Vector3:
	var keys: Array = []
	match _gesture:
		&"inspect":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.40, Vector3(-1.4, 0.0, -1.2), Vector3.ZERO],
				[THUD + 0.06, Vector3(-4.2, 0.4, -2.6), Vector3.ZERO], [HEAVE.x, Vector3(-3.0, 0.0, -2.0), Vector3.ZERO, HOLD],
				[HEAVE.y, Vector3(1.8, -1.0, 1.4), Vector3.ZERO, HOLD], [CATCH - 0.02, Vector3(0.6, 0.4, 0.5), Vector3.ZERO],
				[CATCH + 0.09, Vector3(-4.4, 1.2, 1.8), Vector3.ZERO, HOLD], [2.78, Vector3(-0.8, 1.0, 0.8), Vector3.ZERO, HOLD],
				[WEIGHED[0], Vector3(-1.6, 0.8, 0.6), Vector3.ZERO], [WEIGHED[0] + 0.16, Vector3(0.2, 0.8, 0.4), Vector3.ZERO],
				[WEIGHED[1], Vector3(-1.8, 0.6, 0.4), Vector3.ZERO], [3.60, Vector3(-3.0, 0.0, 0.6), Vector3.ZERO, HOLD],
				[3.90, Vector3(3.0, -1.0, -1.2), Vector3.ZERO], [SHOULDERED + 0.08, Vector3(-3.0, -0.8, -3.2), Vector3.ZERO, HOLD],
				[4.46, Vector3(0.0, -0.4, -1.4), Vector3.ZERO, HOLD], [TAKEN, Vector3(-1.8, 0.0, 0.4), Vector3.ZERO, HOLD],
				[5.4, Vector3.ZERO, Vector3.ZERO, HOLD]]
		&"lift":
			keys = [[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.16, Vector3(-20.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.26, Vector3(-18.0, 0.0, 1.5), Vector3.ZERO], [0.62, Vector3(5.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.82, Vector3(-6.0, 0.0, 0.0), Vector3.ZERO, HOLD], [_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD]]
		&"roar":
			var shake := smoothstep(0.14, 0.22, time) * (1.0 - smoothstep(0.34, 0.60, time))
			return sample_keys([[0.0, Vector3.ZERO, Vector3.ZERO, HOLD], [0.13, Vector3(-6.0, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.25, Vector3(6.5, 0.0, 0.0), Vector3.ZERO], [0.46, Vector3(4.5, 0.0, 0.0), Vector3.ZERO],
				[_gesture_length, Vector3.ZERO, Vector3.ZERO, HOLD]], time)[0] + Vector3(sin(time * 61.0), 0.0, sin(time * 55.0)) * shake
		&"charge":
			return Vector3(-3.0, 0.0, sin(time * 24.0) * 2.0) * _gesture_weight()
		_:
			return Vector3.ZERO
	return sample_keys(keys, time)[0]


## The upper hand runs up to the head to lift it and slides down for the blow.
func _right_grip(time: float) -> float:
	var impact := _get_impact_time(_attack_heavy)
	var lift := smoothstep(0.0, impact * 0.6, time) * (1.0 - smoothstep(impact * 0.8, impact, time))
	var slide := smoothstep(impact * 0.8, impact, time) * (1.0 - smoothstep(impact + 0.12, impact + 0.4, time))
	return RIGHT_GRIP + 0.13 * lift - 0.15 * slide


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	var pose := _attack_pose(time)
	var holder := Transform3D(Basis.from_euler(pose[1]), pose[0])
	var edge := _edge_axis() * 0.24
	return [PackedVector3Array([holder * (Vector3(0.0, 0.70, 0.0) + edge), holder * (Vector3(0.0, 0.45, 0.0) + edge)])]


func _camera_pose(time: float) -> Vector3:
	var side := 1.0 if _attack_hand < 0 else -1.0
	var rise := 1.0 if _attack_hand < 0 else -1.0
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.34, Vector3(3.0, -2.5, -3.5), Vector3.ZERO, HOLD],
			[0.47, Vector3(-6.0, 3.0, 4.0), Vector3.ZERO, HOLD],
			[0.72, Vector3(0.8, 0.0, -0.6), Vector3.ZERO],
			[1.0, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.11, Vector3(0.6, -1.6 * side, -1.6 * side), Vector3.ZERO, HOLD],
			[0.23, Vector3(-1.8 * rise, 2.8 * side, 2.4 * side), Vector3.ZERO, HOLD],
			[0.55, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)


func _apply_pose(delta: float) -> void:
	var draw := _equip_left()
	_move_rig(delta, 9.0, Vector2(4.8, 5.0), 0.032, 0.42 * draw, -0.65 * draw)

	var pos := REST_POS
	var rot := REST_ROT + _wrist_drift(1.0) * 0.8
	var right_grip := RIGHT_GRIP
	var stretch := 0.0
	_axe.position = Vector3(0.0, -0.02, 0.0)
	_axe.rotation = Vector3(0.0, deg_to_rad(AXE_TURN) + 1.6 * draw, 0.0)
	# Sprinting: the axe rides high and swings from side to side.
	var jog := _sprint * _calm
	var step := sin(_bob_phase * 0.5)
	pos += Vector3(-0.05 + 0.07 * step, 0.03 - 0.05 * absf(step), 0.05) * jog
	rot += Vector3(0.22, 0.10 - 0.12 * step, -0.30 - 0.22 * step) * jog
	if _attack_active:
		var pose := _attack_pose(_attack_time)
		pos = pose[0]
		rot = pose[1]
		right_grip = _right_grip(_attack_time)
		# Cartoon smear while the head is fastest.
		var impact := _get_impact_time(_attack_heavy)
		stretch = smoothstep(impact - 0.07, impact - 0.02, _attack_time) * (1.0 - smoothstep(impact, impact + 0.06, _attack_time))

	var weight := _gesture_weight()
	if _gesture == &"roar":
		# Sinks into himself, then throws the axe up in front of his face and shakes it with all his rage.
		var pose := act_keys([
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.12, Vector3(0.20, -0.72, -0.42), Vector3(-0.40, -0.10, -0.80), HOLD],
			[0.24, Vector3(0.10, -0.12, -0.60), Vector3(0.32, 0.06, -1.36)],
			[0.32, Vector3(0.12, -0.17, -0.55), Vector3(0.14, 0.00, -1.20)],
			[0.46, Vector3(0.13, -0.15, -0.54), Vector3(0.18, 0.00, -1.24)],
			[_gesture_length, REST_POS, REST_ROT, HOLD],
		], _gesture_time, 0.036)
		var rage := smoothstep(0.17, 0.26, _gesture_time) * (1.0 - smoothstep(0.36, 0.56, _gesture_time))
		pos = pose[0] + Vector3(sin(_gesture_time * 70.0), cos(_gesture_time * 83.0), 0.0) * 0.022 * rage
		rot = pose[1] + Vector3(0.0, sin(_gesture_time * 61.0), sin(_gesture_time * 74.0)) * 0.055 * rage
	elif _gesture == &"charge":
		# Horns down, the axe couched like a ram, every hoof beat runs through it.
		var pose := act_keys([
			[0.0, REST_POS, REST_ROT, HOLD],
			[0.08, Vector3(0.32, -0.38, -0.38), Vector3(0.10, -0.20, -0.70), HOLD],
			[0.18, Vector3(0.24, -0.46, -0.56), Vector3(-0.50, -0.05, -1.02)],
			[_gesture_length - 0.17, Vector3(0.23, -0.45, -0.58), Vector3(-0.52, -0.05, -1.05)],
			[_gesture_length, REST_POS, REST_ROT, HOLD],
		], _gesture_time, 0.03)
		var gallop := _gesture_time * 24.0
		pos = pose[0] + Vector3(sin(gallop) * 0.022, -absf(cos(gallop)) * 0.045, sin(gallop * 2.0) * 0.020) * weight
		rot = pose[1] + Vector3(cos(gallop * 2.0) * 0.07, 0.0, sin(gallop) * 0.10) * weight
	elif _gesture == &"lift":
		# The axe goes aside, both hands dig into the ground.
		pos = pos.lerp(Vector3(0.75, -1.35, 0.10), weight)

	_weapon_assembly.transform = _settle(0, pos, rot)

	_axe.scale = Vector3(1.0 - 0.06 * stretch, 1.0 + 0.16 * stretch, 1.0 + 0.10 * stretch) * AXE_SCALE
	var holder := _weapon_assembly.transform
	var lifting := weight if _gesture == &"lift" else 0.0
	# Elbows out while carrying, which frees the view.
	var carry := smoothstep(0.24, 0.62, _gesture_time) * lifting
	if _gesture == &"inspect":
		_pose_inspection(delta)
		return
	for side: float in [-1.0, 1.0]:
		var fist := _left_fist if side < 0.0 else _right_fist
		# Digs the fingers under the rock, turns the palms to the sky with it and snaps the wrists after the throw.
		var beat := _gesture_time - (0.0 if side > 0.0 else 0.025)
		var heave := smoothstep(0.26, 0.60, beat)
		var fling := smoothstep(0.70, 0.79, beat)
		var turn := Vector3(0.35, 0.25 * side, -1.45 * side).lerp(Vector3(0.85, 0.10 * side, -1.80 * side), heave)
		turn = turn.lerp(Vector3(-0.35, 0.20 * side, -0.70 * side), fling)
		var free := Transform3D(Basis.from_euler(turn), _lift_hand(side))
		var dug := smoothstep(0.10, 0.24, beat) * (1.0 - smoothstep(0.68, 0.74, beat))
		_hold(fist, lifting * lerpf(1.0, 0.45, dug))
		_place_hand(fist, _left_arm if side < 0.0 else _right_arm,
				holder * Vector3(0.0, LEFT_GRIP if side < 0.0 else right_grip, 0.0), holder.basis.y, SHAFT_RADIUS,
				free, lifting, Vector3(lerpf(0.48, 0.95, carry) * side, -0.44, 0.22), Vector3(side, -0.6, 0.0))
		fist.advance(delta, _idle_time)


func _pose_inspection(delta: float) -> void:
	var time := _gesture_time
	var weight := smoothstep(0.0, 0.18, time) * (1.0 - smoothstep(5.10, 5.5, time))
	var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(AXE_TURN)), Vector3.ZERO)
	var usual_axe := _weapon_assembly.transform * turned
	var at := usual_axe * Vector3(0.0, RIGHT_GRIP, 0.0)
	var hint := Vector3(1.0, -0.6, 0.0)
	var elbow := (at + _shoulder(1.0)) * 0.5 + hint.normalized() * 0.22
	var usual := _right_fist.grip_pose(at, usual_axe.basis.y, elbow - at, SHAFT_RADIUS)
	var led := _inspect_hand(time)
	var axe := _lead_hand(_right_fist, _right_arm, usual, usual_axe, led, _inspect_carry(time), weight, 1.0,
			Vector3.ZERO, SHAFT_RADIUS, _shoulder(1.0), hint)
	_right_fist.set_goal(PackedFloat32Array([0.93, 0.92, 0.98, 1.0, 1.03]))
	_weapon_assembly.transform = axe * turned.affine_inverse()
	_shown[0] = _weapon_assembly.transform
	var off := _left_off(time)
	_hold(_left_fist, minf(off * 3.0, 1.0))
	if off > 0.5 and (time > 1.5 and time < 2.4 or time > 3.9 and time < 4.7):
		# An open, slightly hollow palm.
		_left_fist.set_goal(PackedFloat32Array([0.10, 0.16, 0.14, 0.16, 0.22]), 0.5)
	# Under the lying axe the arm comes from below, clear of the head.
	var under := smoothstep(1.90, CATCH - 0.10, time) * (1.0 - smoothstep(3.56, 3.80, time))
	_place_hand(_left_fist, _left_arm, axe * Vector3(0.0, _left_grip(time), 0.0), axe.basis.y, SHAFT_RADIUS,
			_inspect_left(time), off, _shoulder(-1.0).lerp(Vector3(-0.12, -0.72, 0.16), under), Vector3(-1.0, -0.6, 0.0).lerp(Vector3(0.1, -1.0, 0.2), under))
	_right_fist.advance(delta, 0.0)
	_left_fist.advance(delta, 0.0)
