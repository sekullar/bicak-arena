class_name ViewmodelBase
extends Node3D
## Base class for first-person weapon viewmodels placed at camera origin looking down -Z.

const HOLD := true
const SLASH: Shader = preload("res://art/toon/slash.gdshader")
const TRAIL_STEPS := 28
## How much of the way the light covers at once.
const TRAIL_SECONDS_QUICK := 0.13
const TRAIL_SECONDS_HEAVY := 0.18
## The light follows the blade after the hit for so long at most, and only until it has slowed down to this part.
const TRAIL_AFTER_QUICK := 0.16
const TRAIL_AFTER_HEAVY := 0.24
const TRAIL_SLOW := 0.30
const WHITE_SECONDS := 0.11
## Time in which the light of a cut breaks up after the blade has passed.
const TRAIL_LINGER := 0.24

var _trail := ImmediateMesh.new()
var _trail_material := ShaderMaterial.new()
var _trail_node: MeshInstance3D
var _embers: Embers
var _petals: Petals
var _theme := {}
## What the last cut drew: [rows, left, colour, seed], and the one before it, which fades on its own.
var _drawn: Array = []
var _fading: Array = []
var _old_trail_mesh := ImmediateMesh.new()
var _old_trail_material := ShaderMaterial.new()
## When the light of this cut lets go of the blade; negative while unknown.
var _trail_end := -1.0
var _white := 0.0
## The blow of the current swing has pushed the body.
var _blow_felt := false
var _trail_color := Color.WHITE

var _built := false
var _rig: Node3D
var _sway: Node3D
var _view := Vector2.ZERO
## Turning speed of the view, smoothed (yaw, pitch) in radians per second.
var _turn := Vector2.ZERO
var _turned := Vector2.ZERO
## Velocity as seen from the eye: right, up, back.
var _move := Vector3.ZERO
## Springs that let the weapon trail behind the body and swing past.
var _sway_at := Vector3.ZERO
var _sway_at_speed := Vector3.ZERO
var _sway_turn := Vector3.ZERO
var _sway_turn_speed := Vector3.ZERO
## 0 to 1: weapon carried low while sprinting.
var _sprinting := false
var _sprint := 0.0
## 1 while the hands have nothing else to do.
var _calm := 1.0
## Poses drawn last, and the ones a new motion starts from.
## The same without the smooth change from the motion before.
var _goals: Array[Transform3D] = []
var _shown: Array[Transform3D] = []
var _left_from: Array[Transform3D] = []
var _settle_time := 0.0
var _settle_length := 0.0
var _cut := 0
## Middle of both hands during a gesture, and its speed.
var _hands_at := Vector3.ZERO
var _hands_speed := Vector3.ZERO
var _hands_known := 0
var _view_hands: Array[ViewHand] = []
var _materials: Array[ShaderMaterial] = []
var _meshes: Array[MeshInstance3D] = []

var _speed := 0.0
var _on_floor := true
var _smooth_speed := 0.0
var _air_blend := 0.0
var _bob_phase := 0.0
var _idle_time := 0.0

var _attack_active := false
var _attack_heavy := false
var _attack_time := 0.0
var _attack_duration := 0.32
var _attack_hand := 1
## The current swing hit something, so the weapon bounces off.
var _connected := false
var _freeze_left := 0.0

## Ability gesture: hands do something else than swing.
var _gesture := &""
var _gesture_time := 0.0
var _gesture_length := 1.0
var _gesture_points: Array[Vector3] = []
## Time at which the gesture waits for `release_gesture`; negative when it does not.
var _gesture_hold := -1.0

## A parry: seconds the weapon is still held up, and seconds it hangs low after one that met nothing.
var _raise_left := 0.0
var _low_left := 0.0
var _raised := 0.0
var _lowered := 0.0
## Held up: before the face and across. Low: down and away from the body. Place, then turn.
const RAISED: Array[Vector3] = [Vector3(-0.04, 0.11, 0.0), Vector3(0.28, 0.26, 0.62)]
const LOWERED: Array[Vector3] = [Vector3(0.03, -0.10, 0.02), Vector3(-0.38, 0.0, -0.32)]

var _equip_active := false
var _equip_time := 0.0
var _equip_duration := 0.28


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_rig = Node3D.new()
	_rig.name = "Rig"
	_sway = Node3D.new()
	_sway.name = "Sway"
	add_child(_sway)
	_sway.add_child(_rig)
	_build_viewmodel(_rig)
	_trail_material.shader = SLASH
	_trail_node = MeshInstance3D.new()
	_trail_node.name = "Trail"
	_trail_node.mesh = _trail
	_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(_trail_node)
	_old_trail_material.shader = SLASH
	var fading := MeshInstance3D.new()
	fading.name = "OldTrail"
	fading.mesh = _old_trail_mesh
	fading.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(fading)
	_theme = BlowTheme.of_script(self)
	for material: ShaderMaterial in [_trail_material, _old_trail_material]:
		material.set_shader_parameter("strands", _theme.strands)
	_apply_pose(0.0)


