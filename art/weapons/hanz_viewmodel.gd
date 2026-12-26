extends "res://art/weapons/morvi_viewmodel.gd"
## Hanz in first person: both hands on the katana, the scabbard at the left hip. Four cuts flow into each
## other; the heavy blow is drawn from the scabbard. Arms and grip come from Morvi.

const HIT := 0.11
## Longer than the pause between two cuts: the next one starts where the last one ended.
const HIT_END := 0.82
const BLOW := 0.30
const BLOW_END := 1.15
## A pause of this length starts again with the first cut.
const CHAIN_SECONDS := 1.1
## Where the right hand holds the grip.
const RIGHT_HOLD := -0.004
## Radians per second.
const WRIST_SPEED := 32.0

## Scabbard at the hip, behind the picture: place of the grip, direction of the point, edge upwards.
const HIP: Array[Vector3] = [Vector3(0.03, -0.33, -0.42), Vector3(-0.74, -0.30, 0.60), Vector3(0.1, 1.0, 0.1)]
## Scabbard held across the picture.
const SHOWN: Array[Vector3] = [Vector3(0.10, -0.25, -0.47), Vector3(-0.96, 0.10, -0.16), Vector3(0.0, 1.0, 0.0)]

## Seconds since the last blade was turned away, and how many there were.
var _parry_time := 1.0
var _parries := 0
var _ability_trail := ImmediateMesh.new()
var _ability_trail_material := ShaderMaterial.new()
var _scabbard: Node3D
var _scabbard_at := Transform3D.IDENTITY
var _holding := 0.0
## Number of the cut within the chain, from 0.
var _step := 3
var _since_cut := 10.0
static var _held := MorviWeapon.xf(DAGGER_LOCAL_POS, DAGGER_LOCAL_ROT_DEG)


func _ready() -> void:
	super()
	var node := MeshInstance3D.new()
	node.name = "GestureTrail"
	node.mesh = _ability_trail
	_ability_trail_material.shader = SLASH
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(node)


func _leads() -> bool:
	return false


func set_crow(_on: bool) -> void:
	pass


func parry() -> void:
	_parry_time = 0.0
	_parries += 1


func play_attack(heavy: bool) -> void:
	if not heavy:
		_step = (_step + 1) % 4 if _since_cut < CHAIN_SECONDS else 0
		_since_cut = 0.0
	super(heavy)
	# From one cut into the next the blade only turns over.
	if not heavy and _step > 0:
		_settle_length = 0.05


func cancel_gesture() -> void:
	super()
	# The long blade needs time to come back from the scabbard.
	_settle_length = 0.26


## Draws the katana in front of the eyes.
func play_equip() -> void:
	play_gesture(&"draw", 1.05)
	_holding = 1.0
	# Nothing was in the hands before.
	_settle_length = 0.0


func _get_attack_duration(heavy: bool) -> float:
	return BLOW_END if heavy else HIT_END


func _get_impact_time(heavy: bool) -> float:
	return BLOW if heavy else HIT


func _get_heft() -> float:
	return 0.35


func _build_viewmodel(rig_root: Node3D) -> void:
	var armor := _register_material(HanzWeapon.armor(0.007, 0.0))
	var cloth := _register_material(HanzWeapon.cloth(0.007, 0.0))
	var cord := _register_material(HanzWeapon.cord(0.005, 0.0))
	var gold := _register_material(HanzWeapon.gold(0.005, 0.0))
	var steel := _register_material(HanzWeapon.steel(0.005, 0.0))
	var glow := _register_material(HanzWeapon.glow(0.004, 0.0))
	_fade_material = MorviWeapon.create_fade_material()
	_trail_color = Color(0.45, 0.80, 1.0)
	_left_root = Node3D.new()
	_right_root = Node3D.new()
	rig_root.add_child(_left_root)
	rig_root.add_child(_right_root)
	_right_dagger = Node3D.new()
	_right_dagger.position = DAGGER_LOCAL_POS
	_right_dagger.rotation_degrees = DAGGER_LOCAL_ROT_DEG
	_right_root.add_child(_right_dagger)
	var kinds := {"steel": steel, "glow": glow, "gold": gold, "cloth": cloth, "cord": cord}
	for part: Array in HanzWeapon.katana_parts():
		_add_part(_right_dagger, part[0], kinds[part[1]], "Katana")
	_scabbard = Node3D.new()
	_scabbard.name = "Scabbard"
	rig_root.add_child(_scabbard)
	for part: Array in HanzWeapon.scabbard_parts():
		_add_part(_scabbard, part[0], armor if part[1] == "armor" else kinds[part[1]], "ScabbardPart")
	_left_hand = _build_glove(rig_root, -1.0, cloth, armor)
	_right_hand = _build_glove(rig_root, 1.0, cloth, armor)
	_left_arm = _build_sleeve(rig_root, armor, cloth, cord, gold)
	_right_arm = _build_sleeve(rig_root, armor, cloth, cord, gold)
	# Parts that only Morvi shows.
	_human_rig = Node3D.new()
	_left_dagger = Node3D.new()
	_phase_cloak_l = Node3D.new()
	_phase_cloak_r = Node3D.new()
	_fp_wing_l = Node3D.new()
	_fp_wing_r = Node3D.new()
	for node: Node3D in [_human_rig, _left_dagger, _phase_cloak_l, _phase_cloak_r, _fp_wing_l, _fp_wing_r]:
		rig_root.add_child(node)
	for mesh in _meshes:
		_original_materials.append(mesh.material_override)


