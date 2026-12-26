extends ViewmodelBase
## Foxi first-person viewmodel: bandaged fox hands, curved violet-edged kusarigama sickle,
## dynamic chain links, left-hand weight, ability gestures, and faded violet shimmer shader.

const QUICK_IMPACT := 0.08
## Longer than the cooldown: a following cut takes over from wherever the hands are.
const QUICK_DURATION := 0.68
const COMBO_SECONDS := 0.9
const HEAVY_IMPACT := 0.26
const HEAVY_DURATION := 1.15

const RIGHT_REST_POS := Vector3(0.32, -0.28, -0.44)
const RIGHT_REST_ROT := Vector3(0.12, 0.24, 0.18)
const LEFT_REST_POS := Vector3(-0.34, -0.29, -0.46)
const LEFT_REST_ROT := Vector3(0.16, -0.28, -0.22)

const FADE_SHIMMER_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded, shadows_disabled, ambient_light_disabled;

uniform vec4 core_color : source_color = vec4(0.42, 0.14, 0.84, 1.0);
uniform vec4 rim_color : source_color = vec4(0.84, 0.56, 1.00, 1.0);

varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.1);
	float wave_a = sin(v_local_pos.y * 28.0 - TIME * 7.0 + v_local_pos.x * 14.0) * 0.5 + 0.5;
	float wave_b = sin((v_local_pos.z + v_local_pos.y) * 18.0 + TIME * 4.5) * 0.5 + 0.5;
	float shimmer = smoothstep(0.55, 0.96, wave_a * 0.65 + wave_b * 0.35);
	vec3 col = mix(core_color.rgb, rim_color.rgb, clamp(fresnel * 1.15 + shimmer * 0.45, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(0.11 + fresnel * 0.52 + shimmer * 0.16, 0.08, 0.72);
}
"""

var _left_root: Node3D
var _right_root: Node3D
var _left_arm: Arm
var _right_arm: Arm
var _left_hand: ViewHand
var _right_hand: ViewHand
var _sickle_root: Node3D
var _sickle_pommel: Node3D
var _weight_pivot: Node3D
var _vanish_mask: Node3D
var _chain_mmi: MultiMeshInstance3D
var _chain_mat: ShaderMaterial

var _combo := 0
var _since_attack := 10.0
## Pose at the start of a quick cut, so that cuts flow into each other.
var _from_hand := Transform3D(Basis.from_euler(RIGHT_REST_ROT), RIGHT_REST_POS)
var _from_sickle := Transform3D.IDENTITY

## Seconds of the hook gesture: the sickle is far out, and on its way back.
const HOOK_OUT := 0.34
const HOOK_BACK := 0.38
var _hook_state := 0
var _hook_pull := 0.0
var _faded := false
var _fade_material: ShaderMaterial
var _original_materials: Array[Material] = []


func play_attack(heavy: bool) -> void:
	_ensure_built()
	_combo = (_combo + 1) % 3 if _since_attack < COMBO_SECONDS else 0
	_since_attack = 0.0
	_from_hand = _right_root.transform
	_from_sickle = _sickle_root.transform
	super(heavy)


## 0 the sickle is in the hand, 1 it flies in the world, 2 it has caught something.
func set_hook(state: int) -> void:
	if state == _hook_state:
		return
	var was := _hook_state
	_hook_state = state
	if state > 0 and _gesture != &"hook" and not _attack_active:
		_ensure_built()
		_flow_on(0.10)
		_gesture = &"hook"
		_gesture_length = 0.6
	if _gesture != &"hook":
		return
	if was > 0 and _gesture_time < HOOK_OUT - 0.01:
		# A short throw is over before the arm is out: it finishes its way and comes back by itself.
		# The next throw, which may already be aimed, keeps waiting for its own release.
		if state == 0 and is_equal_approx(_gesture_hold, HOOK_OUT):
			_gesture_hold = -1.0
		return
	if state > 0:
		_gesture_time = clampf(_gesture_time, 0.0, HOOK_OUT)
		_gesture_hold = HOOK_OUT
	else:
		_gesture_time = HOOK_BACK
		_gesture_hold = -1.0


## World position of the fist that holds the chain.
func hook_hand() -> Vector3:
	return _right_hand.global_position


## Plane of a combo cut: where it starts, and the direction it passes in front.
func _cut_plane() -> Array[Vector3]:
	match _combo:
		0:
			# From the right over the top to the left; the arc faces the eye.
			return [Vector3(0.96, 0.10, -0.1).normalized(), Vector3(0.0, 0.80, -0.60).normalized()]
		1:
			# Low left back up to the right.
			return [Vector3(-0.95, -0.25, -0.1).normalized(), Vector3(0.10, 0.70, -0.70).normalized()]
	# Down across the picture from high right.
	return [Vector3(0.62, 0.78, 0.0).normalized(), Vector3(-0.62, 0.42, -0.66).normalized()]


## Angle along the cut: 0 at its start, PI / 2 straight ahead.
func _cut_angle(time: float) -> float:
	if time <= QUICK_IMPACT:
		return lerpf(-0.45, PI * 0.5, pow(clampf(time / QUICK_IMPACT, 0.0, 1.0), 1.3))
	if _connected:
		# Thrown back by the hit.
		return PI * 0.5 - 1.15 * sin(clampf((time - QUICK_IMPACT) / 0.26, 0.0, 1.0) * PI * 0.5)
	return PI * 0.5 + 1.75 * (1.0 - pow(1.0 - clampf((time - QUICK_IMPACT) / 0.20, 0.0, 1.0), 1.8))


## Hand and sickle during a quick cut. The sickle slips out on its chain, sweeps a
## wide arc, then spins back into the hand.
func _quick_cut(time: float, flowing := true) -> Array[Transform3D]:
	var plane := _cut_plane()
	var angle := _cut_angle(time)
	var out := plane[0] * cos(angle) + plane[1] * sin(angle)
	var ahead := (plane[1] * cos(angle) - plane[0] * sin(angle)).normalized()
	var slip := smoothstep(0.0, QUICK_IMPACT * 0.9, time) * (1.0 - smoothstep(0.22, 0.42, time))
	var hand_at := Vector3(0.10, -0.36, -0.50) + Vector3(out.x * 0.30, out.y * 0.16, out.z * 0.14)
	var hand := Transform3D(Basis.looking_at(out, Vector3.UP if absf(out.y) < 0.95 else Vector3.BACK), hand_at)
	var sickle := Transform3D(Basis(out.cross(-ahead), out, -ahead).orthonormalized(),
			hand_at + out * lerpf(0.02, 0.24, slip))

	var rest_hand := Transform3D(Basis.from_euler(RIGHT_REST_ROT), RIGHT_REST_POS)
	var rest_sickle := _held_sickle(rest_hand)
	# Twirl around the finger on the way home.
	var home := smoothstep(0.19, 0.55, time)
	var twirl := Basis(Vector3.RIGHT, -TAU * (2.0 if _combo == 2 else 1.0) * (1.0 - pow(1.0 - home, 1.6)))
	hand = hand.interpolate_with(rest_hand, home)
	sickle = Transform3D(sickle.basis.slerp(rest_sickle.basis, home) * twirl, sickle.origin.lerp(rest_sickle.origin, home))
	var enter := smoothstep(0.0, 0.03, time) if flowing else 1.0
	return [_from_hand.interpolate_with(hand, enter), _from_sickle.interpolate_with(sickle, enter)]


func _held_sickle(hand: Transform3D) -> Transform3D:
	return Transform3D(hand.basis * Basis.from_euler(Vector3(-0.24, 0.18, -0.18)), hand * Vector3(0.0, 0.035, -0.055))


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_impact_time(heavy: bool) -> float:
	return HEAVY_IMPACT if heavy else QUICK_IMPACT


func _get_equip_duration() -> float:
	return 0.6


func _get_inspect_duration() -> float:
	return 4.3


## Moments of the inspection: the ring slips onto the finger, the grip is back in the fist, the finger lies on the
## edge, flicks it, the sickle is thrown and caught.
const RING_ON := 0.36
const RING_OFF := 1.42
const TOUCH := 2.02
const FLICK := 2.52
const THROW := 2.98
const CATCH := 3.60
const RING_TURNS := 3.0
## Middle of the pommel ring and centre of mass, in the space of the sickle.
const RING := Vector3(0.0, -0.188, 0.0)
const BALANCE := Vector3(0.0, 0.13, -0.07)
const GRIP := Vector3(0.0, -0.01, 0.0)
const GRIP_RADIUS := 0.0225
const FIST: Array = [0.93, 0.92, 0.98, 1.0, 1.03]
const OPEN: Array = [0.12, 0.10, 0.16, 0.24, 0.34]
const SPREAD: Array = [0.0, 0.05, 0.04, 0.08, 0.14]
const SHOULDER := Vector3(0.46, -0.42, 0.24)
const ELBOW := Vector3(0.75, -1.0, 0.0)
const PALM := Vector3(0.0, -0.016, -0.052)


## 0 to 1: the sickle hangs on the index finger instead of lying in the fist.
func _on_ring(time: float) -> float:
	return smoothstep(RING_ON - 0.12, RING_ON + 0.03, time) * (1.0 - smoothstep(RING_OFF - 0.06, RING_OFF + 0.08, time))


## Angle of the sickle around the finger. It gets going, falls faster than it climbs, and ends upright.
func _ring_angle(time: float) -> float:
	var u := clampf((time - RING_ON + 0.06) / (RING_OFF - RING_ON + 0.02), 0.0, 1.0)
	var turned := TAU * RING_TURNS * lerpf(u, smoothstep(0.0, 1.0, u), 0.75)
	return turned - 0.42 * sin(turned) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.88, 1.0, u))


## The right hand of the inspection: every round of the ring gets its push from the wrist, the caught weight tears
## the arm down, the fist turns the edge to the other hand, sinks deep and throws.
func _inspect_right(time: float) -> Transform3D:
	return HandAct.hand([
		[0.0, Vector3(0.36, -0.34, -0.35), Vector3(8.0, 0.0, 70.0), HOLD],
		[0.15, Vector3(0.34, -0.38, -0.40), Vector3(-28.0, -20.0, 60.0), HOLD],
		[RING_ON, Vector3(0.27, -0.22, -0.51), Vector3(18.0, 6.0, 88.0)],
		[0.56, Vector3(0.22, -0.18, -0.55), Vector3(-2.0, -30.0, 94.0)],
		[0.78, Vector3(0.13, -0.21, -0.55), Vector3(14.0, -28.0, 110.0)],
		[1.00, Vector3(0.16, -0.17, -0.56), Vector3(-12.0, -34.0, 114.0)],
		[1.24, Vector3(0.25, -0.20, -0.54), Vector3(12.0, -20.0, 98.0)],
		[RING_OFF, Vector3(0.26, -0.21, -0.51), Vector3(6.0, -8.0, 92.0)],
		[1.55, Vector3(0.27, -0.33, -0.46), Vector3(-28.0, -14.0, 78.0)],
		[1.96, Vector3(0.25, -0.27, -0.47), Vector3(-40.0, -4.0, 92.0), HOLD],
		[FLICK, Vector3(0.24, -0.25, -0.46), Vector3(-46.0, 0.0, 100.0), HOLD],
		[2.84, Vector3(0.28, -0.39, -0.43), Vector3(-32.0, -18.0, 84.0), HOLD],
		[THROW, Vector3(0.24, -0.21, -0.53), Vector3(26.0, 8.0, 104.0)],
		[3.11, Vector3(0.23, -0.14, -0.55), Vector3(42.0, 4.0, 126.0)],
		[3.42, Vector3(0.24, -0.19, -0.52), Vector3(22.0, 0.0, 114.0)],
		[CATCH, Vector3(0.25, -0.23, -0.50), Vector3(6.0, -4.0, 94.0)],
		[3.72, Vector3(0.28, -0.37, -0.44), Vector3(-30.0, -18.0, 74.0)],
		[3.98, Vector3(0.36, -0.31, -0.38), Vector3(16.0, 4.0, 72.0)],
		[4.3, Vector3(0.36, -0.34, -0.35), Vector3(8.0, 0.0, 70.0), HOLD],
	], time, 1.0, 1.0, _right_arm, SHOULDER, ELBOW)


## The left hand gives chain and comes to the blade. The right one is led, see `_inspect_right`.
func _inspect_hands(time: float) -> Array[Vector3]:
	var left := sample_keys([
		[0.0, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
		# Gives chain, and stays out of the way of the blade.
		[0.40, Vector3(-0.43, -0.37, -0.42), Vector3(0.05, -0.18, -0.30)],
		[1.10, Vector3(-0.44, -0.35, -0.42), Vector3(0.12, -0.22, -0.36)],
		[1.56, Vector3(-0.35, -0.33, -0.44), Vector3(0.05, -0.24, -0.24)],
		[1.84, Vector3(-0.30, -0.20, -0.44), Vector3(0.42, -0.34, -0.30)],
		[2.72, Vector3(-0.35, -0.24, -0.43), Vector3(0.30, -0.30, -0.34)],
		[3.10, Vector3(-0.33, -0.27, -0.47), Vector3(0.30, -0.30, -0.26)],
		[3.72, Vector3(-0.35, -0.33, -0.45), Vector3(0.06, -0.26, -0.24)],
		[4.3, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
	], time)
	return [left[0], left[1], RIGHT_REST_POS, RIGHT_REST_ROT]


## The sickle during the inspection, as the leading hand carries it.
func _inspect_sickle(time: float) -> Transform3D:
	var fist := HandAct.in_fist(1.0, 1.0, GRIP_RADIUS, GRIP)
	if time > THROW and time < CATCH:
		return HandAct.thrown(_inspect_right(THROW) * fist, _inspect_right(CATCH) * fist, BALANCE,
				(time - THROW) / (CATCH - THROW), Vector3(-0.03, 0.40, -0.20), -2.0)
	if time > FLICK:
		# Hums from the flick.
		fist.basis = fist.basis * Basis(Vector3.UP, 0.085 * sin((time - FLICK) * 88.0) * exp(-(time - FLICK) * 9.0))
	var ring := _on_ring(time)
	if ring > 0.0:
		fist = fist.interpolate_with(HandAct.on_ring(1.0, 1.0, RING, _ring_angle(time)), ring)
	return _inspect_right(time) * fist


## Puts the right hand and the sickle of the inspection.
func _pose_inspection() -> void:
	var time := _gesture_time
	var held := _held_sickle(_right_root.transform)
	var at := held * GRIP
	var elbow := (at + SHOULDER) * 0.5 + ELBOW.normalized() * 0.22
	var usual := _right_hand.grip_pose(at, held.basis.y, elbow - at, GRIP_RADIUS)
	var led := _inspect_right(time)
	var ring := _on_ring(time)
	var flying := smoothstep(THROW - 0.02, THROW + 0.01, time) * (1.0 - smoothstep(CATCH - 0.02, CATCH + 0.02, time))
	var sickle := _lead_hand(_right_hand, _right_arm, usual, held, led, led.affine_inverse() * _inspect_sickle(time),
			smoothstep(0.0, 0.14, time) * (1.0 - smoothstep(3.95, 4.3, time)), 1.0 - maxf(minf(ring * 3.0, 1.0), flying), GRIP, GRIP_RADIUS, SHOULDER, ELBOW)
	_right_hand.set_goal(HandAct.fingers([[0.0, FIST], [RING_ON - 0.18, FIST], [RING_ON - 0.06, OPEN], [RING_ON + 0.10, SPREAD],
			[RING_OFF - 0.10, SPREAD], [RING_OFF + 0.02, FIST], [THROW - 0.03, FIST], [THROW + 0.04, SPREAD],
			[CATCH - 0.06, OPEN], [CATCH + 0.02, FIST], [4.3, FIST]], time), maxf(ring, flying))
	_sickle_root.transform = sickle
	_shown[2] = sickle


## Fingertip of the left hand on the edge: from the root of the blade out to its point.
func _touch_edge(sickle: Transform3D) -> Transform3D:
	var time := _gesture_time
	var along := smoothstep(TOUCH - 0.06, FLICK, time)
	var way: Array[Vector3] = [Vector3(0.0, 0.176, -0.05), Vector3(0.0, 0.218, -0.17), Vector3(0.0, 0.176, -0.30)]
	var edge := way[0].lerp(way[1], along).lerp(way[1].lerp(way[2], along), along)
	var turn := Basis.from_euler(Vector3(0.62, -0.62 + 0.30 * along, -0.50))
	# The index finger, slightly bent.
	return Transform3D(turn, sickle * edge - turn * Vector3(0.032, -0.030, -0.118))


## Switches hands, sleeves, sickle, weight, and chain to a mostly transparent violet shimmer.
func set_faded(on: bool) -> void:
	_ensure_built()
	if _faded == on:
		return
	_faded = on
	_apply_fade_state()


func _apply_fade_state() -> void:
	for i in _meshes.size():
		if _faded:
			_meshes[i].material_override = _fade_material
		else:
			_meshes[i].material_override = _original_materials[i]
	if _chain_mmi != null:
		_chain_mmi.material_override = _fade_material if _faded else _chain_mat


func _build_viewmodel(rig_root: Node3D) -> void:
	var fur_orange := _register_material(ToonMaterial.create(Color(0.95, 0.43, 0.13), 0.007, 0.0, 0.24, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(fur_orange, ToonMaterial.Kind.FUR, 0.012)
	ToonMaterial.with_shadow_tint(fur_orange, Color(0.48, 0.24, 0.44), 0.10)

	var dark_paw := _register_material(ToonMaterial.create(Color(0.18, 0.13, 0.24), 0.006, 0.0, 0.20, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(dark_paw, ToonMaterial.Kind.HIDE)
	var bandage := _register_material(ToonMaterial.create(Color(0.92, 0.87, 0.78), 0.006, 0.0, 0.18, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(bandage, ToonMaterial.Kind.LINEN)
	ToonMaterial.with_shadow_tint(bandage, Color(0.54, 0.46, 0.64), 0.09)

	var violet := _register_material(ToonMaterial.create(Color(0.48, 0.20, 0.78), 0.007, 0.0, 0.22, Color.BLACK, 0.0, 0.0))
	ToonMaterial.dress(violet, ToonMaterial.Kind.VELVET)
	var gold := _register_material(ToonMaterial.create_metal(Color(1.00, 0.78, 0.20), 0.006, 0.0))
	var glow := _register_material(ToonMaterial.create_emissive(
		Color(0.82, 0.44, 1.00), Color(0.74, 0.26, 1.00), 1.60, 0.005, 0.0
	))
	_chain_mat = _register_material(ToonMaterial.create_metal(Color(0.38, 0.39, 0.52), 0.005, 0.0))

	_fade_material = ShaderMaterial.new()
	_fade_material.shader = Shader.new()
	_fade_material.shader.code = FADE_SHIMMER_SHADER

	_trail_color = Color(0.80, 0.42, 1.00)

	_left_root = Node3D.new()
	_right_root = Node3D.new()
	_left_hand = _build_hand(rig_root, -1.0, fur_orange, dark_paw, bandage, gold, glow)
	_right_hand = _build_hand(rig_root, 1.0, fur_orange, dark_paw, bandage, gold, glow)
	rig_root.add_child(_left_root)
	rig_root.add_child(_right_root)

	_left_arm = _build_arm(rig_root, fur_orange, bandage, dark_paw, violet, gold)
	_right_arm = _build_arm(rig_root, fur_orange, bandage, dark_paw, violet, gold)

	# Sickle mounted directly under rig_root so it follows right hand cleanly OR flings/whirls freely.
	_sickle_root = Node3D.new()
	_sickle_root.name = "SickleRoot"
	rig_root.add_child(_sickle_root)

	var sickle := FoxiWeapon.build_sickle(_materials, _meshes, 0.46, 0.0)
	sickle.scale = Vector3.ONE * 0.88
	_disable_shadows_recursive(sickle)
	_sickle_root.add_child(sickle)

	_sickle_pommel = Node3D.new()
	_sickle_pommel.name = "SicklePommel"
	_sickle_pommel.position = Vector3(0.0, -0.190, 0.0)
	_sickle_root.add_child(_sickle_pommel)

	# Left-hand counterweight hanging gracefully below left grip.
	_weight_pivot = Node3D.new()
	_weight_pivot.name = "WeightPivot"
	_weight_pivot.position = Vector3(0.015, -0.062, -0.064)
	_left_root.add_child(_weight_pivot)

	var weight := FoxiWeapon.build_weight(_materials, _meshes, 0.44, 0.0)
	weight.scale = Vector3.ONE * 0.82
	_disable_shadows_recursive(weight)
	_weight_pivot.add_child(weight)

	# Sculpted fox half-mask facing +Z toward the eye, held by left hand during `vanish`.
	_vanish_mask = FoxiWeapon.build_half_mask(dark_paw, gold, glow, _meshes)
	_vanish_mask.position = Vector3(0.020, 0.032, -0.088)
	_vanish_mask.rotation_degrees = Vector3(-16.0, 12.0, -8.0)
	_vanish_mask.scale = Vector3.ONE * 1.15
	_vanish_mask.visible = false
	_disable_shadows_recursive(_vanish_mask)
	_left_root.add_child(_vanish_mask)

	_chain_mmi = FoxiWeapon.create_chain(rig_root, 34, _chain_mat, "KusarigamaChain", false)

	_original_materials.clear()
	for mi in _meshes:
		_original_materials.append(mi.material_override)
	if _faded:
		_apply_fade_state()


func _build_arm(
	rig_root: Node3D,
	fur_orange: Material,
	bandage: Material,
	dark_cloth: Material,
	violet: Material,
	gold: Material
) -> Arm:
	var arm := Arm.new()
	arm.forearm_length = 0.40
	arm.upper_length = 0.48
	rig_root.add_child(arm.forearm)
	rig_root.add_child(arm.upper)

	var turn := Vector3(90.0, 0.0, 0.0)

	# Forearm orange fur stays strictly inside the bandage core (zero poke-through!), emerging only near elbow.
	var forearm_fur := ToonSculpt.cached("foxi_vm_forearm_fur_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.036, 0.036, -0.02, 0.0, 0.84],
			[0.042, 0.042,  0.26, 0.0, 0.94],
			[0.056, 0.056,  0.31, 0.0, 1.04],
			[0.054, 0.054,  0.41, 0.0, 0.92],
		], 12, true, true, 0.02, 3.0, 0.0, 0.92)
	)
	_add_part(arm.forearm, forearm_fur, fur_orange, "ForearmFur", Vector3.ZERO, turn)

	# Crisp 3D helical linen wrist & forearm bandages + loose cuff ridge!
	var forearm_wrap := FoxiWeapon.merge_cached("foxi_vm_forearm_wrap_v2", func() -> Array:
		var wrap := ToonSculpt.helical_wrap(0.01, 0.295, 0.046, 0.060, 6.5, 0.0044, 12, 4, Vector2.ONE, 0.56)
		var cuff := ToonSculpt.sculpted_lathe([
			[0.047, 0.047, 0.000, 0.0, 0.86],
			[0.057, 0.057, 0.024, 0.0, 1.08],
			[0.050, 0.050, 0.048, 0.0, 0.90],
		], 12, true, true, 0.0, 2.0, 0.0, 0.52)
		var knot_tail := ToonSculpt.pleated_ribbon(0.032, 0.018, 0.115, 0.009, 1, 0.004, 0.005, 0.0, 0.44)
		return [
			[wrap, Transform3D.IDENTITY],
			[cuff, Transform3D.IDENTITY],
			[knot_tail, FoxiWeapon.xform(Vector3(0.0, 0.082, -0.052), Vector3(-54.0, 0.0, 0.0))],
		]
	)
	_add_part(arm.forearm, forearm_wrap, bandage, "ForearmBandage", Vector3.ZERO, turn)

	# Gold trickster wrist charm ring + tiny hanging bell on forearm.
	var wrist_gold := FoxiWeapon.merge_cached("foxi_vm_wrist_gold_v2", func() -> Array:
		var ring := ToonSculpt.sculpted_lathe([
			[0.054, 0.054, 0.050, 0.0, 0.86],
			[0.062, 0.062, 0.062, 0.0, 1.10],
			[0.054, 0.054, 0.074, 0.0, 0.86],
		], 12, true, true, 0.0, 2.0, 0.0, 0.48)
		var bell := ToonSculpt.sculpted_lathe([
			[0.007, 0.007, -0.016, 0.0, 0.86],
			[0.016, 0.016,  0.000, 0.0, 1.08],
			[0.007, 0.007,  0.016, 0.0, 0.86],
		], 8, true, true, 0.0, 2.0, 0.0, 0.40)
		return [
			[ring, Transform3D.IDENTITY],
			[bell, FoxiWeapon.xform(Vector3(0.0, 0.062, -0.068))],
		]
	)
	_add_part(arm.forearm, wrist_gold, gold, "WristCharm", Vector3.ZERO, turn)

	# Detailed upper arm: orange fur elbow joint transitioning into dark stealth sleeve & violet trim!
	var upper_fur := ToonSculpt.cached("foxi_vm_upper_fur_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.044, 0.044, -0.04, 0.0, 0.82],
			[0.058, 0.058,  0.02, 0.0, 0.96],
			[0.064, 0.064,  0.14, 0.0, 1.02],
		], 12, true, true, 0.02, 2.0, 0.0, 0.88)
	)
	_add_part(arm.upper, upper_fur, fur_orange, "UpperArmFur", Vector3.ZERO, turn)

	var upper_sleeve := ToonSculpt.cached("foxi_vm_upper_sleeve_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.064, 0.064, 0.11, 0.0, 0.84],
			[0.076, 0.076, 0.18, 0.0, 1.02],
			[0.084, 0.084, 0.44, 0.0, 1.00],
			[0.082, 0.082, 0.78, 0.0, 0.88],
		], 12, true, true, 0.025, 4.0, 0.0, 0.86)
	)
	_add_part(arm.upper, upper_sleeve, dark_cloth, "UpperSleeve", Vector3.ZERO, turn)

	var sleeve_trim := ToonSculpt.cached("foxi_vm_sleeve_trim_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.069, 0.069, 0.115, 0.0, 0.86],
			[0.082, 0.082, 0.155, 0.0, 1.08],
			[0.074, 0.074, 0.195, 0.0, 0.90],
		], 12, true, true, 0.0, 2.0, 0.0, 0.52)
	)
	_add_part(arm.upper, sleeve_trim, violet, "SleeveCapeTrim", Vector3.ZERO, turn)

	return arm


func _build_hand(
	rig_root: Node3D,
	side: float,
	fur_orange: Material,
	dark_paw: Material,
	bandage: Material,
	gold: Material,
	glow: Material
) -> ViewHand:
	var hand := ViewHand.new()
	rig_root.add_child(hand)
	hand.build(side, _add_part, fur_orange, fur_orange, dark_paw)
	var tuft := ToonSculpt.fur_tuft_cluster(3, 0.052, 0.014, 28.0, 0.01, 0.36)
	_add_part(hand.palm, tuft, fur_orange, "BackTuft", Vector3(0.0, 0.018, 0.028), Vector3(76.0, 0.0, 0.0))
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.095, 0.046, 0.040), 0.028), bandage, "PalmBandage", Vector3(0.0, 0.0, 0.002))
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.034, 0.012, 0.026), 0.008), gold, "HandCharm", Vector3(0.0, 0.024, 0.002))
	_add_part(hand.palm, ToonMesh.beveled_box(Vector3(0.018, 0.010, 0.014), 0.006), glow, "HandGem", Vector3(0.0, 0.029, 0.002))
	return hand


## Right-hand position and rotation during quick and heavy attacks.
func _right_attack_pose(time: float) -> Array[Vector3]:
	var keys: Array
	if _attack_heavy:
		var contact := [HEAVY_IMPACT, Vector3(0.18, -0.14, -0.60), Vector3(-0.58, 0.08, -0.16)]
		if time <= HEAVY_IMPACT:
			keys = [
				[0.0, RIGHT_REST_POS, RIGHT_REST_ROT, HOLD],
				[0.14, Vector3(0.50, 0.08, -0.28), Vector3(0.64, -0.45, -0.42), HOLD],
				[0.20, Vector3(0.36, 0.00, -0.50), Vector3(-0.16, -0.15, -0.22)],
				contact,
			]
		elif _connected:
			keys = [
				contact,
				[0.36, Vector3(0.26, -0.18, -0.42), Vector3(0.30, -0.14, 0.16)],
				[0.52, Vector3(0.42, -0.22, -0.32), Vector3(0.55, -0.30, 0.38), HOLD],
				[0.84, Vector3(0.26, -0.18, -0.48), Vector3(-0.12, 0.20, 0.08)],
				[HEAVY_DURATION, RIGHT_REST_POS, RIGHT_REST_ROT, HOLD],
			]
		else:
			keys = [
				contact,
				[0.36, Vector3(0.16, -0.20, -0.58), Vector3(-0.52, 0.12, -0.12), HOLD],
				[0.54, Vector3(0.42, -0.24, -0.34), Vector3(0.48, -0.25, 0.32)],
				[0.88, Vector3(0.28, -0.20, -0.48), Vector3(-0.08, 0.22, 0.12)],
				[HEAVY_DURATION, RIGHT_REST_POS, RIGHT_REST_ROT, HOLD],
			]
	else:
		return [RIGHT_REST_POS, RIGHT_REST_ROT]
	return _swing_pose(keys, time)


func _left_attack_pose(time: float) -> Array[Vector3]:
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
			[0.14, Vector3(-0.22, -0.22, -0.52), Vector3(0.45, -0.10, -0.32), HOLD],
			[HEAVY_IMPACT, Vector3(-0.18, -0.20, -0.56), Vector3(0.32, 0.05, -0.24)],
			[0.44, Vector3(-0.36, -0.26, -0.32), Vector3(0.62, -0.35, -0.45), HOLD],
			[0.82, Vector3(-0.28, -0.24, -0.46), Vector3(0.28, -0.24, -0.26)],
			[HEAVY_DURATION, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
		]
	else:
		var side := float(_attack_hand)
		keys = [
			[0.0, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
			[QUICK_IMPACT, Vector3(-0.50, -0.20 + 0.06 * side, -0.36), Vector3(0.30, -0.60, -0.55 * side)],
			[0.24, Vector3(-0.40, -0.36, -0.52), Vector3(-0.20, -0.10, 0.30 * side)],
			[QUICK_DURATION, LEFT_REST_POS, LEFT_REST_ROT, HOLD],
		]
	return sample_keys(keys, time)


## Computes sickle transform in rig space at any attack `time` (shared by posing and blade trails).
func _sickle_attack_transform(time: float, right_pose: Array[Vector3]) -> Transform3D:
	var hand_xf := Transform3D(Basis.from_euler(right_pose[1]), right_pose[0])
	var held_basis := hand_xf.basis * Basis.from_euler(Vector3(-0.24, 0.18, -0.18))
	var held_pos := hand_xf * Vector3(0.0, 0.035, -0.055)
	if not _attack_heavy:
		return _quick_cut(time)[1]
	# One turn around the finger before the throw.
	held_basis = held_basis * Basis(Vector3.RIGHT, TAU * smoothstep(0.0, 0.14, time))

	# Heavy fling: smooth launch 0.14..0.26 straight down -Z so sickle bites clearly on screen,
	# taut tug/recoil on hit, snappy yank back into right hand!
	var fling_out := 0.0
	var hook_pitch := 0.0
	var reach_z := 2.25 if _connected else 2.65

	if time < 0.14:
		fling_out = 0.0
	elif time <= HEAVY_IMPACT:
		var s := ease((time - 0.14) / (HEAVY_IMPACT - 0.14), 0.38)
		fling_out = s
		hook_pitch = lerpf(0.35, -0.68, s)
	elif _connected:
		if time < 0.38:
			var b := (time - HEAVY_IMPACT) / 0.12
			fling_out = 1.0 - sin(b * PI) * 0.16
			hook_pitch = -0.68 + 0.58 * sin(b * PI)
		elif time < 0.84:
			var yk := ease((time - 0.38) / 0.46, 0.62)
			fling_out = 1.0 - yk
			hook_pitch = -0.68 - yk * TAU * 1.15
		else:
			fling_out = 0.0
	else:
		if time < 0.36:
			var ov := (time - HEAVY_IMPACT) / 0.10
			fling_out = 1.0 + sin(ov * PI) * 0.08
			hook_pitch = -0.68 - 0.25 * ov
		elif time < 0.88:
			var yk := ease((time - 0.36) / 0.52, 0.68)
			fling_out = 1.0 - yk
			hook_pitch = -0.93 - yk * TAU * 1.15
		else:
			fling_out = 0.0

	if fling_out <= 0.001:
		return Transform3D(held_basis, held_pos)

	# Offset slightly right/down of crosshair and angle blade slightly sideways so the glowing violet crescent reads clearly!
	var target := Vector3(0.08, -0.06, -reach_z)
	var pos := held_pos.lerp(target, fling_out)
	var rot_basis := Basis.from_euler(Vector3(hook_pitch, 0.58, 0.24))
	return Transform3D(held_basis.slerp(rot_basis, clampf(fling_out * 2.2, 0.0, 1.0)), pos)


func _blade_edges(time: float) -> Array[PackedVector3Array]:
	if not _attack_heavy:
		var sickle_xf := _quick_cut(time, false)[1]
		# Broad ribbon from the handle out to the tip.
		return [PackedVector3Array([sickle_xf * Vector3(0.0, 0.32, -0.16), sickle_xf * Vector3(0.0, 0.02, -0.04)])]
	var r_pose := _right_attack_pose(time)
	var sickle_xf := _sickle_attack_transform(time, r_pose)
	return [PackedVector3Array([
		sickle_xf * Vector3(0.0, 0.08, -0.40),
		sickle_xf * Vector3(0.0, 0.22, -0.06),
	])]


func _camera_pose(time: float) -> Vector3:
	# The body follows the direction of the cut.
	var lean: Vector3 = [Vector3(-1.0, 2.6, 2.8), Vector3(1.0, -2.6, -2.8), Vector3(-3.6, 0.4, 0.8)][_combo]
	var keys: Array
	if _attack_heavy:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.14, Vector3(2.4, -2.0, -2.8), Vector3.ZERO, HOLD],
			[0.26, Vector3(-4.2, 1.2, 2.2), Vector3.ZERO, HOLD],
			[0.48, Vector3(2.2, -0.8, -1.6), Vector3.ZERO],
			[0.86, Vector3(-0.8, 0.4, 0.8), Vector3.ZERO],
			[HEAVY_DURATION, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	else:
		keys = [
			[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
			[0.036, -lean * 0.5, Vector3.ZERO, HOLD],
			[0.13, lean, Vector3.ZERO, HOLD],
			[0.30, -lean * 0.22, Vector3.ZERO],
			[0.50, Vector3.ZERO, Vector3.ZERO, HOLD],
		]
	return sample_keys(keys, time)[0] * (PI / 180.0)


func _gesture_camera(time: float) -> Vector3:
	var keys: Array = []
	match _gesture:
		&"inspect":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.12, Vector3(-0.7, 0.0, 0.3), Vector3.ZERO],
				[0.55, Vector3(0.5, -0.8, -1.5), Vector3.ZERO],
				[1.35, Vector3(0.3, -0.7, -1.0), Vector3.ZERO],
				[1.54, Vector3(-1.9, -0.4, 0.7), Vector3.ZERO],
				[2.05, Vector3(-0.6, 0.9, 1.6), Vector3.ZERO],
				[2.52, Vector3(-0.8, 0.7, 1.9), Vector3.ZERO],
				[2.84, Vector3(-2.0, 0.0, 0.2), Vector3.ZERO],
				# The eyes follow it up and down again.
				[3.22, Vector3(2.8, 0.2, -0.3), Vector3.ZERO],
				[3.60, Vector3(-0.4, 0.0, 0.0), Vector3.ZERO],
				[3.72, Vector3(-2.3, 0.0, 0.9), Vector3.ZERO],
				[4.3, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"decoy":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.16, Vector3(2.2, 0.0, -1.4), Vector3.ZERO, HOLD],
				[0.30, Vector3(-3.8, 0.0, 1.2), Vector3.ZERO, HOLD],
				[0.50, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"vanish":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.18, Vector3(-2.5, 2.0, -5.0), Vector3.ZERO, HOLD],
				[0.32, Vector3(-1.2, -1.2, 2.6), Vector3.ZERO],
				[0.45, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"hook":
			var enter := smoothstep(0.0, 0.14, time)
			if time <= 0.205:
				var whirl := _idle_time * 16.0
				return Vector3(sin(whirl) * 0.9, -1.6 + cos(whirl) * 0.7, -2.4 + sin(whirl) * 1.1) * enter
			keys = [
				[0.20, Vector3(0.8, -1.6, -2.4), Vector3.ZERO, HOLD],
				[0.32, Vector3(-4.8, 1.4, 2.6), Vector3.ZERO, HOLD],
				[0.60, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		&"shadow":
			keys = [
				[0.0, Vector3.ZERO, Vector3.ZERO, HOLD],
				[0.26, Vector3(3.2, 0.0, 0.0), Vector3.ZERO, HOLD],
				[0.42, Vector3(-5.2, 0.0, 2.2), Vector3.ZERO, HOLD],
				[0.58, Vector3(0.8, 0.0, -0.8), Vector3.ZERO],
				[0.80, Vector3.ZERO, Vector3.ZERO, HOLD],
			]
		_:
			return Vector3.ZERO
	return sample_keys(keys, time)[0]


func _apply_pose(delta: float) -> void:
	_since_attack += delta
	var move_blend := clampf(_smooth_speed / 1.8, 0.0, 1.0)
	var draw := _equip_left()
	_move_rig(delta, 11.5, Vector2(6.6, 6.8), 0.023, 0.34 * draw, 0.0)
	var equip_spin := 1.55 * draw

	var r_pos := RIGHT_REST_POS
	var r_rot := RIGHT_REST_ROT + Vector3(0.0, 0.0, equip_spin)
	var l_pos := LEFT_REST_POS
	var l_rot := LEFT_REST_ROT + Vector3(0.0, 0.0, -equip_spin * 0.6)

	var l_carry := _carry_hand(-1.0)
	var r_carry := _carry_hand(1.0)
	l_pos += l_carry[0]
	l_rot += l_carry[1]
	r_pos += r_carry[0]
	r_rot += r_carry[1]

	var use_custom_sickle := false
	var custom_sickle_xf := Transform3D.IDENTITY
	var chain_from_right := false
	var hide_chain := false
	var chain_sag := Vector3(0.0, -0.14 - sin(_idle_time * 3.0) * 0.015, 0.04)

	if _attack_active:
		var rp := _right_attack_pose(_attack_time)
		var lp := _left_attack_pose(_attack_time)
		r_pos = rp[0]
		r_rot = rp[1]
		if not _attack_heavy:
			var cut := _quick_cut(_attack_time)[0]
			r_pos = cut.origin
			r_rot = cut.basis.get_euler()
			chain_from_right = _attack_time > 0.03 and _attack_time < 0.42
			chain_sag = Vector3(0.0, -0.03, 0.0)
		l_pos = lp[0]
		l_rot = lp[1]
		custom_sickle_xf = _sickle_attack_transform(_attack_time, rp)
		use_custom_sickle = true
		if _attack_heavy and _attack_time >= 0.14 and _attack_time <= 0.88:
			chain_from_right = true
			chain_sag = Vector3(0.0, -0.02, 0.0)

	# --- ABILITY GESTURES ---
	_vanish_mask.visible = false
	var weight_scale := 1.0
	if _gesture != &"":
		var w := _gesture_weight(0.08, 0.14)
		var t := _gesture_time
		match _gesture:
			&"inspect":
				var shown := _inspect_hands(t)
				l_pos = shown[0]
				l_rot = shown[1]
				r_pos = shown[2]
				r_rot = shown[3]
			&"decoy":
				# Crisp two-hand fox seal center-low, then push copy straight forward!
				var push := smoothstep(0.19, 0.31, t)
				var tremor := Vector3(sin(t * 72.0), cos(t * 64.0), 0.0) * 0.005 * (1.0 - push)
				var r_seal := Vector3(0.078, -0.15, -0.44) + tremor
				var l_seal := Vector3(-0.078, -0.15, -0.44) - tremor
				var r_push := Vector3(0.18, -0.10, -0.76)
				var l_push := Vector3(-0.18, -0.10, -0.76)
				var r_gpos := r_seal.lerp(r_push, push)
				var l_gpos := l_seal.lerp(l_push, push)
				var r_grot := Vector3(0.65, 0.52, -0.58).lerp(Vector3(1.18, 0.12, -0.10), push)
				var l_grot := Vector3(0.65, -0.52, 0.58).lerp(Vector3(1.18, -0.12, 0.10), push)
				r_pos = r_pos.lerp(r_gpos, w)
				l_pos = l_pos.lerp(l_gpos, w)
				r_rot = r_rot.lerp(r_grot, w)
				l_rot = l_rot.lerp(l_grot, w)
				# Tuck sickle cleanly out to right hip during hand seal so the seal reads cleanly.
				var r_xf := Transform3D(Basis.from_euler(r_rot), r_pos)
				var seal_sickle := Transform3D(
					r_xf.basis * Basis.from_euler(Vector3(-0.95, 0.45, -0.85)),
					r_xf * Vector3(0.24 * w, -0.22 * w, 0.12 * w)
				)
				custom_sickle_xf = seal_sickle
				use_custom_sickle = true
				hide_chain = w > 0.45
			&"vanish":
				# Left hand sweeps the sculpted kitsune half-mask (glowing face visible!) across the eyes!
				_vanish_mask.visible = true
				var sweep := smoothstep(0.07, 0.30, t)
				var l_start := Vector3(-0.34, 0.04, -0.34)
				var l_mid := Vector3(-0.02, -0.04, -0.28)
				var l_end := Vector3(0.32, -0.22, -0.36)
				var l_arc := l_start.lerp(l_mid, minf(sweep * 2.0, 1.0)).lerp(l_end, maxf(sweep * 2.0 - 1.0, 0.0))
				var l_grot := Vector3(0.24, -0.32, -0.22).lerp(Vector3(0.18, 0.42, 0.30), sweep)
				l_pos = l_pos.lerp(l_arc, w)
				l_rot = l_rot.lerp(l_grot, w)
				r_pos = r_pos.lerp(Vector3(0.46, -0.40, -0.40), w)
				r_rot = r_rot.lerp(Vector3(-0.18, 0.42, 0.35), w)
				weight_scale = maxf(1.0 - w * 1.5, 0.001)
				hide_chain = true
			&"hook":
				# Continuously whirl sickle on a taut chain beside the right side of the head using `_idle_time`
				# even while `_gesture_time` is held at 0.2s, then fling straight forward after release!
				var enter := smoothstep(0.0, 0.14, t)
				var leave := 1.0 - smoothstep(0.46, 0.60, t)
				var hw := enter * leave
				var release_t := smoothstep(0.20, 0.33, t)
				var retract_t := smoothstep(0.38, 0.58, t)

				var r_whirl_hand := Vector3(0.64, 0.04, -0.52)
				var r_fling_hand := Vector3(0.18, -0.10, -0.60)
				var r_gpos := r_whirl_hand.lerp(r_fling_hand, release_t)
				var r_grot := Vector3(0.42, -0.18, -0.30).lerp(Vector3(-0.55, 0.10, -0.12), release_t)
				var l_gpos := Vector3(-0.26, -0.24, -0.50).lerp(Vector3(-0.18, -0.20, -0.56), release_t)
				var l_grot := Vector3(0.42, -0.12, -0.32)

				r_pos = r_pos.lerp(r_gpos, hw)
				r_rot = r_rot.lerp(r_grot, hw)
				l_pos = l_pos.lerp(l_gpos, hw)
				l_rot = l_rot.lerp(l_grot, hw)

				# Orient sickle radially outward from right hand so chain attaches cleanly to pommel ring!
				var spin_angle := _idle_time * 16.0
				var pivot_pt := r_pos + Vector3(0.0, -0.01, -0.06)
				var radial := Vector3(
					cos(spin_angle) * 0.22,
					sin(spin_angle) * 0.22,
					-0.14 + cos(spin_angle) * 0.08
				).normalized()
				# Short enough to leave the crosshair and the hologram free.
				var chain_len := 0.12 * enter
				var whirl_pos := pivot_pt + radial * (chain_len + 0.16)
				# Build orthonormal basis where +Y points outward along `radial` (so pommel at -Y faces hand!).
				var spin_x := radial.cross(Vector3.FORWARD).normalized()
				if spin_x.length_squared() < 0.01:
					spin_x = Vector3.RIGHT
				var spin_z := spin_x.cross(radial).normalized()
				# Face the curved blade broadside toward the camera while pommel points at hand!
				var whirl_basis := Basis(spin_z, radial, -spin_x)

				var flung_pos := Vector3(0.08, -0.05, -2.5)
				var flung_basis := Basis.from_euler(Vector3(-0.68, 0.56, 0.22))
				# The chain is out: the arm stays with it, then both hands haul it in.
				_hook_pull = lerpf(_hook_pull, 1.0 if _hook_state == 2 else 0.0, 1.0 - exp(-18.0 * delta))
				var tug := sin(_idle_time * 31.0) * 0.012 * _hook_pull
				r_pos = r_pos.lerp(Vector3(0.36, -0.24 + tug, -0.40), _hook_pull * hw)
				r_rot = r_rot.lerp(Vector3(0.10, 0.20, -0.35), _hook_pull * hw)
				l_pos = l_pos.lerp(Vector3(0.02, -0.26 - tug, -0.66), _hook_pull * hw)
				l_rot = l_rot.lerp(Vector3(0.05, -0.35, 0.25), _hook_pull * hw)
				var r_xf := Transform3D(Basis.from_euler(r_rot), r_pos)
				var catch_pos := r_xf * Vector3(0.0, 0.035, -0.055)
				var catch_basis := r_xf.basis * Basis.from_euler(Vector3(-0.24, 0.18, -0.18))

				var s_pos := whirl_pos.lerp(flung_pos, release_t).lerp(catch_pos, retract_t)
				var s_basis := whirl_basis.slerp(flung_basis, release_t).slerp(catch_basis, retract_t)
				custom_sickle_xf = Transform3D(s_basis, s_pos)
				use_custom_sickle = true
				chain_from_right = true
				chain_sag = Vector3.ZERO
			&"shadow":
				# Arms cross tightly in an X, then violently rip wide apart!
				var rip := smoothstep(0.30, 0.44, t)
				var tremor := Vector3(sin(t * 78.0), cos(t * 70.0), 0.0) * 0.008 * (1.0 - rip) * smoothstep(0.10, 0.28, t)
				var r_cross := Vector3(-0.14, -0.18, -0.44) + tremor
				var l_cross := Vector3( 0.14, -0.22, -0.48) - tremor
				var r_rip := Vector3(0.56, -0.14, -0.44)
				var l_rip := Vector3(-0.56, -0.14, -0.44)
				var r_gpos := r_cross.lerp(r_rip, rip)
				var l_gpos := l_cross.lerp(l_rip, rip)
				var r_grot := Vector3(0.20, 0.95, 1.15).lerp(Vector3(0.28, -0.78, -0.92), rip)
				var l_grot := Vector3(0.20, -0.95, -1.15).lerp(Vector3(0.28, 0.78, 0.92), rip)
				r_pos = r_pos.lerp(r_gpos, w)
				l_pos = l_pos.lerp(l_gpos, w)
				r_rot = r_rot.lerp(r_grot, w)
				l_rot = l_rot.lerp(l_grot, w)
				chain_sag = Vector3(0.0, lerpf(-0.08, -0.015, rip), 0.0)

	_right_root.transform = _settle(0, r_pos, r_rot)
	_left_root.transform = _settle(1, l_pos, l_rot)

	_weight_pivot.scale = Vector3.ONE * weight_scale
	_weight_pivot.rotation = Vector3(
		0.15 + sin(_idle_time * 3.6 + _bob_phase * 0.5) * (0.08 + 0.14 * move_blend),
		0.0,
		cos(_idle_time * 3.1) * (0.06 + 0.12 * move_blend)
	)

	if use_custom_sickle:
		_sickle_root.transform = custom_sickle_xf
	else:
		var r_xf := _right_root.transform
		var idle_sway := sin(_idle_time * 3.2) * 0.03
		# Bored fingers: a twirl now and then.
		var bored := smoothstep(0.0, 0.55, fmod(_idle_time, 7.0) - 6.4) if _gesture == &"" and _smooth_speed < 1.0 else 0.0
		_sickle_root.transform = Transform3D(
			r_xf.basis * Basis.from_euler(Vector3(-0.24 + idle_sway, 0.18, -0.18)) * Basis(Vector3.RIGHT, -TAU * (bored + 2.0 * draw)),
			r_xf * Vector3(0.0, 0.035, -0.055)
		)

	_sickle_root.transform = _settle_to(2, _sickle_root.transform)

	if _gesture == &"inspect":
		_pose_inspection()
	_pose_hands(delta)

	# While it flies in the world the one in the hand is gone, chain included.
	var gone := _hook_state > 0 and not _attack_active and not (_gesture == &"hook" and _gesture_time < 0.21)
	_sickle_root.visible = not gone
	hide_chain = hide_chain or gone

	var pommel_pos := _sickle_root.transform * _sickle_pommel.position
	if hide_chain:
		FoxiWeapon.update_chain(_chain_mmi, pommel_pos, pommel_pos, Vector3.ZERO, 0.0, 0.05)
	elif chain_from_right:
		var right_hand_pos := _right_root.transform * Vector3(0.0, -0.01, -0.06)
		FoxiWeapon.update_chain(_chain_mmi, right_hand_pos, pommel_pos, chain_sag, 0.85, 0.052)
	else:
		var left_ring_pos := _left_root.transform * _weight_pivot.position
		FoxiWeapon.update_chain(_chain_mmi, left_ring_pos, pommel_pos, chain_sag, 0.78, 0.044)


func _pose_hands(delta: float) -> void:
	var right := _right_root.transform
	var held := _held_sickle(right)
	var away := _sickle_root.position.distance_to(held.origin)
	var turned := _sickle_root.basis.orthonormalized().get_rotation_quaternion().angle_to(held.basis.orthonormalized().get_rotation_quaternion())
	var flying := _gesture == &"" and not _attack_active
	# On its chain the sickle leaves the hand; twirling or tossed it stays close to the grip.
	var freedom := 0.0 if flying else smoothstep(0.05, 0.16, away)
	if _gesture != &"inspect":
		_hold(_right_hand, clampf(turned * 1.3 - 0.2 + away * 6.0, 0.0, 0.9) if flying else 0.0)
	_hold(_left_hand)
	var left_free := _left_root.transform * Transform3D(Basis.IDENTITY, PALM)
	if _gesture == &"inspect":
		var touching := smoothstep(1.78, TOUCH - 0.04, _gesture_time) * (1.0 - smoothstep(FLICK, FLICK + 0.20, _gesture_time))
		if touching > 0.0:
			left_free = left_free.interpolate_with(_touch_edge(_sickle_root.transform), touching)
			# Around the edge, not through it.
			left_free.origin += Vector3(-0.03, -0.02, 0.09) * sin(PI * touching)
			# Chain and weight go with the hand.
			_left_root.transform = left_free * Transform3D(Basis.IDENTITY, -PALM)
			# Bends for the flick, then snaps straight.
			var cocked := smoothstep(FLICK - 0.14, FLICK - 0.03, _gesture_time) if _gesture_time < FLICK else 0.0
			_left_hand.set_goal(PackedFloat32Array([0.45 + 0.4 * cocked, 0.16 + 0.55 * cocked - (0.25 if _gesture_time >= FLICK else 0.0), 0.62, 0.74, 0.82]), 0.2)
	if _gesture == &"decoy":
		# Fox sign: index and little finger up, the others on the thumb; then open palms.
		var push := smoothstep(0.19, 0.31, _gesture_time)
		for hand: ViewHand in [_left_hand, _right_hand]:
			var goal := PackedFloat32Array([0.55, 0.0, 0.62, 0.62, 0.0])
			for i in 5:
				goal[i] = lerpf(goal[i], 0.05, push)
			hand.set_goal(goal, push)
	elif _gesture == &"vanish":
		_left_hand.open_to(0.35, 0.3)
	var palm := Transform3D(Basis.IDENTITY, PALM)
	var right_free := right * palm
	var grip_at := held * Vector3(0.0, -0.01, 0.0)
	var grip_along := held.basis.y
	if _attack_active and not _attack_heavy:
		# While the sickle slips out the fist runs down the handle and keeps its end.
		var slipping := 1.0 - smoothstep(0.17, 0.30, _attack_time)
		var along := _sickle_root.basis.y.normalized()
		var at := _sickle_root.transform * Vector3(0.0, clampf((_sickle_root.transform.affine_inverse() * right.origin).y, -0.10, -0.01), 0.0)
		if slipping > 0.0:
			grip_at = at
			grip_along = along
			freedom = 1.0 - slipping
	_place_hand(_left_hand, _left_arm, Vector3.ZERO, Vector3.UP, 0.02, left_free, 1.0,
			Vector3(-0.46, -0.42, 0.24), Vector3(-0.75, -1.0, 0.0))
	if _gesture == &"inspect":
		_left_hand.advance(delta, _idle_time)
		_right_hand.advance(delta, 0.0)
		return
	_place_hand(_right_hand, _right_arm, grip_at, grip_along, 0.0225, right_free, freedom,
			Vector3(0.46, -0.42, 0.24), Vector3(0.75, -1.0, 0.0))
	_left_hand.advance(delta, _idle_time)
	_right_hand.advance(delta, _idle_time)