func _process(delta: float) -> void:
	if not _built:
		return

	_idle_time += delta
	var rate := 1.0 - exp(-10.0 * delta)
	_smooth_speed = lerpf(_smooth_speed, _speed, rate)
	_air_blend = lerpf(_air_blend, 0.0 if _on_floor else 1.0, rate)

	if _equip_active:
		_equip_time += delta
		if _equip_time >= _equip_duration:
			_equip_active = false
			_equip_time = 0.0

	if _gesture != &"":
		_gesture_time += delta
		if _gesture_hold >= 0.0:
			_gesture_time = minf(_gesture_time, _gesture_hold)
		if _gesture_time >= _gesture_length:
			_gesture = &""

	if _freeze_left > 0.0:
		_freeze_left -= delta
	elif _attack_active:
		_attack_time += delta
		if not _blow_felt and _attack_time >= _get_impact_time(_attack_heavy):
			_blow_felt = true
			_feel_blow()
		if _attack_time >= _attack_duration:
			_attack_active = false
			_attack_time = 0.0

	var busy := _attack_active or _gesture != &""
	_calm = lerpf(_calm, 0.0 if busy else 1.0, 1.0 - exp(-(20.0 if busy else 6.0) * delta))
	_sprint = lerpf(_sprint, 1.0 if _sprinting and not _equip_active else 0.0, 1.0 - exp(-7.0 * delta))
	_settle_time += delta
	_advance_sway(delta)
	_apply_pose(delta)
	_feel_gesture(delta)
	_white = move_toward(_white, 0.0, delta / WHITE_SECONDS)
	_draw_trail()
	_draw_old_trail(delta)


## Which way the body turns with this attack around the moment of the strike, of length 1. Two blades that cross
## have no way of their own, but the body always does.
func body_way() -> Vector3:
	var impact := _get_impact_time(_attack_heavy)
	var most := Vector3.ZERO
	for i in 10:
		var turn := _camera_pose(impact - 0.03 + 0.01 * i)
		if turn.length() > most.length():
			most = turn
	return most.normalized()


## Where the blades of this attack are going at the moment of the strike: right, up, back.
func blow_way() -> Vector3:
	var impact := _get_impact_time(_attack_heavy)
	var before := _blade_edges(impact - 0.012)
	var after := _blade_edges(impact + 0.012)
	var way := Vector3.ZERO
	if after.size() == before.size():
		for i in before.size():
			way += after[i][0] - before[i][0]
	return way.normalized()


## The weapon pulls arms and shoulders along with it.
func _feel_blow() -> void:
	var way := blow_way() * (1.0 if _attack_heavy else 0.6)
	_sway_at_speed += way * Vector3(0.75, 0.75, 0.5)
	_sway_turn_speed += Vector3(way.y, -way.x, -way.x * 1.3) * 1.7


## Shoulders and head answer when a gesture throws the arms about: whatever starts or stops pushes the body back.
func _feel_gesture(delta: float) -> void:
	if _gesture == &"" or _shown.size() < 2 or delta <= 0.0:
		_hands_known = 0
		return
	var at := (_shown[0].origin + _shown[1].origin) * 0.5
	var speed := ((at - _hands_at) / delta).limit_length(6.0)
	if _hands_known > 1:
		var push := (speed - _hands_speed).limit_length(3.0)
		_sway_at_speed -= push * 0.09
		_sway_turn_speed += Vector3(-push.y, push.x, push.x * 0.8) * 0.16
	_hands_at = at
	_hands_speed = speed
	_hands_known += 1


## `velocity` is seen from the eye: right, up, back.
func set_motion(speed: float, on_floor: bool, velocity := Vector3.ZERO, sprinting := false) -> void:
	_speed = maxf(speed, 0.0)
	_on_floor = on_floor
	_sprinting = sprinting
	# Weapons have inertia: starting, stopping, jumping and landing push them.
	var push := (velocity - _move).limit_length(22.0)
	_move = velocity
	var light := 1.0 - 0.3 * _get_heft()
	_sway_at_speed -= Vector3(push.x * 0.030, push.y * 0.075, push.z * 0.030) * light
	_sway_turn_speed += Vector3(-push.y * 0.10, 0.0, push.x * 0.07) * light


## Call every frame with the view angles: the weapon trails behind fast turns.
func set_view(yaw: float, pitch: float) -> void:
	var turned := Vector2(wrapf(yaw - _view.x, -PI, PI), pitch - _view.y)
	_view = Vector2(yaw, pitch)
	if turned.length() < 1.0:
		_turned += turned


## 0 for light knives, 1 for the heaviest weapon.
func _get_heft() -> float:
	return 0.0


func _advance_sway(delta: float) -> void:
	if delta > 0.0:
		_turn = _turn.lerp((_turned / delta).limit_length(14.0), 1.0 - exp(-22.0 * delta))
		_turned = Vector2.ZERO
	var heft := _get_heft()
	var lag := lerpf(0.020, 0.026, heft)
	var side := clampf(_move.x, -14.0, 14.0)
	var rise := clampf(_move.y, -14.0, 14.0)
	var turn_goal := Vector3(
		clampf(-_turn.y * lag, -0.18, 0.18) - rise * 0.007,
		clampf(-_turn.x * lag, -0.22, 0.22),
		clampf(-_turn.x * lag * 1.2, -0.26, 0.26) - side * 0.011)
	var at_goal := Vector3(
		clampf(_turn.x * 0.006, -0.05, 0.05) - side * 0.0022,
		clampf(-_turn.y * 0.006, -0.05, 0.05) - rise * 0.0040,
		clampf(-_move.z, 0.0, 14.0) * 0.0015)
	var stiffness := lerpf(210.0, 115.0, heft)
	var damping := 0.9 * sqrt(stiffness)
	# Small fixed steps keep the springs stable at low frame rates.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 0.008)
		_sway_at_speed += ((at_goal - _sway_at) * stiffness - _sway_at_speed * damping) * step
		_sway_at += _sway_at_speed * step
		_sway_turn_speed += ((turn_goal - _sway_turn) * stiffness - _sway_turn_speed * damping) * step
		_sway_turn += _sway_turn_speed * step
		left -= step
	_sway_at = _sway_at.limit_length(0.16)
	_sway_turn = _sway_turn.limit_length(0.42)
	# Breathing: slow waves that never line up.
	var t := _idle_time
	var breath_turn := Vector3(sin(t * 1.13) + 0.5 * sin(t * 2.31 + 1.0), sin(t * 0.83 + 2.0) + 0.4 * sin(t * 1.91),
			sin(t * 0.97 + 4.0)) * Vector3(0.013, 0.012, 0.016)
	var breath_at := Vector3(sin(t * 0.79) * 0.004, sin(t * 1.57 + 0.6) * 0.007, 0.0)
	var basis_now := Basis.from_euler(_sway_turn + breath_turn)
	# Turns around the forearms, so that the tips travel furthest.
	var pivot := Vector3(0.0, -0.32, -0.22)
	_sway.transform = Transform3D(basis_now, pivot - basis_now * pivot + _sway_at + breath_at)
	_advance_parry(delta, pivot)