func _build_glove(rig_root: Node3D, side: float, cloth: Material, armor: Material) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, cloth, cloth, cloth)
	_add_part(hand.palm, ToonSculpt.chamfered_block(Vector3(0.078, 0.014, 0.072), 0.005), armor, "HandPlate", Vector3(0.0, 0.023, 0.002))
	return hand


func _build_sleeve(rig_root: Node3D, armor: Material, cloth: Material, cord: Material, gold: Material) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.42
	arm.upper_length = 0.60
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)
	var turn := Vector3(90.0, 0.0, 0.0)
	_add_part(arm.forearm, ToonSculpt.cached("hanz_vm_sleeve", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.036, 0.036, -0.012, 0.0, 0.86], [0.044, 0.044, 0.04, 0.0, 1.0], [0.054, 0.054, 0.20, 0.0, 1.0], [0.066, 0.066, 0.43, 0.0, 0.92]], 14)), cloth, "Sleeve", Vector3.ZERO, turn)
	_add_part(arm.forearm, MorviWeapon.merge_cached("hanz_vm_plates", func() -> Array:
		# Long splints laced around the forearm.
		var parts: Array = []
		for i in 7:
			var angle := TAU * i / 7.0
			var splint := ToonSculpt.chamfered_block(Vector3(0.040, 0.014, 0.270), 0.005, 1.0, 1.0, 0.96, 0.7)
			parts.append([splint, Transform3D(Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, -0.045), Basis(Vector3.BACK, angle) * Vector3(0.0, 0.056, 0.185))])
		return parts), armor, "Splints")
	_add_part(arm.forearm, MorviWeapon.merge_cached("hanz_vm_laces", func() -> Array:
		var parts: Array = []
		for z: float in [0.095, 0.255]:
			var band := ToonSculpt.sculpted_lathe([[0.056 + z * 0.05, 0.056 + z * 0.05, z - 0.009, 0.0, 0.9], [0.064 + z * 0.05, 0.064 + z * 0.05, z, 0.0, 1.06], [0.056 + z * 0.05, 0.056 + z * 0.05, z + 0.009, 0.0, 0.9]], 14)
			parts.append([band, MorviWeapon.xf(Vector3.ZERO, Vector3(90.0, 0.0, 0.0))])
		return parts), cord, "Laces")
	_add_part(arm.forearm, ToonSculpt.cached("hanz_vm_ring", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.046, 0.046, 0.026, 0.0, 0.9], [0.056, 0.056, 0.034, 0.0, 1.08], [0.056, 0.056, 0.046, 0.0, 1.08], [0.048, 0.048, 0.054, 0.0, 0.9]], 14)), gold, "Ring", Vector3.ZERO, turn)
	_add_part(arm.upper, ToonSculpt.cached("hanz_vm_upper", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.062, 0.062, -0.05, 0.0, 0.84], [0.080, 0.080, 0.08, 0.0, 1.0], [0.092, 0.092, 0.40, 0.0, 1.04], [0.094, 0.094, 0.86, 0.0, 0.88]], 12)), cloth, "UpperArm", Vector3.ZERO, turn)
	return arm


func _pose_hands(delta: float, spin: Vector2, _freedom: float) -> void:
	_parry_time += delta
	_since_cut += delta
	var grip := _right_root.transform * _right_dagger.transform
	var alone := _alone(_gesture_time) if _gesture == &"inspect" else 0.0
	_hold(_right_hand, smoothstep(0.1, 0.9, absf(wrapf(spin.y, -PI, PI))))
	if alone > 0.0:
		var hold := Vector3(0.0, RIGHT_HOLD, 0.0)
		var elbow := (grip * hold + _shoulder(1.0)) * 0.5 + _elbow_hint(1.0).normalized() * 0.22
		grip = _lead_hand(_right_hand, _right_arm, _right_hand.grip_pose(grip * hold, grip.basis.y.normalized(), elbow - grip * hold, 0.021), grip,
				_one_handed(1.0, _gesture_time), HandAct.in_fist(1.0, 1.0, 0.021, hold), alone, 1.0, hold, 0.021, _shoulder(1.0), _elbow_hint(1.0))
		_right_root.transform = grip * _right_dagger.transform.affine_inverse()
		_shown[1] = _right_root.transform
	else:
		_place_hand(_right_hand, _right_arm, grip * Vector3(0.0, RIGHT_HOLD, 0.0), grip.basis.y, 0.021, Transform3D.IDENTITY, 0.0,
				_shoulder(1.0), _elbow_hint(1.0))
	_right_hand.advance(delta, _idle_time)
	# The left hand holds the scabbard or helps on the grip.
	# An interrupted movement does not tear it away.
	_holding = move_toward(_holding, _scabbard_hold(), delta * (16.0 if _attack_active and _attack_heavy else 5.0)) if delta > 0.0 else _scabbard_hold()
	var holding := _holding
	var at := grip * Vector3(0.0, -0.105, 0.0)
	var along := grip.basis.y.normalized()
	_scabbard.visible = holding > 0.01
	if _scabbard.visible:
		_scabbard.transform = _scabbard_place(holding)
		var mouth := _scabbard.transform * Vector3(0.0, 0.20, 0.0)
		var way := -_scabbard.basis.y.normalized()
		var taken := smoothstep(0.0, 0.75, holding)
		at = at.lerp(mouth, taken) + Vector3(-0.03, -0.05, 0.05) * sin(PI * taken)
		# The two grips may point against each other: the fist always turns over the top.
		var over := Vector3(0.1, 1.0, -0.3)
		along = along.lerp(over, taken).lerp(over.lerp(way, taken), taken)
	_hold(_left_hand, 0.5 * sin(PI * clampf(holding, 0.0, 1.0)))
	var before := _left_hand.basis.orthonormalized().get_rotation_quaternion()
	var sending := _sending()
	var free := _sending_hand() if sending > 0.0 else Transform3D.IDENTITY
	if alone > 0.0 or _gesture == &"inspect" and _gesture_time < 2.0:
		# Lets go of the grip and goes straight to the scabbard afterwards.
		sending = smoothstep(0.08, 0.26, _gesture_time) * (1.0 - smoothstep(1.74, 2.0, _gesture_time))
		free = _one_handed(-1.0, _gesture_time)
		_hold(_left_hand, minf(sending * 2.0, 0.8))
	elif sending > 0.0:
		var shut := smoothstep(0.76, 0.84, _gesture_time)
		var open := PackedFloat32Array([0.0, 0.02, -0.04, 0.03, 0.10])
		for i in 5:
			open[i] = lerpf(lerpf(0.95, open[i], smoothstep(0.0, 0.7, sending)), 1.0, shut)
		_left_hand.set_goal(open, 0.9 * (1.0 - shut))
	_place_hand(_left_hand, _left_arm, at, along.normalized(), lerpf(0.021, 0.045, holding), free, sending,
			Vector3(-0.40, -0.46, 0.20), Vector3(-0.9, -0.9, 0.0))
	# Between grip and scabbard the fist turns over; a wrist only does that so fast.
	var after := _left_hand.basis.orthonormalized().get_rotation_quaternion()
	var turn := before.angle_to(after)
	if delta > 0.0 and turn > WRIST_SPEED * delta and not _attack_active and _gesture in [&"", &"draw", &"inspect"]:
		_left_hand.basis = Basis(before.slerp(after, WRIST_SPEED * delta / turn)).scaled(_left_hand.scale)
		_left_arm.pose(_left_hand.wrist(), Vector3(-0.40, -0.46, 0.20), Vector3(-0.9, -0.9, 0.0))
	_left_hand.advance(delta, _idle_time)


