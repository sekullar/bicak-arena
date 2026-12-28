extends "res://art/weapons/hanz_viewmodel.gd"
## Hanz in first person with the blade on the path of recorded cuts, for comparison only.

const ClipSource := preload("res://art/preview/clip_source.gd")
## Clip, its speed before and after the hit, how much the eyes turn with the chest, seconds after the hit until the
## blade comes back.
const CUTS := [["Sword_Regular_A", 1.5, 1.15, 0.75, 0.30], ["Sword_Regular_B", 1.5, 1.15, 0.8, 0.30],
		["Sword_Regular_C", 1.6, 1.15, 0.5, 0.30], ["Sword_Regular_B", 1.5, 1.15, 0.8, 0.30]]
const BIG := ["Sword_Attack", 1.25, 1.0, 0.15, 0.36]

var sources: Array = []
## Only this cut, if set.
var only: Array = []
## The cuts of the game with more weight behind them.
var plus := false
var _peaks := {}


func _source(clip: String) -> ClipSource:
	for source: ClipSource in sources:
		if source.player.has_animation(clip):
			return source
	return null


func _plan() -> Array:
	if not only.is_empty():
		return only
	return BIG if _attack_heavy else CUTS[_step % CUTS.size()]


func _clip_time(time: float) -> float:
	var plan := _plan()
	if not _peaks.has(plan[0]):
		_peaks[plan[0]] = _source(plan[0]).peak(plan[0])
	var hit := _get_impact_time(_attack_heavy)
	var past := time - hit
	return _peaks[plan[0]] + (past * plan[1] if past < 0.0 else minf(past, plan[4]) * plan[2])


func _seen(time: float) -> Dictionary:
	var plan := _plan()
	return _source(plan[0]).blade(plan[0], _clip_time(time), plan[3])


func _hand_attack_pose(side: float, time: float) -> Array[Vector3]:
	if plus:
		return _heavier(super(side, time), time)
	if side < 0.0:
		return super(side, time)
	var hit := _get_impact_time(_attack_heavy)
	var end := _get_attack_duration(_attack_heavy)
	var blade: Transform3D = _seen(time).blade
	# A real body does not care whether the eyes see its hands: they stay within a box ahead of them.
	blade.origin = Vector3(_within(blade.origin.x, -0.26, 0.44), _within(blade.origin.y + 0.10, -0.37, 0.02), _within(blade.origin.z, -0.64, -0.40))
	# A blade that points at the eyes is turned away from them.
	var way := blade.basis.y
	if way.z > 0.35:
		var better := Vector3(way.x, way.y, 0.35).normalized()
		blade.basis = Basis(Quaternion(way, better)) * blade.basis
	var hand := blade * _held.affine_inverse()
	var rest := Transform3D(Basis.from_euler(REST_ROT), REST_POS)
	var weight := smoothstep(0.0, hit * 0.6, time) * (1.0 - smoothstep(hit + _plan()[4], end, time))
	hand = rest.interpolate_with(hand, weight)
	return [hand.origin, hand.basis.get_euler()]


## Slows down softly before the borders.
static func _within(value: float, low: float, high: float) -> float:
	var half := (high - low) * 0.5
	return low + half + half * tanh((value - low - half) / half)


func _scabbard_hold() -> float:
	return 0.0 if _attack_active and not plus else super()


## The whole body winds up, throws itself into the blow and is dragged on by the blade before it catches itself.
func _heavier(pose: Array[Vector3], time: float) -> Array[Vector3]:
	var hit := _get_impact_time(_attack_heavy)
	var big := 1.3 if _attack_heavy else 1.0
	var back := sin(PI * clampf(time / (hit * 0.85), 0.0, 1.0))
	var past := time - hit
	var reach := exp(-pow(past / 0.05, 2.0)) if past < 0.0 else exp(-past * 9.0)
	var drag := exp(-past * 5.0) * sin(past * 11.0) if past > 0.0 else 0.0
	var side: float = 0.0 if _attack_heavy else [-1.0, 1.0, -1.0, 0.0][_step]
	if _attack_heavy:
		side = 1.0
	pose[0] += Vector3(-side * 0.09 * back + side * 0.16 * drag, 0.05 * back - 0.13 * drag, 0.10 * back - 0.20 * reach) * big
	pose[1] += Vector3(0.30 * back - 0.35 * drag, 0.0, -side * 0.30 * drag) * big
	return pose


func _camera_pose(time: float) -> Vector3:
	if plus:
		var past := time - _get_impact_time(_attack_heavy)
		var jolt := exp(-past * 9.0) * sin(past * 42.0) * 0.035 if past > 0.0 else 0.0
		return super(time) * 3.2 + Vector3(-jolt, jolt * 0.4, jolt * 0.8)
	var hit := _get_impact_time(_attack_heavy)
	var end := _get_attack_duration(_attack_heavy)
	var lean: Vector3 = _seen(time).lean
	var weight := smoothstep(0.0, hit, time) * (1.0 - smoothstep(hit + _plan()[4] * 0.6, end, time))
	return Vector3(clampf(lean.x * 0.10, -0.09, 0.05), clampf(wrapf(lean.y, -PI, PI) * 0.05, -0.08, 0.08), clampf(lean.z * 0.14, -0.08, 0.08)) * weight