func _advance_parry(delta: float, pivot: Vector3) -> void:
	if _attack_active or _gesture != &"" and _gesture != &"inspect":
		_raise_left = 0.0
		_low_left = 0.0
	_raise_left = maxf(_raise_left - delta, 0.0)
	_low_left = maxf(_low_left - delta, 0.0)
	# Up within a few frames, down again like something heavy.
	_raised = lerpf(_raised, 1.0 if _raise_left > 0.0 else 0.0, 1.0 - exp(-(38.0 if _raise_left > 0.0 else 13.0) * delta))
	_lowered = lerpf(_lowered, 1.0 if _low_left > 0.0 else 0.0, 1.0 - exp(-(16.0 if _low_left > 0.0 else 11.0) * delta))
	if _raised < 0.002 and _lowered < 0.002:
		return
	var turn := Basis.from_euler(RAISED[1] * _raised + LOWERED[1] * _lowered)
	_sway.transform = Transform3D(turn, pivot - turn * pivot + RAISED[0] * _raised + LOWERED[0] * _lowered) * _sway.transform


## The weapon goes up against a blow and stays there for so long at most.
func raise_weapon(seconds: float) -> void:
	_ensure_built()
	_gesture = &""
	_equip_active = false
	_attack_active = false
	_leave_trail()
	_raise_left = seconds
	_low_left = 0.0
	# A short jolt of the arms, so that it does not float up.
	_sway_at_speed += Vector3(0.0, 0.5, -0.35)


## The raised weapon met a blade.
func meet_blade() -> void:
	_raise_left = 0.10
	_low_left = 0.0
	_white = 1.0
	_sway_at_speed += Vector3(0.0, 0.15, 1.5)
	_sway_turn_speed += Vector3(1.8, 0.0, [-2.4, 2.4].pick_random())


## The raised weapon met nothing and sinks.
func lower_weapon(seconds: float) -> void:
	_raise_left = 0.0
	_low_left = seconds


## Steps, falling and drawing the weapon move the whole rig. `rate` holds the
## step rate standing and what full speed adds to it.
func _move_rig(delta: float, top_speed: float, rate: Vector2, size: float, drop: float, tilt: float) -> void:
	var run_ratio := clampf(_smooth_speed / top_speed, 0.0, 1.35)
	var stride := clampf(_smooth_speed / 1.8, 0.0, 1.0) * (1.0 - 0.85 * _air_blend) * lerpf(0.55, 1.0, _calm)
	_bob_phase += delta * (rate.x + run_ratio * rate.y) * (1.0 - 0.7 * _air_blend)
	var p := _bob_phase * 0.5
	var reach := size * stride * (1.0 + 0.7 * _sprint)
	_rig.position = Vector3(
		sin(p) * reach,
		(cos(p * 2.0) - 1.0) * 0.6 * reach - cos(p * 4.0) * 0.10 * reach - 0.045 * _air_blend - drop,
		sin(p * 2.0 + 0.7) * 0.45 * reach)
	_rig.rotation = Vector3(
		-0.07 * _air_blend + sin(p * 2.0 + 0.4) * reach * 0.9 + tilt,
		-sin(p) * reach * 1.4,
		-sin(p + 0.5) * reach * 2.2)


## Small turns of one resting wrist; the two hands never move alike.
func _wrist_drift(side: float) -> Vector3:
	var t := _idle_time + (0.0 if side > 0.0 else 7.3)
	return Vector3(sin(t * 1.37) * 0.050 + sin(t * 3.1) * 0.014, sin(t * 0.91 + 1.0) * 0.060,
			(sin(t * 1.13 + 2.0) * 0.075 + sin(t * 2.7) * 0.016) * side) * _calm


## Pumping arm of a sprinter, to add to the pose of one hand.
func _carry_hand(side: float) -> Array[Vector3]:
	var weight := _sprint * _calm * (1.0 - _air_blend * 0.6)
	var pump := sin(_bob_phase * 0.5 + (0.0 if side > 0.0 else PI))
	return [
		Vector3(side * (0.03 - 0.07 * pump), -0.035 + 0.065 * pump, 0.05 - 0.12 * pump) * weight,
		Vector3(-0.10 + 0.42 * pump, side * (0.10 + 0.22 * pump), side * (0.34 + 0.16 * pump)) * weight + _wrist_drift(side),
	]


## Remembers the drawn poses: the next motion flows out of them.
func _flow_on(seconds: float) -> void:
	_left_from = _shown.duplicate()
	for hand in _view_hands:
		hand.from_pose = Transform3D(hand.basis.orthonormalized(), hand.position)
		hand.from_freedom = hand.freedom
		hand.from_carried = hand.carried
		hand.start_turning()
	_settle_time = 0.0
	_settle_length = seconds