## 0 to 1: how much the left hand is at the scabbard instead of the grip.
func _scabbard_hold() -> float:
	var time := _gesture_time
	match _gesture:
		&"draw":
			return 1.0 - smoothstep(0.52, 0.92, time)
		&"iai":
			return smoothstep(0.0, 0.05, time) * (1.0 - smoothstep(0.20, 0.42, time))
		&"inspect":
			return smoothstep(1.62, 2.0, time) * (1.0 - smoothstep(3.75, 4.25, time))
	if _attack_active and _attack_heavy:
		return smoothstep(0.02, 0.12, _attack_time) * (1.0 - smoothstep(0.42, 0.80, _attack_time))
	return 0.0


## Where the scabbard is while it is held; without a hand it sinks out of the picture.
func _scabbard_place(holding: float) -> Transform3D:
	var time := _gesture_time
	var pose := HIP
	var back := _slid(time, true)
	match _gesture:
		&"draw":
			pose = SHOWN
		&"inspect":
			pose = SHOWN
		&"iai":
			pass
		_:
			if not (_attack_active and _attack_heavy):
				return _sunk(_scabbard_at, holding)
			back = _slid(_attack_time, true)
	var place := _seat(pose) * HanzWeapon.slide(back)
	if _gesture == &"draw":
		place.origin += Vector3(0.05, -0.36, 0.05) * (1.0 - smoothstep(0.0, 0.20, time))
	_scabbard_at = place
	return _sunk(place, holding)


## Where the katana rests when it is all the way in.
static func _seat(pose: Array[Vector3]) -> Transform3D:
	var place := sword_pose([[0.0, pose[0], pose[1], pose[2], HOLD], [1.0, pose[0], pose[1], pose[2], HOLD]], 0.0, Transform3D.IDENTITY)
	return Transform3D(Basis.from_euler(place[1]), place[0])


## Key for `sword_pose`: the katana drawn out by `out` metres.
static func _drawn_key(time: float, pose: Array[Vector3], out: float) -> Array:
	var blade := _seat(pose) * HanzWeapon.slide(-out)
	return [time, blade.origin, blade.basis.y, -blade.basis.z]


## Metres the katana (or the scabbard, the other way) is away from its seat. Together they reach the length
## of the blade before either of them leaves the common line.
func _slid(time: float, scabbard: bool) -> float:
	match _gesture:
		&"draw":
			var pull := clampf((time - 0.36) / 0.14, 0.0, 1.0)
			return 0.44 * pull * pull if scabbard else 0.035 * smoothstep(0.20, 0.27, time) + 0.475 * pull * pull
		&"inspect":
			var pull := clampf((time - 3.36) / 0.12, 0.0, 1.0)
			var away := 1.0 - smoothstep(2.32, 3.02, time)
			return 0.40 * away + 0.44 * pull * pull if scabbard else 0.55 * away + 0.51 * pull * pull
		&"iai":
			# Too quick to be seen: the scabbard is already pulled off behind the hip.
			return 0.95 if scabbard else 0.0
	var pull := clampf((time - 0.205) / 0.045, 0.0, 1.0)
	return 0.95 * (1.0 - smoothstep(0.115, 0.17, time)) + 0.76 * pull * pull if scabbard else 0.19 * pull * pull


## From when to when the katana slides in the scabbard.
func _slide_span() -> Vector2:
	match _gesture:
		&"draw":
			return Vector2(0.20, 0.50)
		&"inspect":
			return Vector2(2.32, 3.48)
		&"":
			if _attack_active and _attack_heavy:
				return Vector2(0.115, 0.25)
	return Vector2(-1.0, -1.0)


## Hand on the katana while it slides, otherwise `pose`.
func _guided(time: float, pose: Array[Vector3]) -> Array[Vector3]:
	var span := _slide_span()
	if time < span.x or time > span.y:
		return pose
	var hand := _seat(HIP if _gesture == &"" else SHOWN) * HanzWeapon.slide(-_slid(time, false)) * _held.affine_inverse()
	return [hand.origin, hand.basis.get_euler()]


