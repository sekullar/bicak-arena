extends "res://art/weapons/foxi_viewmodel.gd"
## Trial cuts of Foxi: the sickle flies on its chain, once all the way around, before the hand catches it again.

const Tools := preload("res://art/preview/hands/cut_tools.gd")
const REACH := 0.44


func _cut_plane() -> Array[Vector3]:
	match _combo:
		0:
			# Level around the body, from the right.
			return [Vector3(1.0, 0.12, 0.0).normalized(), Vector3(0.0, 0.40, -0.92).normalized()]
		1:
			# A wheel beside the shoulder, from below.
			return [Vector3(0.10, -1.0, 0.1).normalized(), Vector3(-0.25, 0.10, -0.96).normalized()]
	# Steep from over the shoulder.
	return [Vector3(0.50, 0.86, 0.1).normalized(), Vector3(-0.40, 0.35, -0.85).normalized()]


func _cut_angle(time: float) -> float:
	if time <= QUICK_IMPACT or _connected:
		return super(time)
	# Around once more, slower and slower.
	return PI * 0.5 + TAU * (1.0 - pow(1.0 - clampf((time - QUICK_IMPACT) / 0.36, 0.0, 1.0), 1.7))


func _quick_cut(time: float, flowing := true) -> Array[Transform3D]:
	var plane := _cut_plane()
	var angle := _cut_angle(time)
	var out := plane[0] * cos(angle) + plane[1] * sin(angle)
	var ahead := (plane[1] * cos(angle) - plane[0] * sin(angle)).normalized()
	var slip := smoothstep(0.0, QUICK_IMPACT, time) * (1.0 - smoothstep(0.34, 0.50, time))
	# The fist only leads; the chain does the rest.
	var hand_at := Vector3(0.24, -0.26, -0.54) + out * Vector3(0.12, 0.10, 0.10)
	var hand := Transform3D(Basis.looking_at(out, Vector3.UP if absf(out.y) < 0.95 else Vector3.BACK), hand_at)
	var sickle := Transform3D(Basis(out.cross(-ahead), out, -ahead).orthonormalized(), hand_at + out * lerpf(0.02, REACH, slip))
	var rest_hand := Transform3D(Basis.from_euler(RIGHT_REST_ROT), RIGHT_REST_POS)
	var rest_sickle := _held_sickle(rest_hand)
	var home := smoothstep(0.40, 0.62, time)
	hand = hand.interpolate_with(rest_hand, smoothstep(0.30, 0.60, time))
	sickle = sickle.interpolate_with(rest_sickle, home)
	var enter := smoothstep(0.0, 0.03, time) if flowing else 1.0
	return [_from_hand.interpolate_with(hand, enter), _from_sickle.interpolate_with(sickle, enter)]


## Whirls the sickle over the head before it lets go.
func _right_attack_pose(time: float) -> Array[Vector3]:
	if not _attack_heavy:
		return super(time)
	return sample_keys([
		[0.0, RIGHT_REST_POS, RIGHT_REST_ROT, HOLD],
		[0.07, Vector3(0.34, 0.02, -0.46), Vector3(0.90, 0.10, 0.10)],
		[0.17, Vector3(0.36, 0.08, -0.40), Vector3(1.00, 0.00, 0.00), HOLD],
		[HEAVY_IMPACT, Vector3(0.18, -0.10, -0.68), Vector3(-0.30, 0.08, -0.16)],
		[0.36, Vector3(0.17, -0.14, -0.70), Vector3(-0.40, 0.10, -0.12), HOLD],
		[0.50, Vector3(0.44, -0.20, -0.24), Vector3(0.40, -0.25, 0.32)],
		[0.62, Vector3(0.46, -0.24, -0.22), Vector3(0.45, -0.25, 0.32), HOLD],
		[0.90, Vector3(0.30, -0.18, -0.48), Vector3(0.10, 0.22, 0.12)],
		[HEAVY_DURATION, RIGHT_REST_POS, RIGHT_REST_ROT, HOLD],
	], time)


func _sickle_attack_transform(time: float, right_pose: Array[Vector3]) -> Transform3D:
	if not _attack_heavy or time >= HEAVY_IMPACT:
		return super(time, right_pose)
	var angle := TAU * 1.5 * pow(time / 0.19, 1.3)
	var out := Vector3(cos(angle), 0.16, -sin(angle)).normalized()
	var ahead := Vector3(-sin(angle), 0.0, -cos(angle))
	var hub := right_pose[0] + Vector3(0.0, 0.09, 0.0)
	var whirl := Transform3D(Basis(out.cross(-ahead), out, -ahead).orthonormalized(), hub + out * 0.40)
	var begin := super(0.0, right_pose).interpolate_with(whirl, smoothstep(0.0, 0.06, time))
	return begin.interpolate_with(super(HEAVY_IMPACT, right_pose), pow(clampf((time - 0.18) / (HEAVY_IMPACT - 0.18), 0.0, 1.0), 1.4))


func _camera_pose(time: float) -> Vector3:
	if _attack_heavy:
		return Tools.camera(time, HEAVY_IMPACT, Vector3(-4.5, 1.5, 2.0), 1.2)
	return Tools.camera(time, QUICK_IMPACT, [Vector3(0.0, 3.0, 2.6), Vector3(2.4, 0.0, 0.0), Vector3(-3.0, 1.0, 1.0)][_combo], 0.4)