func _settle(index: int, at: Vector3, turn: Vector3) -> Transform3D:
	return _settle_to(index, Transform3D(Basis.from_euler(turn), at))


func _settle_to(index: int, pose: Transform3D) -> Transform3D:
	while _goals.size() <= index:
		_goals.append(Transform3D.IDENTITY)
	_goals[index] = pose
	if index < _left_from.size() and _settle_time < _settle_length:
		pose = _left_from[index].interpolate_with(pose, smoothstep(0.0, _settle_length, _settle_time))
	while _shown.size() <= index:
		_shown.append(Transform3D.IDENTITY)
	_shown[index] = pose
	return pose


## Pose on a swing. The arm leads and the wrist follows: it stays cocked during
## the first part, snaps through at the impact and runs ahead afterwards.
func _swing_pose(keys: Array, time: float) -> Array[Vector3]:
	var impact := _get_impact_time(_attack_heavy)
	var late := time
	if time < impact:
		late -= impact * 0.17 * sin(PI * time / impact)
	else:
		late += impact * 0.22 * sin(PI * minf((time - impact) / (impact * 1.2), 1.0))
	var pose := sample_keys(keys, time)
	pose[1] = sample_keys(keys, late)[1]
	# The elbow straightens into the blow.
	var stretch := (time - impact) / (impact * 0.6)
	pose[0].z -= (0.05 if _attack_heavy else 0.07) * exp(-stretch * stretch)
	return pose


## Fingers around a handle: loose while the weapon is drawn back, clenched at the
## impact. `open` lets go of it.
func _hold(hand: ViewHand, open := 0.0) -> void:
	# The joints stop at the handle by themselves.
	var shut := 0.98
	var goal := PackedFloat32Array([shut * 0.95, shut * 0.94, shut, shut * 1.02, shut * 1.05])
	if _attack_active:
		var impact := _get_impact_time(_attack_heavy)
		var near := (_attack_time - impact) / 0.07
		var clench := 0.10 * exp(-near * near)
		var loose := sin(PI * clampf(_attack_time / impact, 0.0, 1.0))
		for i in 5:
			goal[i] += clench - 0.07 * i * loose
	if _gesture != &"":
		for moment: float in _regrips(hand.side):
			for i in 5:
				var near := (_gesture_time - moment - i * 0.045) / 0.075
				goal[i] -= 0.55 * exp(-near * near)
	for i in 5:
		goal[i] = lerpf(goal[i], 0.10 + 0.05 * i, open)
	hand.set_goal(goal, open)


## Puts a hand on a handle, or at `free`, and bends the arm behind it.
func _place_hand(hand: ViewHand, arm: Arm, at: Vector3, along: Vector3, radius: float,
		free: Transform3D, freedom: float, shoulder: Vector3, elbow_hint: Vector3) -> void:
	var size := hand.scale.x
	var pose := free
	if freedom < 1.0:
		# The hand turns towards about where the elbow will be.
		var elbow := (at + shoulder) * 0.5 + elbow_hint.normalized() * 0.22
		pose = hand.grip_pose(at, along.normalized(), elbow - at, radius)
		if freedom > 0.0:
			pose = pose.interpolate_with(free, freedom)
	# On the weapon the hand moves with it; coming from or going to elsewhere it glides.
	if _settle_time < _settle_length and hand in _view_hands and maxf(hand.from_freedom, freedom) > 0.01:
		pose = hand.towards(0, hand.from_pose, pose, smoothstep(0.0, _settle_length, _settle_time))
	if hand not in _view_hands:
		_view_hands.append(hand)
	hand.freedom = freedom
	hand.transform = Transform3D(pose.basis.orthonormalized().scaled(Vector3.ONE * size), pose.origin)
	hand.hold_on(at, along.normalized(), radius, freedom * 2.0)
	arm.pose(hand.wrist(), shoulder, elbow_hint)


## Whether a hand that led its weapon is still on its way back: until it is there the weapon goes with the hand.
func _coming_back(hand: ViewHand) -> bool:
	return _settle_time < _settle_length and hand in _view_hands and hand.from_freedom > 0.01


## Puts a hand that leads its weapon (see `HandAct`), and returns where that leaves the weapon. `usual` and
## `usual_weapon` are the poses of the ordinary motion, taken over as `weight` goes to 0. `carried` is the weapon in
## the space of the hand; `shut` 1 has the fingers around the handle that runs through `grip`.
func _lead_hand(hand: ViewHand, arm: Arm, usual: Transform3D, usual_weapon: Transform3D, led: Transform3D,
		carried: Transform3D, weight: float, shut: float, grip: Vector3, radius: float, shoulder: Vector3, elbow_hint: Vector3) -> Transform3D:
	var pose := usual.interpolate_with(led, weight)
	var gripped := (usual.affine_inverse() * usual_weapon).orthonormalized()
	var held := gripped.interpolate_with(carried, weight)
	if _settle_time < _settle_length and hand in _view_hands:
		var flown := smoothstep(0.0, _settle_length, _settle_time)
		pose = hand.towards(0, hand.from_pose, pose, flown)
		held = hand.towards(1, hand.from_carried if hand.from_freedom > 0.01 else gripped, held, flown)
	if hand not in _view_hands:
		_view_hands.append(hand)
	hand.freedom = maxf(weight, 0.02)
	hand.carried = held
	hand.transform = Transform3D(pose.basis.orthonormalized().scaled(Vector3.ONE * hand.scale.x), pose.origin)
	var weapon := pose * held
	hand.hold_on(weapon * grip, weapon.basis.y.normalized(), radius, 1.0 - shut)
	arm.pose(hand.wrist(), shoulder, elbow_hint)
	return weapon