static func _sunk(place: Transform3D, holding: float) -> Transform3D:
	return Transform3D(place.basis, place.origin + Vector3(-0.30, -0.55, 0.15) * pow(1.0 - holding, 1.5))


func _edges_of(pose: Array[Vector3], base := 0.14) -> Array[PackedVector3Array]:
	var blade := Transform3D(Basis.from_euler(pose[1]), pose[0]) * _held
	return [PackedVector3Array([blade * Vector3(0.0, HanzWeapon.TIP, 0.075), blade * Vector3(0.0, base, 0.0)])]


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	return _edges_of(_hand_attack_pose(1.0, time))


## The four cuts of the chain: drawn back, contact, through, spent. Each entry: grip, point, edge.
func _cuts() -> Array:
	return [
		# From the right shoulder down to the left hip.
		[[Vector3(0.36, 0.05, -0.36), Vector3(0.55, 0.80, 0.30), Vector3(-0.45, 0.10, -0.9)],
			[Vector3(0.20, -0.15, -0.56), Vector3(0.20, 0.12, -1.0), Vector3(-0.70, -0.70, -0.1)],
			[Vector3(-0.08, -0.30, -0.48), Vector3(-0.85, -0.38, -0.45), Vector3(-0.35, -0.55, 0.7)],
			[Vector3(-0.16, -0.33, -0.40), Vector3(-0.95, -0.30, 0.20), Vector3(0.25, -0.35, 0.9)]],
		# The same way back up.
		[[Vector3(-0.17, -0.31, -0.41), Vector3(-0.95, -0.28, 0.24), Vector3(0.15, 0.45, -0.9)],
			[Vector3(0.10, -0.20, -0.57), Vector3(0.10, 0.02, -1.0), Vector3(0.75, 0.65, 0.0)],
			[Vector3(0.35, 0.00, -0.46), Vector3(0.76, 0.62, -0.30), Vector3(0.4, 0.1, 0.9)],
			[Vector3(0.43, 0.04, -0.37), Vector3(0.74, 0.62, 0.30), Vector3(-0.2, 0.2, 0.95)]],
		# Level at the height of the neck.
		[[Vector3(0.46, -0.02, -0.36), Vector3(0.92, 0.26, 0.34), Vector3(-0.4, 0.0, -0.9)],
			[Vector3(0.17, -0.11, -0.57), Vector3(0.05, 0.05, -1.0), Vector3(-1.0, 0.0, -0.05)],
			[Vector3(-0.12, -0.12, -0.48), Vector3(-0.93, 0.06, -0.36), Vector3(-0.3, 0.0, 0.95)],
			[Vector3(-0.19, -0.16, -0.40), Vector3(-0.95, 0.10, 0.26), Vector3(0.3, 0.0, 0.95)]],
		# Straight down through the middle.
		[[Vector3(0.12, 0.10, -0.34), Vector3(-0.10, 0.80, 0.58), Vector3(0.0, 0.55, -0.85)],
			[Vector3(0.18, -0.14, -0.57), Vector3(0.10, 0.20, -1.0), Vector3(-0.1, -1.0, -0.3)],
			[Vector3(0.12, -0.34, -0.52), Vector3(-0.06, -0.42, -0.90), Vector3(0.0, -0.9, 0.4)],
			[Vector3(0.12, -0.39, -0.46), Vector3(-0.12, -0.50, -0.82), Vector3(0.0, -0.85, 0.5)]],
	]


func _rest_key(time: float) -> Array:
	return sword_key(time, REST_POS, REST_ROT, _held)


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if side < 0.0:
		return [REST_POS * Vector3(-1.0, 1.0, 1.0), REST_ROT * Vector3(1.0, -1.0, -1.0)]
	var keys: Array
	if _attack_heavy:
		# Into the scabbard, a held breath, then everything in front is cut on the way out.
		keys = [
			_rest_key(0.0),
			_drawn_key(0.115, HIP, 0.0) + [HOLD],
			_drawn_key(0.205, HIP, 0.0) + [HOLD],
			_drawn_key(0.25, HIP, 0.19),
			[0.274, Vector3(0.03, -0.22, -0.52), Vector3(-0.93, -0.06, -0.36), Vector3(0.36, 0.3, -0.9)],
			[BLOW, Vector3(0.16, -0.14, -0.58), Vector3(-0.02, 0.05, -1.0), Vector3(1.0, 0.10, 0.0)],
		]
		if _connected:
			keys.append_array([
				[0.40, Vector3(0.32, -0.08, -0.52), Vector3(0.60, 0.22, -0.76), Vector3(0.75, 0.0, 0.6)],
				[0.52, Vector3(0.48, -0.02, -0.40), Vector3(0.90, 0.36, 0.20), Vector3(-0.2, 0.0, 1.0), HOLD],
			])
		else:
			keys.append_array([
				[0.355, Vector3(0.42, -0.05, -0.48), Vector3(0.92, 0.10, -0.28), Vector3(0.3, 0.0, 1.0)],
				[0.46, Vector3(0.51, 0.00, -0.38), Vector3(0.88, 0.36, 0.32), Vector3(-0.3, 0.0, 1.0), HOLD],
			])
		keys.append_array([
			[0.62, Vector3(0.50, 0.02, -0.38), Vector3(0.80, 0.52, 0.28), Vector3(-0.3, 0.0, 1.0), HOLD],
			# Shakes the blood off.
			[0.74, Vector3(0.42, -0.29, -0.47), Vector3(0.50, -0.12, -0.86), Vector3(0.1, -1.0, 0.1), HOLD],
			[0.84, Vector3(0.42, -0.29, -0.47), Vector3(0.48, -0.08, -0.87), Vector3(0.1, -1.0, 0.1), HOLD],
			_rest_key(BLOW_END),
		])
		return _guided(time, sword_pose(keys, time, _held, BLOW))
	var cut: Array = _cuts()[_step]
	keys = [_rest_key(0.0) if _step == 0 else [0.0] + cut[0] + [HOLD], [0.055] + cut[0] + [HOLD], [HIT] + cut[1]]
	if _connected:
		# Heavy resistance, then it is through all the same.
		keys.append_array([[0.20] + _between(cut[1], cut[2], 0.45), [0.32] + cut[3] + [HOLD]])
	else:
		keys.append_array([[0.16] + cut[2], [0.25] + cut[3] + [HOLD]])
	keys.append_array([[0.42] + cut[3] + [HOLD], _rest_key(HIT_END)])
	return sword_pose(keys, time, _held, HIT)