## Pose of a hand in a gesture. The arm leads, the wrist drags behind it and arrives last.
static func act_keys(keys: Array, time: float, drag := 0.028) -> Array[Vector3]:
	var length: float = keys[keys.size() - 1][0]
	var pose := sample_keys(keys, time)
	pose[1] = sample_keys(keys, time - drag * sin(PI * clampf(time / length, 0.0, 1.0)))[1]
	return pose


## Both hands from keys for the right one: the left mirrors them `later`, so that they never move as one.
## Returns position and rotation of the left, then of the right hand.
static func act_pair(right: Array, left: Array, time: float, later := 0.0) -> Array[Vector3]:
	var length: float = left[left.size() - 1][0]
	var r := act_keys(right, time)
	var l := act_keys(left, time - later * sin(PI * clampf(time / length, 0.0, 1.0)))
	return [l[0] * Vector3(-1.0, 1.0, 1.0), l[1] * Vector3(1.0, -1.0, -1.0), r[0], r[1]]


## Moments at which a gesture renews the grip of one hand: the fingers lift one after the other and close again.
func _regrips(_side: float) -> Array:
	return []


## Tilts the plane of a quick cut, so that consecutive cuts differ.
func _vary_cut(pose: Array[Vector3], side: float, time: float, tilts: Array[float]) -> Array[Vector3]:
	var impact := _get_impact_time(false)
	var weight := smoothstep(0.0, impact * 0.5, time) * (1.0 - smoothstep(_attack_duration * 0.5, _attack_duration, time))
	var roll := Basis(Vector3.BACK, tilts[_cut % tilts.size()] * side * weight)
	var pivot := Vector3(0.0, -0.17, 0.0)
	return [pivot + roll * (pose[0] - pivot), (roll * Basis.from_euler(pose[1])).get_euler()]


## 1 to 0 while the weapon is drawn, swinging a little past its place.
func _equip_left() -> float:
	if not _equip_active:
		return 0.0
	var t := clampf(_equip_time / _equip_duration, 0.0, 1.0)
	return pow(1.0 - t, 2.0) * cos(t * PI * 1.25)


## Shows the weapon off. Returns false when the hands are busy.
func play_inspect() -> bool:
	if _attack_active or _equip_active or _gesture != &"" or _get_inspect_duration() <= 0.0:
		return false
	play_gesture(&"inspect", _get_inspect_duration())
	return true


func _get_inspect_duration() -> float:
	return 0.0


## Smooth 0 to 1 between two moments.
static func _part(time: float, from: float, to: float) -> float:
	return smoothstep(from, to, time)


## A thrown thing: height 0 at both ends, 1 in the middle.
static func _toss(time: float, from: float, to: float) -> float:
	var u := clampf((time - from) / (to - from), 0.0, 1.0)
	return 4.0 * u * (1.0 - u)


## Arm made of two bones that bends at the elbow, in rig space.
class Arm:
	var forearm := Node3D.new()
	var upper := Node3D.new()
	var forearm_length := 0.4
	var upper_length := 0.45

	func elbow(wrist: Vector3, shoulder: Vector3, elbow_hint: Vector3) -> Vector3:
		var reach := shoulder - wrist
		var distance := maxf(reach.length(), 0.01)
		var along := reach / distance
		var bent := minf(distance, (forearm_length + upper_length) * 0.999)
		var to_foot := (forearm_length * forearm_length - upper_length * upper_length + bent * bent) / (2.0 * bent)
		var height := sqrt(maxf(forearm_length * forearm_length - to_foot * to_foot, 0.0))
		var side := (elbow_hint - along * elbow_hint.dot(along)).normalized()
		return wrist + along * to_foot + side * height

	func pose(wrist: Vector3, shoulder: Vector3, elbow_hint: Vector3) -> void:
		var bent := elbow(wrist, shoulder, elbow_hint)
		forearm.transform = Transform3D(_facing(bent - wrist), wrist)
		# Overlong reaches stretch the hidden upper arm instead of leaving a gap.
		upper.transform = Transform3D(_facing(shoulder - bent), bent)
		upper.scale.z = maxf((shoulder - bent).length() / upper_length, 1.0)

	## Basis whose +Z points along `direction`.
	func _facing(direction: Vector3) -> Basis:
		return Basis.looking_at(-direction, Vector3.UP if absf(direction.normalized().y) < 0.98 else Vector3.RIGHT)


func release_gesture() -> void:
	_gesture_hold = -1.0


func cancel_gesture() -> void:
	_raise_left = 0.0
	_low_left = 0.0
	if _gesture != &"":
		_flow_on(0.12)
	_gesture = &""


func play_gesture(gesture: StringName, seconds: float, points: Array[Vector3] = [], hold_at := -1.0) -> void:
	_ensure_built()
	_flow_on(0.08)
	_attack_active = false
	_equip_active = false
	_gesture = gesture
	_gesture_time = 0.0
	_gesture_length = seconds
	_gesture_points = points
	_gesture_hold = hold_at


## 0 to 1: how far the hands have left their normal pose.
func _gesture_weight(enter := 0.09, leave := 0.18) -> float:
	if _gesture == &"":
		return 0.0
	return smoothstep(0.0, enter, _gesture_time) * (1.0 - smoothstep(_gesture_length - leave, _gesture_length, _gesture_time))


## World point as seen from the eye, in rig space, kept within the picture.
func _held_point(index: int, fallback: Vector3) -> Vector3:
	if index >= _gesture_points.size() or not is_inside_tree():
		return fallback
	# The weapon is drawn small and close to the eye, see LocalPlayer.
	var point := _rig.global_transform.affine_inverse() * _gesture_points[index] * scale.x
	point.z = minf(point.z, -0.42)
	var room := absf(point.z)
	point.x = clampf(point.x, -room * 1.25, room * 1.25)
	point.y = clampf(point.y, -room * 0.85, room * 0.6)
	return point


func play_attack(heavy: bool) -> void:
	_ensure_built()
	_flow_on(minf(_get_impact_time(heavy) * 0.8, 0.09))
	_gesture = &""
	_equip_active = false
	_attack_active = true
	_attack_heavy = heavy
	_connected = false
	_leave_trail()
	_blow_felt = false
	_freeze_left = 0.0
	_attack_time = 0.0
	_attack_duration = _get_attack_duration(heavy)
	if not heavy:
		_attack_hand = -_attack_hand
		_cut += 1


## Call at the moment of impact: the weapon sticks briefly, then bounces off.
func play_impact(freeze_seconds: float) -> void:
	if _attack_active:
		_connected = true
		_white = 1.0
		_attack_time = _get_impact_time(_attack_heavy)
		_freeze_left = freeze_seconds
		# The blow travels back into the arms.
		_sway_at_speed += Vector3(0.0, 0.25, 0.9)
		_sway_turn_speed += Vector3(1.6, 0.0, randf_range(-1.2, 1.2))


## Something hard throws the weapon back into the hands.
func bounce(weight: float) -> void:
	var way := blow_way()
	var strength := lerpf(0.8, 1.6, weight)
	_sway_at_speed += Vector3(-way.x * 0.5, 0.2 - way.y * 0.3, 1.0) * strength
	_sway_turn_speed += Vector3(1.2 - way.y, way.x, way.x * 1.3) * strength * 1.6


## The blade met something on its way out: it stops where it is, instead of going back to the moment of the strike.
func play_late_impact(freeze_seconds: float) -> void:
	if _attack_active:
		_white = 1.0
		_freeze_left = freeze_seconds
		_sway_at_speed += Vector3(0.0, 0.25, 0.9)
		_sway_turn_speed += Vector3(1.6, 0.0, randf_range(-1.2, 1.2))


## Lets a weapon that has just met something stick for at least this long.
func hold(seconds: float) -> void:
	if _attack_active and _attack_time < _get_impact_time(_attack_heavy) + 0.16:
		_freeze_left = maxf(_freeze_left, seconds)


## Smooth value at `time` through keys of [time, Vector3, Vector3, ...]. Speed is
## carried through the keys; a key ending in `HOLD` comes to rest there.
static func sample_keys(keys: Array, time: float) -> Array[Vector3]:
	var last := keys.size() - 1
	if time <= keys[0][0]:
		return [keys[0][1], keys[0][2]]
	if time >= keys[last][0]:
		return [keys[last][1], keys[last][2]]
	var i := 1
	while time > keys[i][0]:
		i += 1
	var span: float = keys[i][0] - keys[i - 1][0]
	var x: float = (time - keys[i - 1][0]) / span
	var result: Array[Vector3] = []
	for channel in [1, 2]:
		var from: Vector3 = keys[i - 1][channel]
		var to: Vector3 = keys[i][channel]
		var out_speed := _key_speed(keys, i - 1, channel) * span
		var in_speed := _key_speed(keys, i, channel) * span
		var x2 := x * x
		var x3 := x2 * x
		result.append(from * (2.0 * x3 - 3.0 * x2 + 1.0) + out_speed * (x3 - 2.0 * x2 + x)
				+ to * (3.0 * x2 - 2.0 * x3) + in_speed * (x3 - x2))
	return result


## Pose of a hand from keys of [time, place of the grip, where the point looks, where the edge looks, HOLD].
## `held` is the weapon in the hand's space, standing along +Y with its edge towards -Z. The blade turns
## around the shortest way at an even pace, so its point draws a real arc. The edge runs behind the hand
## while the blade is drawn back and ahead of it after the blow.
static func sword_pose(keys: Array, time: float, held: Transform3D, impact := 0.0) -> Array[Vector3]:
	var places: Array = []
	var turns: Array[Quaternion] = []
	for key: Array in keys:
		places.append([key[0], key[1], key[1]] + ([HOLD] if key.size() > 4 else []))
		var tip := (key[2] as Vector3).normalized()
		var edge := key[3] as Vector3
		edge = (edge - tip * edge.dot(tip)).normalized()
		var turn := Basis(tip.cross(-edge), tip, -edge).get_rotation_quaternion()
		turns.append(turn if turns.is_empty() or turns[-1].dot(turn) >= 0.0 else -turn)
	var late := time
	if impact > 0.0:
		if time < impact:
			late -= impact * 0.16 * sin(PI * time / impact)
		else:
			late += impact * 0.20 * sin(PI * minf((time - impact) / (impact * 1.4), 1.0))
	late = clampf(late, keys[0][0], keys[-1][0])
	var i := 1
	while i < keys.size() - 1 and late > keys[i][0]:
		i += 1
	var length: float = keys[i][0] - keys[i - 1][0]
	var x := clampf((late - keys[i - 1][0]) / length, 0.0, 1.0)
	var before := turns[i - 1] if keys[i - 1].size() > 4 or i < 2 else turns[i - 2]
	var after := turns[i] if keys[i].size() > 4 or i > keys.size() - 2 else turns[i + 1]
	var before_time: float = -length if keys[i - 1].size() > 4 or i < 2 else keys[i - 2][0] - keys[i - 1][0]
	var after_time: float = length * 2.0 if keys[i].size() > 4 or i > keys.size() - 2 else keys[i + 1][0] - keys[i - 1][0]
	var turn := turns[i - 1].spherical_cubic_interpolate_in_time(turns[i], before, after, x, length, before_time, after_time)
	var hand := Transform3D(Basis(turn.normalized()), sample_keys(places, time)[0]) * held.affine_inverse()
	return [hand.origin, hand.basis.get_euler()]