static func _between(a: Array, b: Array, weight: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], weight), (a[1] as Vector3).slerp(b[1], weight), (a[2] as Vector3).lerp(b[2], weight)]


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return sample_keys([
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.15, Vector3(-1.6, 2.6, 2.4), Vector3.ZERO, HOLD],
			[0.225, Vector3(-1.9, 3.0, 2.8), Vector3.ZERO, HOLD],
			[0.34, Vector3(0.8, -4.6, -4.4), Vector3.ZERO, HOLD],
			[0.62, Vector3(0.3, -1.2, -1.0), Vector3.ZERO],
			[0.74, Vector3(-1.2, 0.0, 0.4), Vector3.ZERO, HOLD],
			[BLOW_END, Vector3.ZERO, Vector3.ZERO, HOLD],
		], time)[0] * (PI / 180.0)
	# The head goes with the blade.
	var way: Vector3 = [Vector3(-2.4, 2.4, 2.8), Vector3(2.0, -2.4, -2.8), Vector3(-0.3, 3.4, 2.2), Vector3(-3.8, 0.3, 0.6)][_step]
	return sample_keys([
		[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
		[0.055, way * -0.45, Vector3.ZERO, HOLD],
		[0.15, way, Vector3.ZERO, HOLD],
		[0.34, way * 0.25, Vector3.ZERO],
		[0.60, Vector3.ZERO, Vector3.ZERO, HOLD],
		[HIT_END, Vector3.ZERO, Vector3.ZERO, HOLD],
	], time)[0] * (PI / 180.0)


func _get_inspect_duration() -> float:
	return 4.7


## Turns the blade in the light, shakes it, lets it glide into the scabbard and draws it again in a flash.
func _inspect_hands(time: float) -> Array[Vector3]:
	var right := sword_pose([
		_rest_key(0.0),
		# Until here the right hand leads the blade by itself, see `_one_handed`.
		_rest_key(1.48),
		[1.66, Vector3(0.42, -0.31, -0.47), Vector3(0.58, -0.20, -0.80), Vector3(0.0, -1.0, 0.1), HOLD],
		[1.86, Vector3(0.42, -0.31, -0.47), Vector3(0.56, -0.16, -0.82), Vector3(0.0, -1.0, 0.1), HOLD],
		_drawn_key(2.32, SHOWN, 0.55) + [HOLD],
		_drawn_key(3.02, SHOWN, 0.0) + [HOLD],
		_drawn_key(3.36, SHOWN, 0.0) + [HOLD],
		_drawn_key(3.48, SHOWN, 0.51),
		[3.70, Vector3(0.34, -0.06, -0.52), Vector3(0.10, 0.80, -0.60), Vector3(1.0, 0.4, 0.2)],
		[3.90, Vector3(0.50, -0.02, -0.40), Vector3(0.86, 0.42, 0.20), Vector3(-0.2, 0.0, 1.0), HOLD],
		[4.08, Vector3(0.50, -0.01, -0.40), Vector3(0.80, 0.52, 0.20), Vector3(-0.2, 0.0, 1.0), HOLD],
		_rest_key(4.7),
	], time, _held)
	right = _guided(time, right)
	return [REST_POS * Vector3(-1.0, 1.0, 1.0), REST_ROT * Vector3(1.0, -1.0, -1.0), right[0], right[1]]


## 0 to 1: the right hand carries the blade alone.
func _alone(time: float) -> float:
	return smoothstep(0.08, 0.30, time) * (1.0 - smoothstep(1.50, 1.68, time))


## One slow turn of the wrist: the blade falls over to the right, wheels across the picture until its flat catches
## the light on the left, and comes up before the face.
func _one_handed(side: float, time: float) -> Transform3D:
	if side < 0.0:
		return _act(side, [
			[0.0, Vector3(0.10, -0.46, -0.42), Vector3(0.0, 0.0, 60.0), HOLD],
			[0.36, Vector3(0.40, -0.48, -0.32), Vector3(-14.0, 0.0, 50.0), HOLD],
			[1.00, Vector3(0.42, -0.44, -0.34), Vector3(6.0, 0.0, 40.0)],
			[1.70, Vector3(0.36, -0.46, -0.36), Vector3(-6.0, 0.0, 60.0), HOLD],
			[4.7, Vector3(0.10, -0.46, -0.42), Vector3(0.0, 0.0, 60.0), HOLD],
		], time)
	return _act(side, [
		[0.0, Vector3(0.36, -0.36, -0.40), Vector3(0.0, 0.0, 76.0), HOLD],
		[0.30, Vector3(0.36, -0.38, -0.46), Vector3(-8.0, -24.0, 128.0)],
		[0.50, Vector3(0.39, -0.27, -0.52), Vector3(6.0, -26.0, 164.0), HOLD],
		[0.76, Vector3(0.30, -0.15, -0.56), Vector3(10.0, -18.0, 88.0)],
		[0.94, Vector3(0.18, -0.16, -0.54), Vector3(2.0, -16.0, 14.0)],
		[1.06, Vector3(0.15, -0.20, -0.51), Vector3(-10.0, -12.0, -8.0), HOLD],
		[1.24, Vector3(0.14, -0.19, -0.51), Vector3(-16.0, -6.0, 6.0), HOLD],
		[1.46, Vector3(0.32, -0.15, -0.51), Vector3(14.0, -4.0, 80.0)],
		[1.62, Vector3(0.40, -0.26, -0.49), Vector3(-4.0, -30.0, 90.0)],
		[4.7, Vector3(0.36, -0.36, -0.40), Vector3(0.0, 0.0, 76.0), HOLD],
	], time, 0.03)


func _inspect_spin(_time: float) -> Vector2:
	return Vector2.ZERO


## Keys of the abilities that cut, for `sword_pose`.
func _sword_keys() -> Array:
	match _gesture:
		&"draw":
			var way := SHOWN[1].normalized()
			return [
				[0.0, SHOWN[0] + Vector3(0.05, -0.36, 0.05), way, SHOWN[2], HOLD],
				[0.20, SHOWN[0], way, SHOWN[2], HOLD],
				# The thumb loosens it.
				_drawn_key(0.27, SHOWN, 0.035) + [HOLD],
				_drawn_key(0.36, SHOWN, 0.035) + [HOLD],
				_drawn_key(0.50, SHOWN, 0.51),
				[0.61, Vector3(0.50, 0.04, -0.42), Vector3(-0.45, 0.88, -0.10), Vector3(0.8, 0.4, 0.0)],
				[0.70, Vector3(0.46, 0.00, -0.40), Vector3(0.40, 0.90, 0.16), Vector3(0.3, 0.0, -1.0), HOLD],
				_rest_key(1.05),
			]
		&"iai":
			# Drawn from the left hip through everything in front.
			return [
				_rest_key(0.0),
				[0.05, HIP[0], HIP[1], HIP[2], HOLD],
				[0.09, Vector3(0.04, -0.22, -0.52), Vector3(-0.93, -0.06, -0.36), Vector3(0.36, 0.3, -0.9)],
				[0.12, Vector3(0.18, -0.14, -0.58), Vector3(0.0, 0.05, -1.0), Vector3(1.0, 0.1, 0.0)],
				[0.18, Vector3(0.46, -0.06, -0.46), Vector3(0.92, 0.20, -0.28), Vector3(0.3, 0.0, 1.0)],
				[0.28, Vector3(0.52, -0.02, -0.38), Vector3(0.90, 0.30, 0.30), Vector3(-0.3, 0.0, 1.0), HOLD],
				[0.38, Vector3(0.51, -0.03, -0.39), Vector3(0.88, 0.36, 0.26), Vector3(-0.3, 0.0, 1.0), HOLD],
				_rest_key(0.55),
			]
		&"twin_cut":
			return [
				_rest_key(0.0),
				[0.09, Vector3(0.12, 0.12, -0.33), Vector3(-0.05, 0.78, 0.62), Vector3(0.0, 0.6, -0.8), HOLD],
				[0.155, Vector3(0.14, -0.14, -0.58), Vector3(0.0, 0.25, -1.0), Vector3(0.0, -1.0, -0.2)],
				[0.20, Vector3(0.12, -0.36, -0.52), Vector3(-0.05, -0.55, -0.83), Vector3(0.0, -0.8, 0.55)],
				[0.25, Vector3(0.14, -0.38, -0.48), Vector3(0.10, -0.60, -0.76), Vector3(-0.4, -0.7, 0.4), HOLD],
				[0.38, Vector3(0.47, -0.05, -0.37), Vector3(0.92, 0.20, 0.36), Vector3(-0.4, 0.0, -0.9), HOLD],
				[0.46, Vector3(0.16, -0.11, -0.58), Vector3(0.05, 0.14, -1.0), Vector3(-1.0, 0.0, 0.0)],
				[0.51, Vector3(-0.12, -0.14, -0.48), Vector3(-0.93, 0.10, -0.36), Vector3(-0.3, 0.0, 0.95)],
				[0.58, Vector3(-0.17, -0.16, -0.42), Vector3(-0.96, 0.08, 0.20), Vector3(0.2, 0.0, 0.95), HOLD],
				_rest_key(0.75),
			]
		&"dragon":
			return _dragon_keys()
	return []


## The dragon: turned over and driven into the floor, twisted like a key, torn out; one hand sends the dragon
## off while the other keeps the blade ready; two cuts on the way up, a moment of hanging, and the last cut.
## The point always passes beside the line of the forearm, where a wrist would have to flip.
static func _dragon_keys() -> Array:
	var up := HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP
	var strike := up + HanzWeapon.DRAGON_CLIMB
	return [
		sword_key(0.0, REST_POS, REST_ROT, _held),
		[0.05, Vector3(0.20, -0.10, -0.45), Vector3(0.22, 0.80, -0.55), Vector3(0.0, -0.6, -0.8)],
		[0.11, Vector3(0.17, 0.02, -0.45), Vector3(0.42, 0.02, -0.90), Vector3(0.0, -1.0, 0.0)],
		[0.17, Vector3(0.07, 0.10, -0.45), Vector3(0.04, -0.93, -0.36), Vector3(0.0, -0.4, 0.93)],
		[0.235, Vector3(0.05, -0.19, -0.55), Vector3(0.02, -0.96, -0.28), Vector3(0.0, -0.3, 0.95), HOLD],
		[0.30, Vector3(0.05, -0.18, -0.55), Vector3(0.05, -0.96, -0.27), Vector3(0.25, -0.3, 0.92)],
		[0.40, Vector3(0.06, -0.21, -0.53), Vector3(-0.03, -0.96, -0.29), Vector3(0.95, -0.1, 0.30), HOLD],
		[0.475, Vector3(0.15, -0.06, -0.60), Vector3(0.10, -0.05, -1.0), Vector3(0.35, 0.92, 0.0)],
		[0.545, Vector3(0.24, 0.12, -0.47), Vector3(0.16, 0.96, 0.10), Vector3(0.1, 0.1, 1.0)],
		[0.67, Vector3(0.45, -0.03, -0.39), Vector3(0.55, 0.74, 0.34), Vector3(-0.3, -0.2, 0.9)],
		[0.82, Vector3(0.47, -0.07, -0.38), Vector3(0.52, 0.80, 0.28), Vector3(-0.3, -0.2, 0.9)],
		# Low to the right hip, then up across.
		[up + 0.02, Vector3(0.41, -0.30, -0.40), Vector3(0.86, -0.18, 0.44), Vector3(0.1, -0.9, -0.4)],
		[up + 0.10, Vector3(0.18, -0.12, -0.58), Vector3(0.16, 0.06, -1.0), Vector3(-0.6, 0.8, 0.0)],
		[up + 0.165, Vector3(-0.03, 0.05, -0.51), Vector3(-0.42, 0.88, -0.16), Vector3(-0.8, -0.3, 0.5)],
		[up + 0.225, Vector3(-0.13, 0.03, -0.44), Vector3(-0.80, 0.56, 0.22), Vector3(0.1, -0.2, -0.95)],
		[up + 0.262, Vector3(-0.04, -0.03, -0.52), Vector3(-0.78, -0.12, -0.62), Vector3(0.6, 0.0, -0.8)],
		[up + 0.30, Vector3(0.14, -0.09, -0.58), Vector3(0.02, 0.08, -1.0), Vector3(1.0, 0.0, 0.0)],
		[up + 0.365, Vector3(0.42, -0.07, -0.46), Vector3(0.92, 0.18, -0.30), Vector3(0.3, 0.1, 0.95)],
		# Weightless: the blade floats up over the shoulder.
		[up + 0.45, Vector3(0.40, 0.08, -0.37), Vector3(0.46, 0.78, 0.42), Vector3(-0.3, 0.2, -0.92)],
		[strike - 0.095, Vector3(0.35, 0.13, -0.34), Vector3(0.32, 0.78, 0.54), Vector3(-0.35, 0.35, -0.87)],
		[strike, Vector3(0.17, -0.13, -0.59), Vector3(0.06, 0.10, -1.0), Vector3(-0.72, -0.70, 0.0)],
		[strike + 0.055, Vector3(-0.08, -0.30, -0.50), Vector3(-0.80, -0.42, -0.45), Vector3(-0.35, -0.55, 0.75)],
		[strike + 0.12, Vector3(-0.18, -0.35, -0.42), Vector3(-0.95, -0.34, 0.18), Vector3(0.2, -0.35, 0.92)],
		[strike + 0.20, Vector3(-0.15, -0.33, -0.42), Vector3(-0.94, -0.24, 0.10), Vector3(0.1, -0.35, 0.92)],
		[strike + 0.275, Vector3(-0.02, -0.27, -0.43), Vector3(-0.86, 0.50, 0.06), Vector3(0.0, -0.2, 0.95)],
		sword_key(strike + 0.35, REST_POS, REST_ROT, _held),
	]


## 0 to 1: the left hand is off the grip and points the dragon at its prey.
func _sending() -> float:
	if _gesture != &"dragon":
		return 0.0
	var up := HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP
	return smoothstep(0.50, 0.66, _gesture_time) * (1.0 - smoothstep(up - 0.10, up + 0.045, _gesture_time))


## Open palm towards the prey, thrust out, then closed to a fist and torn back.
func _sending_hand() -> Transform3D:
	var time := _gesture_time
	var out := smoothstep(0.54, 0.68, time)
	var pull := smoothstep(0.76, 0.86, time)
	var fingers := Vector3(0.10, 0.94, -0.36).lerp(Vector3(0.25, 0.45, -0.86), pull).normalized()
	var back := Vector3(-0.05, 0.36, 0.93)
	back = (back - fingers * back.dot(fingers)).normalized()
	var at := Vector3(-0.26, -0.20, -0.42).lerp(Vector3(-0.17, -0.05, -0.66), out).lerp(Vector3(-0.24, -0.20, -0.46), pull)
	at += Vector3(sin(_idle_time * 71.0), cos(_idle_time * 63.0), 0.0) * 0.0035 * out * (1.0 - pull)
	return Transform3D(Basis(back.cross(-fingers), back, -fingers), at)


func _extra_gesture(time: float, hands: Array[Vector3]) -> Array[Vector3]:
	var cuts := _sword_keys()
	if not cuts.is_empty():
		var cut := _guided(time, sword_pose(cuts, time, _held))
		if _gesture == &"dragon":
			# The floor does not let go easily.
			var strain := smoothstep(0.24, 0.30, time) * (1.0 - smoothstep(0.40, 0.44, time))
			cut[0] += Vector3(sin(time * 96.0), sin(time * 83.0 + 1.0), 0.0) * 0.005 * strain
		return [hands[0], hands[1], cut[0], cut[1]]
	var right: Array = []
	match _gesture:
		&"guard":
			var held := _guard_pose()
			right = [
				[0.0, REST_POS, REST_ROT, HOLD],
				[0.18, held[0], held[1], HOLD],
				[0.25, held[0], held[1], HOLD],
				[0.5, REST_POS, REST_ROT, HOLD],
			]
		_:
			return hands
	var pose := sample_keys(right, time)
	if _gesture == &"guard":
		# Gives way to the blow for a moment.
		var jolt := exp(-_parry_time * 10.0) * smoothstep(0.02, 0.06, _parry_time)
		pose[0] += Vector3(sin(_idle_time * 2.1) * 0.008, sin(_idle_time * 2.9) * 0.007, 0.09 * jolt)
		pose[1] += Vector3(0.22 * jolt, sin(_idle_time * 1.7) * 0.04, sin(_idle_time * 2.1) * 0.04)
	return [hands[0], hands[1], pose[0], pose[1]]


## The blade goes over into the next of three guards with every blow.
func _guard_pose() -> Array[Vector3]:
	var guards: Array = [
		[Vector3(0.32, -0.25, -0.52), Vector3(0.35, 0.10, 1.00)],
		[Vector3(-0.04, -0.27, -0.52), Vector3(0.35, -0.10, -0.95)],
		[Vector3(0.38, -0.13, -0.52), Vector3(0.20, 0.05, 1.42)],
	]
	var moved := 1.0 - pow(1.0 - clampf(_parry_time / 0.12, 0.0, 1.0), 3.0)
	var from: Array = guards[(_parries + 2) % 3]
	var to: Array = guards[_parries % 3]
	if _parries == 0:
		from = to
	return [(from[0] as Vector3).lerp(to[0], moved) + Vector3(0.0, 0.0, -0.05) * sin(moved * PI), (from[1] as Vector3).lerp(to[1], moved)]


func _gesture_camera(time: float) -> Vector3:
	match _gesture:
		&"draw":
			return Vector3(-0.8, -1.8, -1.6) * sin(PI * clampf((time - 0.34) / 0.42, 0.0, 1.0))
		&"inspect":
			return Vector3(-1.8, 0.0, 0.6) * sin(PI * clampf((time - 1.50) / 0.40, 0.0, 1.0)) + Vector3(-0.9, 0.0, 0.0) * sin(PI * clampf((time - 2.96) / 0.22, 0.0, 1.0)) \
					+ Vector3(0.6, -3.0, -2.6) * sin(PI * clampf((time - 3.38) / 0.55, 0.0, 1.0))
		&"iai":
			return Vector3(-1.5, -3.0, -3.5) * sin(PI * clampf((time - 0.05) / 0.35, 0.0, 1.0))
		&"twin_cut":
			return Vector3(-3.5, 0.0, 0.0) * sin(PI * clampf((time - 0.10) / 0.22, 0.0, 1.0)) + Vector3(0.0, 3.0, 3.0) * sin(PI * clampf((time - 0.40) / 0.30, 0.0, 1.0))
		&"dragon":
			var up := HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP
			var strike := up + HanzWeapon.DRAGON_CLIMB
			# The whole body goes down with the blade and is torn up again.
			return sample_keys([
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.15, Vector3(2.6, 0.0, 0.6), Vector3.ZERO],
				[0.245, Vector3(-9.5, 0.0, -0.8), Vector3.ZERO],
				[0.29, Vector3(-7.6, 0.0, 0.4), Vector3.ZERO],
				[0.40, Vector3(-8.8, -0.6, 1.8), Vector3.ZERO, HOLD],
				[0.53, Vector3(5.4, 0.6, -1.8), Vector3.ZERO],
				[0.66, Vector3(1.2, 1.6, -2.4), Vector3.ZERO],
				[0.82, Vector3(1.8, 1.9, -2.8), Vector3.ZERO],
				[up + 0.02, Vector3(-3.0, -1.6, -1.8), Vector3.ZERO],
				[up + 0.14, Vector3(2.4, 2.2, 3.0), Vector3.ZERO],
				[up + 0.33, Vector3(0.4, -2.6, -3.4), Vector3.ZERO],
				[strike - 0.08, Vector3(3.0, -1.4, -3.8), Vector3.ZERO],
				[strike + 0.06, Vector3(-4.2, 3.4, 5.4), Vector3.ZERO],
				[strike + 0.18, Vector3(-0.8, 1.0, 1.4), Vector3.ZERO],
				[strike + 0.35, Vector3.ZERO, Vector3.ZERO, HOLD],
			], time)[0]
	return Vector3.ZERO


## The blade leaves light behind during the cuts of an ability.
func _draw_gesture_trail() -> void:
	_ability_trail.clear_surfaces()
	var cuts: Array = {&"iai": [[0.06, 0.20]], &"twin_cut": [[0.10, 0.20], [0.39, 0.52]], &"dragon": [[0.17, 0.235], [0.41, 0.55], [0.93, 1.09], [1.14, 1.28], [1.44, 1.59]],
			&"inspect": [[3.50, 3.80]]}.get(_gesture, [])
	for cut: Array in cuts:
		var gone: float = (_gesture_time - cut[1]) / TRAIL_LINGER
		if _gesture_time < cut[0] + 0.01 or gone >= 1.0:
			continue
		draw_slash(_ability_trail, _ability_trail_material, func(time: float) -> Array[PackedVector3Array]:
			var hands := _inspect_hands(time) if _gesture == &"inspect" else _extra_gesture(time, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
			return _edges_of([hands[2], hands[3]]), cut[0], minf(_gesture_time, cut[1]), 1.0 - maxf(gone, 0.0), _trail_color, cut[0] * 9.0)