## One of two short cuts of the right hand, taken in turn: across from above, and torn up from below.
static func dagger_cut(rising: bool, connected: bool, impact: float, seconds: float, rest: Array, time: float) -> Array[Vector3]:
	var held: Transform3D = rest[2]
	var cut: Array = [
		[Vector3(0.50, 0.05, -0.34), Vector3(0.62, 0.78, 0.12), Vector3(-0.5, 0.1, -0.85)],
		[Vector3(0.13, -0.12, -0.55), Vector3(0.18, 0.30, -1.0), Vector3(-0.8, -0.55, 0.0)],
		[Vector3(-0.20, -0.25, -0.47), Vector3(-0.86, -0.12, -0.48), Vector3(-0.4, -0.45, 0.8)],
		[Vector3(-0.27, -0.33, -0.42), Vector3(-0.95, -0.26, 0.05), Vector3(0.0, -0.4, 0.9)],
	]
	if rising:
		cut = [
			[Vector3(0.00, -0.36, -0.40), Vector3(-0.88, 0.02, -0.36), Vector3(0.25, 0.6, -0.75)],
			[Vector3(0.21, -0.18, -0.56), Vector3(-0.08, 0.36, -0.95), Vector3(0.8, 0.6, 0.0)],
			[Vector3(0.47, 0.01, -0.47), Vector3(0.72, 0.62, -0.32), Vector3(0.4, 0.2, 0.9)],
			[Vector3(0.54, 0.04, -0.40), Vector3(0.84, 0.54, 0.14), Vector3(-0.1, 0.1, 1.0)],
		]
	var keys: Array = [sword_key(0.0, rest[0], rest[1], held), [impact * 0.45] + cut[0] + [HOLD], [impact] + cut[1]]
	if connected:
		# Bites, then tears free.
		keys.append([impact + 0.07] + [(cut[1][0] as Vector3).lerp(cut[2][0], 0.4), (cut[1][1] as Vector3).normalized().slerp((cut[2][1] as Vector3).normalized(), 0.4), (cut[1][2] as Vector3).lerp(cut[2][2], 0.4)])
		keys.append([impact + 0.15] + cut[3] + [HOLD])
	else:
		keys.append([impact + 0.045] + cut[2])
		keys.append([impact + 0.11] + cut[3] + [HOLD])
	keys.append([impact + 0.19] + cut[3] + [HOLD])
	keys.append(sword_key(seconds, rest[0], rest[1], held))
	return sword_pose(keys, time, held, impact)


## Key of `sword_pose` for a hand pose given as place and Euler turn.
static func sword_key(time: float, at: Vector3, turn: Vector3, held: Transform3D) -> Array:
	var blade := Transform3D(Basis.from_euler(turn), at) * held
	return [time, blade.origin, blade.basis.y, -blade.basis.z, HOLD]


static func _key_speed(keys: Array, i: int, channel: int) -> Vector3:
	if keys[i].size() > 3:
		return Vector3.ZERO
	var before := maxi(i - 1, 0)
	var after := mini(i + 1, keys.size() - 1)
	return ((keys[after][channel] as Vector3) - (keys[before][channel] as Vector3)) \
			/ (keys[after][0] - keys[before][0])


## Extra camera rotation of the current swing, as if the body threw its weight.
func get_camera_motion() -> Vector3:
	if _gesture != &"":
		return _gesture_camera(_gesture_time) * (PI / 180.0)
	if not _attack_active:
		return Vector3.ZERO
	return _camera_pose(_attack_time)


## Camera rotation in degrees during a gesture.
func _gesture_camera(_time: float) -> Vector3:
	return Vector3.ZERO


func _camera_pose(_time: float) -> Vector3:
	return Vector3.ZERO


func _get_impact_time(_heavy: bool) -> float:
	return 0.1


## Tip and base of every swinging blade at `time`, in rig space.
func _blade_edges(_time: float) -> Array[PackedVector3Array]:
	return []


## Moment at which the blade leaves its drawn-back position.
func _get_swing_start(heavy: bool) -> float:
	return _get_impact_time(heavy) * (0.7 if heavy else 0.6)


func _draw_trail() -> void:
	_trail.clear_surfaces()
	if not _attack_active:
		_leave_trail()
		return
	var impact := _get_impact_time(_attack_heavy)
	var length := TRAIL_SECONDS_HEAVY if _attack_heavy else TRAIL_SECONDS_QUICK
	if _trail_end < 0.0:
		_trail_end = _find_trail_end(impact)
	var last := minf(impact + 0.012, _trail_end) if _connected else _trail_end
	var to := minf(_attack_time, last)
	# The start is drawn along behind the blade.
	var from := maxf(maxf(_get_swing_start(_attack_heavy), impact - length * 0.7), to - length)
	var gone := (_attack_time - last) / TRAIL_LINGER
	if to - from < 0.008 or gone >= 1.0:
		_drawn = []
		return
	_throw_bits()
	var rows := slash_rows(_blade_edges, from, to)
	_drawn = [rows, 1.0 - maxf(gone, 0.0), _trail_color, float(_cut)]
	_trail_material.set_shader_parameter("white", _white)
	_draw_rows(_trail, _trail_material, rows, _drawn[1], _trail_color, float(_cut))


## The moment after the hit in which the blade has lost most of its speed.
func _find_trail_end(impact: float) -> float:
	var most := minf(impact + (TRAIL_AFTER_HEAVY if _attack_heavy else TRAIL_AFTER_QUICK), _attack_duration - TRAIL_LINGER * 0.5)
	var least := impact + (TRAIL_SECONDS_HEAVY if _attack_heavy else TRAIL_SECONDS_QUICK) * 0.55
	var fastest := 0.0
	var before := _blade_edges(impact - 0.03)
	var time := impact - 0.02
	while time < most:
		var edges := _blade_edges(time)
		var pace := 0.0
		for i in mini(edges.size(), before.size()):
			pace = maxf(pace, edges[i][0].distance_to(before[i][0]))
		fastest = maxf(fastest, pace)
		if time > least and pace < fastest * TRAIL_SLOW:
			return time
		before = edges
		time += 0.01
	return maxf(most, least)


## Whatever is still to be seen of the last cut goes out on its own, while the hands do something else.
func _leave_trail() -> void:
	if not _drawn.is_empty():
		_fading = _drawn
		_drawn = []
	_trail_end = -1.0


func _draw_old_trail(delta: float) -> void:
	_old_trail_mesh.clear_surfaces()
	if _fading.is_empty():
		return
	_fading[1] -= delta / TRAIL_LINGER
	if _fading[1] <= 0.0:
		_fading = []
		return
	_draw_rows(_old_trail_mesh, _old_trail_material, _fading[0], _fading[1], _fading[2], _fading[3])


## High quality: glowing bits and what the character is made of fly off the point of the blade.
func _throw_bits() -> void:
	if not Graphics.high or _trail_node == null or not _trail_node.is_inside_tree():
		return
	if _embers == null:
		_embers = Embers.create(true)
		_embers.top_level = true
		add_child(_embers)
		_embers.global_transform = Transform3D.IDENTITY
		_petals = Petals.create(_theme, true, 40)
		_petals.top_level = true
		add_child(_petals)
		_petals.global_transform = Transform3D.IDENTITY
	var edges := _blade_edges(_attack_time)
	var before := _blade_edges(maxf(_attack_time - 0.012, 0.0))
	if edges.is_empty() or _attack_time > (_get_impact_time(_attack_heavy) + 0.012 if _connected else _trail_end):
		return
	var delta := get_process_delta_time()
	for i in edges.size():
		var to := _trail_node.global_transform * edges[i][0]
		var from := _trail_node.global_transform * before[i][0]
		var back := to - (to - from) * clampf(delta / 0.012, 0.2, 2.0)
		_embers.along(back, to, delta, _trail_color, 75.0 if _attack_heavy else 40.0)
		_petals.along(back, to, delta)


## Draws what the blades of `edges` (time -> [point, base] of every blade) passed between two moments.
static func draw_slash(mesh: ImmediateMesh, material: ShaderMaterial, edges: Callable, from: float, to: float, left: float, color: Color, seed_ := 0.0) -> void:
	_draw_rows(mesh, material, slash_rows(edges, from, to), left, color, seed_)


static func slash_rows(edges: Callable, from: float, to: float) -> Array:
	var rows: Array = []
	for i in TRAIL_STEPS + 1:
		rows.append(edges.call(lerpf(from, to, float(i) / TRAIL_STEPS)))
	for blade in rows[0].size():
		_widen(rows, blade)
	return rows


static func _draw_rows(mesh: ImmediateMesh, material: ShaderMaterial, rows: Array, left: float, color: Color, seed_: float) -> void:
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("left", left)
	material.set_shader_parameter("glow", 2.6 if Graphics.high else 1.0)
	material.set_shader_parameter("seed", seed_ * 3.7)
	for blade in rows[0].size():
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
		for i in TRAIL_STEPS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
				mesh.surface_set_color(Color.WHITE)
				mesh.surface_set_uv(Vector2(float(i + corner.x) / TRAIL_STEPS, corner.y))
				mesh.surface_add_vertex(rows[i + corner.x][blade][corner.y])
		mesh.surface_end()


## A blade that passes right in front of the eye is seen from its thin side. Its light keeps a width all the
## same, always on the side of the hand.
static func _widen(rows: Array, blade: int) -> void:
	var across: Array[Vector3] = []
	var widths := PackedFloat32Array()
	var sum := 0.0
	for i in rows.size():
		var point: Vector3 = rows[i][blade][0]
		var way: Vector3 = rows[mini(i + 1, rows.size() - 1)][blade][0] - rows[maxi(i - 1, 0)][blade][0]
		var side := way.cross(point)
		side = side.normalized() if side.length_squared() > 1e-9 else (across[-1] if i > 0 else Vector3.UP)
		across.append(side)
		widths.append((rows[i][blade][1] - point).dot(side))
		sum += widths[-1]
	var towards := signf(sum) if absf(sum) > 1e-6 else 1.0
	for i in rows.size():
		var point: Vector3 = rows[i][blade][0]
		var least := 0.20 * point.length()
		var missing := least - widths[i] * towards
		if missing > 0.0:
			rows[i][blade][1] += across[i] * towards * missing


func play_equip() -> void:
	_ensure_built()
	_attack_active = false
	_equip_active = true
	_equip_time = 0.0
	_equip_duration = _get_equip_duration()


func _register_material(mat: ShaderMaterial) -> ShaderMaterial:
	_materials.append(mat)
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_meshes.append(mi)
	return mi


func _disable_shadows_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


func _get_attack_duration(_heavy: bool) -> float:
	return 0.32


func _get_equip_duration() -> float:
	return 0.28


func _build_viewmodel(_rig_root: Node3D) -> void:
	pass


func _apply_pose(_delta: float) -> void:
	pass
