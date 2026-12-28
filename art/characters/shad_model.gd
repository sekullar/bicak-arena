extends "res://art/characters/duel_model.gd"
## Shad: an assassin half swallowed by his own shadow. A deep hood hides everything but a split burning gaze;
## a torn cape, wrapped limbs, dark plates with light breaking through the cracks, one large blade on a shoulder.

const HIT := 0.07
const HIT_END := 0.32
const BLOW := 0.24
const BLOW_END := 1.0

var _suit: Material
var _plate: Material
var _wrap: Material
var _cape: Material
var _blade: Material
var _glow: Material


func _get_attack_duration(heavy: bool) -> float:
	return BLOW_END if heavy else HIT_END


func _get_attack_impact(heavy: bool) -> float:
	return BLOW if heavy else HIT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([ShadWeapon.CAPE, ShadWeapon.GLOW, ShadWeapon.PLATE, ShadWeapon.WRAP])


#region Movement

func _make_moves() -> void:
	# Low and sideways like a cat, one blade ahead, the other drawn back.
	_heft = 58.0
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.16, 0.0), HIPS_TURN: Vector3(-0.14, -0.42, 0.0), TORSO: Vector3(-0.24, 0.30, 0.0), HEAD: Vector3(0.24, 0.10, 0.0),
		L: Vector3(-0.20, 0.16, -0.42), L_BLADE: Vector3(0.42, 0.56, -0.71), L_EDGE: Vector3(0.0, -0.8, -0.6),
		R: Vector3(0.36, 0.05, -0.12), R_BLADE: Vector3(0.10, -0.14, -0.98), R_EDGE: Vector3(0.3, -1.0, 0.1),
		FOOT_L: Vector3(-0.17, 0.0, -0.30), FOOT_R: Vector3(0.20, 0.0, 0.28),
	})
	_stance = s
	# Runs bent forward, both blades trailing behind like wings.
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.11, 0.0), HIPS_TURN: Vector3(-0.30, 0.0, 0.0), TORSO: Vector3(-0.42, 0.0, 0.0), HEAD: Vector3(0.62, 0.0, 0.0),
		R: Vector3(0.36, 0.06, 0.20), L: Vector3(-0.36, 0.06, 0.20), R_BLADE: Vector3(0.30, -0.10, 0.94), L_BLADE: Vector3(-0.30, -0.10, 0.94),
		R_EDGE: Vector3(0.4, -1.0, 0.0), L_EDGE: Vector3(-0.4, -1.0, 0.0), R_ELBOW: Vector3(0.6, 0.7, 0.6), L_ELBOW: Vector3(-0.6, 0.7, 0.6),
	})
	_air = change(s, {
		HIPS: Vector3(0.0, 0.02, 0.0), HIPS_TURN: Vector3(-0.35, -0.10, 0.0), TORSO: Vector3(-0.20, 0.10, 0.0), HEAD: Vector3(0.45, 0.0, 0.0),
		R: Vector3(0.46, 0.34, -0.06), R_BLADE: Vector3(0.75, 0.30, 0.58), L: Vector3(-0.44, 0.26, -0.18), L_BLADE: Vector3(-0.78, 0.35, 0.50),
		FOOT_L: Vector3(-0.15, 0.42, -0.26), FOOT_R: Vector3(0.16, 0.22, 0.34), MISC: Vector3(0.0, -0.3, -1.0),
	})
	var step := change(s, {HIPS: Vector3(0.0, -0.21, -0.12), FOOT_R: Vector3(0.18, 0.0, -0.44), FOOT_L: Vector3(-0.18, 0.0, 0.30), L: Vector3(-0.40, 0.10, 0.02), L_BLADE: Vector3(-0.5, 0.2, -0.85)})
	_moves[&"right"] = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS_TURN: Vector3(-0.10, -0.55, 0.0), TORSO: Vector3(-0.10, -0.45, 0.0), R: Vector3(0.42, 0.42, -0.04), R_BLADE: Vector3(0.62, 0.62, 0.48), R_EDGE: Vector3(0.5, 0.2, -0.8)}), SETTLE],
		[HIT, change(step, {HIPS_TURN: Vector3(-0.16, 0.20, 0.0), TORSO: Vector3(-0.28, 0.20, 0.0), R: Vector3(0.06, 0.24, -0.52), R_BLADE: Vector3(0.12, 0.10, -0.98), R_EDGE: Vector3(-0.9, -0.4, -0.1)}), EVEN],
		[0.12, change(step, {HIPS_TURN: Vector3(-0.18, 0.40, 0.0), TORSO: Vector3(-0.32, 0.62, 0.1), R: Vector3(-0.30, 0.04, -0.34), R_BLADE: Vector3(-0.90, -0.32, -0.28), R_EDGE: Vector3(-0.2, -0.4, 0.9)}), EVEN],
		[0.18, change(step, {HIPS_TURN: Vector3(-0.18, 0.44, 0.0), TORSO: Vector3(-0.30, 0.70, 0.1), R: Vector3(-0.32, 0.02, -0.30), R_BLADE: Vector3(-0.92, -0.36, 0.10), R_EDGE: Vector3(0.2, -0.4, 0.9)}), SETTLE],
		[HIT_END, null, SMOOTH],
	]
	var other := change(s, {HIPS: Vector3(0.0, -0.20, -0.10), FOOT_L: Vector3(-0.17, 0.0, -0.46), FOOT_R: Vector3(0.20, 0.0, 0.32), R: Vector3(0.42, 0.10, 0.04)})
	_moves[&"left"] = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS_TURN: Vector3(-0.10, 0.20, 0.0), TORSO: Vector3(-0.10, 0.60, 0.0), L: Vector3(-0.42, 0.10, -0.10), L_BLADE: Vector3(-0.70, -0.40, 0.58), L_EDGE: Vector3(-0.5, -0.3, -0.8)}), SETTLE],
		[HIT, change(other, {HIPS_TURN: Vector3(-0.16, -0.30, 0.0), TORSO: Vector3(-0.22, -0.10, 0.0), L: Vector3(-0.06, 0.22, -0.52), L_BLADE: Vector3(-0.12, 0.10, -0.98), L_EDGE: Vector3(0.9, 0.4, -0.1)}), EVEN],
		[0.12, change(other, {HIPS_TURN: Vector3(-0.18, -0.50, 0.0), TORSO: Vector3(-0.10, -0.55, -0.1), L: Vector3(0.26, 0.42, -0.36), L_BLADE: Vector3(0.80, 0.52, -0.28), L_EDGE: Vector3(0.3, 0.5, 0.8)}), EVEN],
		[0.18, change(other, {HIPS_TURN: Vector3(-0.18, -0.54, 0.0), TORSO: Vector3(-0.08, -0.62, -0.1), L: Vector3(0.28, 0.46, -0.32), L_BLADE: Vector3(0.82, 0.55, 0.10), L_EDGE: Vector3(0.0, 0.5, 0.9)}), SETTLE],
		[HIT_END, null, SMOOTH],
	]
	# Crouches with crossed blades, springs forward and tears both apart.
	var crossed := change(s, {HIPS: Vector3(0.0, -0.30, 0.04), HIPS_TURN: Vector3(-0.20, 0.0, 0.0), TORSO: Vector3(-0.45, 0.0, 0.0), HEAD: Vector3(0.50, 0.0, 0.0), R: Vector3(-0.16, 0.34, -0.36), R_BLADE: Vector3(-0.66, 0.64, -0.40),
			L: Vector3(0.16, 0.28, -0.40), L_BLADE: Vector3(0.66, 0.64, -0.40), R_EDGE: Vector3(-0.6, -0.4, -0.7), L_EDGE: Vector3(0.6, -0.4, -0.7), R_ELBOW: Vector3(0.7, -0.8, -0.3), L_ELBOW: Vector3(-0.7, -0.8, -0.3)})
	var sprung := change(s, {HIPS: Vector3(0.0, -0.18, -0.18), HIPS_TURN: Vector3(-0.10, 0.0, 0.0), FOOT_R: Vector3(0.20, 0.0, -0.52), FOOT_L: Vector3(-0.20, 0.0, 0.36), HEAD: Vector3(0.10, 0.0, 0.0)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.13, crossed, SETTLE],
		[0.19, crossed, SMOOTH],
		[BLOW, change(sprung, {TORSO: Vector3(-0.10, 0.0, 0.0), R: Vector3(0.14, 0.30, -0.50), R_BLADE: Vector3(0.10, 0.30, -0.95), L: Vector3(-0.14, 0.26, -0.50), L_BLADE: Vector3(-0.10, 0.20, -0.97), R_EDGE: Vector3(1.0, 0.0, 0.0), L_EDGE: Vector3(-1.0, 0.0, 0.0)}), FAST],
		[0.30, change(sprung, {TORSO: Vector3(0.16, 0.0, 0.0), R: Vector3(0.50, 0.26, -0.20), R_BLADE: Vector3(0.92, 0.0, -0.38), L: Vector3(-0.50, 0.22, -0.20), L_BLADE: Vector3(-0.92, 0.0, -0.38), R_EDGE: Vector3(0.4, 0.0, 0.9), L_EDGE: Vector3(-0.4, 0.0, 0.9)}), EVEN],
		[0.50, change(sprung, {TORSO: Vector3(0.20, 0.0, 0.0), R: Vector3(0.52, 0.18, 0.02), R_BLADE: Vector3(0.90, -0.12, 0.42), L: Vector3(-0.52, 0.14, 0.02), L_BLADE: Vector3(-0.90, -0.12, 0.42), R_EDGE: Vector3(-0.4, 0.0, 0.9), L_EDGE: Vector3(0.4, 0.0, 0.9)}), SETTLE],
		[BLOW_END, null, SMOOTH],
	]
	# A low whirl on one foot.
	var spin := change(s, {HIPS: Vector3(0.0, -0.24, 0.0), HIPS_TURN: Vector3(-0.05, 0.0, 0.0), TORSO: Vector3(-0.16, 0.0, 0.0), HEAD: Vector3(0.1, -0.5, 0.0), R: Vector3(0.52, 0.26, -0.06), R_BLADE: Vector3(0.95, 0.05, 0.30),
			L: Vector3(-0.50, 0.12, -0.10), L_BLADE: Vector3(-0.95, -0.10, -0.30), R_EDGE: Vector3(-0.3, 0.0, 0.95), L_EDGE: Vector3(-0.3, 0.0, -0.95), FOOT_L: Vector3(-0.10, 0.0, -0.05), FOOT_R: Vector3(0.44, 0.10, 0.10)})
	var whirl: Array = [[0.0, null, SMOOTH], [0.04, change(spin, {HIPS_TURN: Vector3(-0.05, 0.6, 0.0)}), SETTLE]]
	for i in 7:
		var angle := 0.6 - (TAU + 0.6) * (i + 1) / 7.0
		whirl.append([0.04 + 0.046 * (i + 1), _spun(spin, angle), EVEN])
	whirl.append([0.3621, change(spin, {HIPS_TURN: Vector3(-0.05, 0.0, 0.0)}), EVEN])
	whirl.append([0.45, null, SMOOTH])
	_moves[&"claws"] = whirl
	# Throws his own shadow ahead.
	_moves[&"shade"] = [
		[0.0, null, SMOOTH],
		[0.08, change(s, {HIPS: Vector3(0.0, -0.24, 0.08), TORSO: Vector3(-0.10, 0.70, 0.0), L: Vector3(-0.36, 0.10, 0.12), L_BLADE: Vector3(-0.3, -0.5, 0.8)}), SETTLE],
		[0.16, change(s, {HIPS: Vector3(0.0, -0.20, -0.16), HIPS_TURN: Vector3(-0.20, -0.50, 0.0), TORSO: Vector3(-0.34, -0.10, 0.0), L: Vector3(-0.16, 0.34, -0.53), L_BLADE: Vector3(-0.2, 0.95, -0.2), FOOT_L: Vector3(-0.17, 0.0, -0.52)}), FAST],
		[0.26, change(s, {HIPS: Vector3(0.0, -0.20, -0.16), HIPS_TURN: Vector3(-0.20, -0.50, 0.0), TORSO: Vector3(-0.32, -0.12, 0.0), L: Vector3(-0.16, 0.36, -0.53), L_BLADE: Vector3(-0.2, 0.97, -0.1), FOOT_L: Vector3(-0.17, 0.0, -0.52)}), SETTLE],
		[0.40, null, SMOOTH],
	]
	_moves[&"command"] = _moves[&"shade"]
	# Draws the edges along each other and throws his arms apart.
	_moves[&"sharpen"] = [
		[0.0, null, SMOOTH],
		[0.11, change(s, {TORSO: Vector3(-0.30, 0.0, 0.0), HEAD: Vector3(0.0, 0.0, 0.0), R: Vector3(0.20, 0.22, -0.40), R_BLADE: Vector3(-0.86, 0.50, -0.10), L: Vector3(-0.12, 0.16, -0.46), L_BLADE: Vector3(0.86, 0.50, -0.05), R_EDGE: Vector3(-0.5, -0.8, 0.0), L_EDGE: Vector3(-0.5, 0.8, 0.0)}), SETTLE],
		[0.31, change(s, {TORSO: Vector3(-0.16, 0.0, 0.0), HEAD: Vector3(-0.05, 0.0, 0.0), R: Vector3(0.36, 0.34, -0.34), R_BLADE: Vector3(-0.86, 0.50, -0.10), L: Vector3(-0.32, 0.28, -0.38), L_BLADE: Vector3(0.86, 0.50, -0.05), R_EDGE: Vector3(-0.5, -0.8, 0.0), L_EDGE: Vector3(-0.5, 0.8, 0.0)}), SMOOTH],
		[0.38, change(s, {HIPS: Vector3(0.0, -0.10, -0.04), HIPS_TURN: Vector3(-0.02, -0.1, 0.0), TORSO: Vector3(0.18, 0.0, 0.0), HEAD: Vector3(-0.12, 0.0, 0.0), R: Vector3(0.48, 0.06, -0.10), R_BLADE: Vector3(0.62, -0.40, -0.68), L: Vector3(-0.48, 0.06, -0.10), L_BLADE: Vector3(-0.62, -0.40, -0.68)}), FAST],
		[0.46, change(s, {HIPS: Vector3(0.0, -0.10, -0.04), HIPS_TURN: Vector3(-0.02, -0.1, 0.0), TORSO: Vector3(0.20, 0.0, 0.0), HEAD: Vector3(-0.12, 0.0, 0.0), R: Vector3(0.48, 0.05, -0.08), R_BLADE: Vector3(0.64, -0.42, -0.64), L: Vector3(-0.48, 0.05, -0.08), L_BLADE: Vector3(-0.64, -0.42, -0.64)}), SMOOTH],
		[0.55, null, SMOOTH],
	]
	# Kneels, gathers the shadows, shoots away.
	var kneel := change(crossed, {HIPS: Vector3(0.0, -0.42, 0.06), TORSO: Vector3(-0.60, 0.0, 0.0), HEAD: Vector3(0.10, 0.0, 0.0), FOOT_L: Vector3(-0.19, 0.0, -0.32), FOOT_R: Vector3(0.20, 0.02, 0.40), MISC: Vector3(0.0, 0.0, -0.9)})
	_moves[&"umbra"] = [
		[0.0, null, SMOOTH],
		[0.13, kneel, SETTLE],
		[0.29, change(kneel, {HEAD: Vector3(0.62, 0.0, 0.0)}), SMOOTH],
		[0.38, change(_run, {HIPS: Vector3(0.0, -0.22, -0.10), TORSO: Vector3(-0.70, 0.0, 0.0), HEAD: Vector3(0.85, 0.0, 0.0), R: Vector3(0.42, 0.10, 0.28), L: Vector3(-0.42, 0.10, 0.28)}), FAST],
		[0.76, change(_run, {HIPS: Vector3(0.0, -0.20, -0.10), TORSO: Vector3(-0.66, 0.0, 0.0), HEAD: Vector3(0.80, 0.0, 0.0), R: Vector3(0.42, 0.10, 0.28), L: Vector3(-0.42, 0.10, 0.28)}), SMOOTH],
		[0.90, null, SMOOTH],
	]


func _spun(pose: PackedVector3Array, angle: float) -> PackedVector3Array:
	var turn := Basis(Vector3.UP, angle)
	return change(pose, {HIPS_TURN: pose[HIPS_TURN] + Vector3(0.0, angle, 0.0), FOOT_L: turn * pose[FOOT_L], FOOT_R: turn * pose[FOOT_R]})


func _stroke_name() -> StringName:
	return &"heavy" if _attack_heavy else (&"right" if _attack_hand > 0 else &"left")


func _pump(pose: PackedVector3Array, stride: float) -> void:
	pose[L] += Vector3(-0.02 * stride, 0.02 * stride, 0.05 * stride)
	pose[R] += Vector3(-0.02 * stride, -0.02 * stride, -0.05 * stride)
	pose[L_BLADE] += Vector3(0.0, sin(_idle_time * 11.0) * 0.04, 0.0)
	pose[R_BLADE] += Vector3(0.0, cos(_idle_time * 11.0) * 0.04, 0.0)

#endregion

#region Body

func _build_character(root: Node3D) -> void:
	_suit = _register_material(ShadWeapon.suit())
	_plate = _register_material(ShadWeapon.plate())
	_wrap = _register_material(ShadWeapon.wrap())
	_cape = _register_material(ShadWeapon.cape())
	_blade = _register_material(ShadWeapon.blade())
	_glow = _register_material(ShadWeapon.glow())
	_build_skeleton(root, 0.092, 0.200)
	_build_waist()
	_build_chest()
	_build_hood()
	for side: float in [-1.0, 1.0]:
		_build_slim_leg(side)
		_build_blade_arm(side)
	_right_weapon = _node(_right_forearm, "Blade", Vector3(0.0, -LOWER, 0.0))
	_left_weapon = _node(_left_forearm, "Blade", Vector3(0.0, -LOWER, 0.0))
	var kinds := {"blade": _blade, "glow": _glow, "plate": _plate, "wrap": _wrap}
	for weapon: Node3D in [_right_weapon, _left_weapon]:
		for part: Array in ShadWeapon.blade_parts():
			_add_part(weapon, part[0], kinds[part[1]], "Blade")
	_make_moves()


## Bent plate that ends in a point: [mesh] along +Y.
static func _fang(length: float, width: float, bend := 0.10) -> ArrayMesh:
	return ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(0.0, -0.02, 0.0), Vector3(0.0, length * 0.30, bend * 0.25), Vector3(0.0, length * 0.68, bend * 0.10), Vector3(0.0, length, -bend)]),
		PackedFloat32Array([width * 0.75, width, width * 0.62, 0.002]), PackedFloat32Array([0.84, 1.0, 1.08, 1.16]), 8, Vector2(1.0, 0.34))


## A crack of light: a thin jagged line.
static func _crack(points: Array, width := 0.0045) -> ArrayMesh:
	var way := PackedVector3Array(points)
	var thick := PackedFloat32Array()
	var tones := PackedFloat32Array()
	for i in way.size():
		thick.append(width * (0.25 if i == 0 or i == way.size() - 1 else 1.0))
		tones.append(1.0)
	return ToonSculpt.curved_tube_shaded(way, thick, tones, 5)


func _build_waist() -> void:
	_add_part(_hips, ToonSculpt.cached("shad2_hips", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.108, 0.096, -0.11, 0.0, 0.8], [0.138, 0.118, -0.01, 0.0, 0.98], [0.118, 0.100, 0.09, 0.0, 0.94]], 16)), _suit, "Hips")
	_add_part(_hips, MorviWeapon.merge_cached("shad2_belt", func() -> Array:
		var parts: Array = []
		for i in 3:
			var tilt := [-9.0, 7.0, -2.0][i] as float
			parts.append([ToonSculpt.sculpted_lathe([[0.128, 0.110, -0.018, 0.0, 0.84], [0.142, 0.122, -0.008, 0.0, 1.06], [0.142, 0.122, 0.008, 0.0, 1.06], [0.128, 0.110, 0.018, 0.0, 0.84]], 20), MorviWeapon.xf(Vector3(0.0, 0.040 + 0.024 * i, 0.0), Vector3(0.0, 0.0, tilt))])
		# Long torn cloths in front and behind.
		parts.append([DuelSculpt.cloth(0.130, 0.090, 0.52, 1.5, 0.010, 0.020, 0.34, 0.4), MorviWeapon.xf(Vector3(0.0, 0.050, -0.134), Vector3(0.0, 180.0, 0.0))])
		for side: float in [-1.0, 1.0]:
			parts.append([DuelSculpt.cloth(0.120, 0.120, 0.40, 1.5, 0.012, 0.020, 0.40, side), MorviWeapon.xf(Vector3(side * 0.128, 0.060, 0.040), Vector3(-6.0, side * 62.0, 0.0))])
		return parts), _wrap, "Belt")
	_add_part(_hips, MorviWeapon.merge_cached("shad2_hip_plates", func() -> Array:
		var parts: Array = [[ToonSculpt.chamfered_block(Vector3(0.060, 0.060, 0.020), 0.014, 1.0, 1.0), MorviWeapon.xf(Vector3(0.0, 0.064, -0.136), Vector3(0.0, 0.0, 45.0))]]
		for side: float in [-1.0, 1.0]:
			parts.append([_fang(0.21, 0.050, 0.04), MorviWeapon.xf(Vector3(side * 0.138, 0.060, -0.060), Vector3(0.0, side * 60.0, 180.0 + side * 8.0))])
			# Throwing knives on the thigh strap side.
			for i in 3:
				parts.append([_fang(0.090, 0.012, 0.0), MorviWeapon.xf(Vector3(side * (0.150 + 0.006 * i), 0.010, 0.010 + 0.030 * i), Vector3(8.0, 0.0, 180.0 + side * 12.0))])
		return parts), _plate, "HipPlates")
	_add_part(_hips, MorviWeapon.merge_cached("shad2_buckle", func() -> Array:
		return [[ToonSculpt.chamfered_block(Vector3(0.026, 0.026, 0.014), 0.006), MorviWeapon.xf(Vector3(0.0, 0.064, -0.148), Vector3(0.0, 0.0, 45.0))]]), _glow, "Buckle")


func _build_chest() -> void:
	_add_part(_torso, ToonSculpt.cached("shad2_body", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.108, 0.092, 0.0, 0.0, 0.8], [0.116, 0.098, 0.10, -0.004, 0.96], [0.164, 0.120, 0.29, -0.008, 1.04], [0.170, 0.116, 0.375, 0.0, 1.0], [0.080, 0.076, 0.450, 0.0, 0.86]], 20)), _suit, "Body")
	_add_part(_torso, MorviWeapon.merge_cached("shad2_armor", func() -> Array:
		# Slanting plates that overlap from one shoulder down to the other hip.
		var parts: Array = []
		for side: float in [-1.0, 1.0]:
			parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
				var a := side * lerpf(0.10, 1.05, u)
				var low := lerpf(0.235, 0.300, u)
				return Vector3(sin(a) * lerpf(0.176, 0.170, v), lerpf(0.395, low, v), -cos(a) * lerpf(0.128, 0.142, v) - 0.008),
				DuelSculpt.steps(6), DuelSculpt.steps(4), 0.018, func(u: float, v: float) -> float: return 0.94 + 0.14 * v - 0.10 * u), Transform3D.IDENTITY])
			for i in 3:
				parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
					var a := side * lerpf(0.07, 1.15 - 0.10 * i, u)
					var wide := 0.146 - 0.012 * i
					var y := 0.232 - 0.056 * i + 0.055 * u
					return Vector3(sin(a) * wide, y - 0.044 * v * (1.0 - 0.6 * u), -cos(a) * (wide - 0.018 + 0.007 * v) - 0.008),
					DuelSculpt.steps(5), DuelSculpt.steps(2), 0.012, func(_u: float, v: float) -> float: return 0.88 + 0.22 * v), Transform3D.IDENTITY])
		# Spine.
		for i in 5:
			parts.append([ToonSculpt.chamfered_block(Vector3(0.050 - 0.004 * i, 0.046, 0.030), 0.012, 0.6, 0.8), MorviWeapon.xf(Vector3(0.0, 0.370 - 0.074 * i, 0.112 - 0.004 * i), Vector3(-14.0, 0.0, 0.0))])
		return parts), _plate, "Armor")
	_add_part(_torso, MorviWeapon.merge_cached("shad2_cracks", func() -> Array:
		# The shadow inside glows through the cracks around the heart.
		var parts: Array = [[ToonSculpt.chamfered_block(Vector3(0.030, 0.042, 0.018), 0.008, 1.0, 0.7), MorviWeapon.xf(Vector3(0.0, 0.300, -0.142), Vector3(0.0, 0.0, 45.0))]]
		for way: Array in [
				[Vector3(0.012, 0.310, -0.147), Vector3(0.046, 0.334, -0.148), Vector3(0.070, 0.326, -0.144), Vector3(0.108, 0.362, -0.124)],
				[Vector3(-0.012, 0.306, -0.147), Vector3(-0.040, 0.300, -0.150), Vector3(-0.066, 0.332, -0.146), Vector3(-0.090, 0.322, -0.140)],
				[Vector3(-0.040, 0.300, -0.150), Vector3(-0.058, 0.274, -0.150), Vector3(-0.084, 0.270, -0.142)],
				[Vector3(0.0, 0.284, -0.146), Vector3(0.010, 0.240, -0.142), Vector3(-0.004, 0.190, -0.134), Vector3(0.008, 0.140, -0.122), Vector3(0.0, 0.080, -0.110)]]:
			parts.append([_crack(way), Transform3D.IDENTITY])
		return parts), _glow, "Cracks")
	_add_part(_torso, MorviWeapon.merge_cached("shad2_mantle", func() -> Array:
		# Two layers over the shoulders with torn edges, and the thick folds of the cowl.
		var parts: Array = []
		for layer in 2:
			parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
				var a := lerpf(0.42, TAU - 0.42, u)
				var ragged := 0.035 * sin(u * 47.0 + layer * 2.0) + 0.022 * sin(u * 83.0)
				var long := (0.215 if layer == 0 else 0.130) * (1.0 + 0.55 * maxf(-cos(a), 0.0)) + ragged * v
				var wide := 0.090 + (0.165 + 0.012 * (1 - layer)) * sin(minf(v * 1.9, 1.0) * PI * 0.5)
				var deep := 0.085 + 0.085 * sin(minf(v * 1.7, 1.0) * PI * 0.5)
				var fold := 0.007 * cos(a * 11.0 + layer) * v
				return Vector3(sin(a) * (wide + fold), 0.462 - long * v * (0.55 + 0.45 * v), -cos(a) * (deep + fold) + 0.012),
				DuelSculpt.steps(40), DuelSculpt.steps(6), 0.011, func(u: float, v: float) -> float: return 1.02 + 0.10 * cos(lerpf(0.42, TAU - 0.42, u) * 11.0 + layer) * v - (0.18 if layer == 0 else 0.04) * v), Transform3D.IDENTITY])
		parts.append([ToonSculpt.sculpted_lathe([[0.088, 0.086, 0.418, 0.0, 0.80], [0.130, 0.122, 0.436, 0.004, 1.02], [0.124, 0.118, 0.468, 0.010, 1.04], [0.096, 0.094, 0.496, 0.014, 0.84]], 22, true, true, 0.05, 5.0), Transform3D.IDENTITY])
		return parts), _cape, "Mantle")
	_add_part(_torso, MorviWeapon.merge_cached("shad2_shoulder", func() -> Array:
		# Heavy layered blade on the left shoulder only.
		var parts: Array = []
		for i in 3:
			parts.append([_fang(0.36 - 0.075 * i, 0.066 - 0.008 * i, 0.12), MorviWeapon.xf(Vector3(-0.150 - 0.036 * i, 0.420 - 0.046 * i, 0.010), Vector3(14.0 + 6.0 * i, 0.0, 44.0 + 23.0 * i))])
		return parts), _plate, "Shoulder")
	# The cape hangs in two torn halves.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var half := _node(_torso, "CapeLeft" if i == 0 else "CapeRight", Vector3(side * 0.080, 0.420, 0.150))
		_add_part(half, MorviWeapon.merge_cached("shad2_cape_%d" % i, func() -> Array:
			return [[DuelSculpt.cloth(0.190, 0.270, 0.98 - 0.12 * i, 2.5, 0.022, 0.050, 0.42, i * 2.3), MorviWeapon.xf(Vector3.ZERO, Vector3(-4.0, side * 14.0, 0.0))]]), _cape, "Cape")
		if i == 0:
			_cloak_left = half
		else:
			_cloak_right = half


func _build_hood() -> void:
	_add_part(_head, MorviWeapon.merge_cached("shad2_head", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([[0.050, 0.050, -0.08, 0.0, 0.7], [0.052, 0.056, -0.02, -0.010, 0.8], [0.080, 0.090, 0.040, -0.010, 0.7], [0.094, 0.104, 0.130, 0.0, 0.7], [0.080, 0.090, 0.220, 0.006, 0.7]], 14), Transform3D.IDENTITY]]), _suit, "Head")
	_add_part(_head, MorviWeapon.merge_cached("shad2_mask", func() -> Array:
		# Smooth mask of two halves; the gap between them burns.
		var parts: Array = []
		for side: float in [-1.0, 1.0]:
			parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
				var a := side * lerpf(0.045, 1.05, u)
				var y := lerpf(0.215, -0.045 + 0.085 * u, v)
				var wide := 0.106 * (1.0 - 0.42 * pow(v, 2.2))
				return Vector3(sin(a) * wide, y, -cos(a) * (0.120 - 0.010 * v) - 0.022 * sin(v * PI) * (1.0 - u)),
				DuelSculpt.steps(7), DuelSculpt.steps(9), 0.014, func(u: float, v: float) -> float: return 1.10 - 0.25 * u - 0.10 * v), Transform3D.IDENTITY])
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.010, 0.150, -0.150), Vector3(side * 0.052, 0.176, -0.134), Vector3(side * 0.100, 0.214, -0.082)]),
					PackedFloat32Array([0.010, 0.014, 0.003]), PackedFloat32Array([1.0, 1.15, 1.0]), 6), Transform3D.IDENTITY])
		return parts), _plate, "Mask")
	_add_part(_head, MorviWeapon.merge_cached("shad2_gaze", func() -> Array:
		var parts: Array = []
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.012, 0.118, -0.152), Vector3(side * 0.044, 0.136, -0.143), Vector3(side * 0.086, 0.170, -0.104)]),
					PackedFloat32Array([0.004, 0.0125, 0.002]), PackedFloat32Array([1.0, 1.0, 1.0]), 6, Vector2(0.8, 1.0)), Transform3D.IDENTITY])
		parts.append([_crack([Vector3(0.0, 0.205, -0.128), Vector3(0.003, 0.160, -0.146), Vector3(-0.003, 0.090, -0.150), Vector3(0.002, 0.020, -0.136), Vector3(0.0, -0.030, -0.118)], 0.0045), Transform3D.IDENTITY])
		parts.append([_crack([Vector3(0.040, 0.110, -0.142), Vector3(0.052, 0.078, -0.134), Vector3(0.044, 0.050, -0.130), Vector3(0.056, 0.020, -0.116)], 0.0035), Transform3D.IDENTITY])
		return parts), _glow, "Gaze")
	_add_part(_head, MorviWeapon.merge_cached("shad2_hood", func() -> Array:
		# Deep pointed hood; its rim overhangs the mask.
		var shell := DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			# u goes round from the left rim over the back to the right rim, v from the crown down.
			var a := lerpf(0.60, TAU - 0.60, u)
			var rim := pow(absf(u - 0.5) * 2.0, 6.0)
			var out := sin(minf(v * 1.45, 1.0) * PI * 0.5)
			var wide := 0.150 * out * (1.0 - 0.16 * smoothstep(0.65, 1.0, v))
			var deep := 0.168 * out * (1.0 - 0.20 * smoothstep(0.6, 1.0, v))
			var y := 0.318 - 0.360 * pow(v, 1.55)
			var peak := 0.075 * rim * (1.0 - v)
			return Vector3(sin(a) * wide, y - 0.030 * rim * v, -cos(a) * deep - peak + 0.012 + 0.050 * pow(1.0 - v, 2.0) * (1.0 - rim)),
			DuelSculpt.steps(26), DuelSculpt.steps(10), 0.016, func(u: float, v: float) -> float: return 1.06 - 0.10 * v + 0.05 * cos(u * 60.0))
		var parts: Array = [[shell, Transform3D.IDENTITY]]
		# Thick rolled rim, meeting in a point above the brow.
		var way := PackedVector3Array()
		var thick := PackedFloat32Array()
		var tones := PackedFloat32Array()
		for i in 19:
			var t := i / 18.0 * 2.0 - 1.0
			var h := 1.0 - absf(t)
			way.append(Vector3(signf(t) * 0.128 * pow(absf(sin(minf(absf(t) * 1.25, 1.0) * PI * 0.5)), 0.8) * (1.0 - 0.25 * smoothstep(0.75, 1.0, absf(t))), lerpf(-0.045, 0.300, pow(h, 0.62)), -0.108 - 0.066 * smoothstep(0.30, 1.0, h)))
			thick.append(0.015)
			tones.append(1.10)
		parts.append([ToonSculpt.curved_tube_shaded(way, thick, tones, 7), Transform3D.IDENTITY])
		# Crown between the two rims.
		parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			var t := u * 2.0 - 1.0
			var h := 1.0 - absf(t) * 0.5
			var front := Vector3(signf(t) * 0.128 * pow(absf(sin(minf(absf(t) * 0.5 * 1.25, 1.0) * PI * 0.5)), 0.8), lerpf(-0.045, 0.300, pow(h, 0.62)), -0.108 - 0.066 * smoothstep(0.30, 1.0, h))
			var behind := Vector3(t * 0.085, 0.312 - 0.055 * t * t, 0.050)
			return front.lerp(behind, v) + Vector3.UP * 0.020 * sin(v * PI),
			DuelSculpt.steps(12), DuelSculpt.steps(5), 0.014, func(_u: float, v: float) -> float: return 1.10 - 0.06 * v), Transform3D.IDENTITY])
		# Tail of the hood falls onto the back.
		parts.append([_fang(0.24, 0.060, -0.05), MorviWeapon.xf(Vector3(0.0, 0.280, 0.095), Vector3(118.0, 0.0, 0.0))])
		return parts), _cape, "Hood")


func _build_slim_leg(side: float) -> void:
	var hip := _left_leg if side < 0.0 else _right_leg
	var shin := _left_shin if side < 0.0 else _right_shin
	var foot := _left_foot if side < 0.0 else _right_foot
	_add_part(hip, ToonSculpt.cached("shad2_thigh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.052, 0.054, -0.44, 0.0, 0.8], [0.066, 0.072, -0.24, -0.004, 0.97], [0.082, 0.088, -0.08, 0.0, 1.03], [0.066, 0.070, 0.02, 0.0, 0.92]], 14)), _suit, "Thigh")
	_add_part(hip, MorviWeapon.merge_cached("shad2_thigh_plate_%d" % side, func() -> Array:
		return [[DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			var a := side * lerpf(-0.35, 1.45, u)
			var w := lerpf(0.090, 0.074, v)
			return Vector3(sin(a) * w, -0.060 - 0.250 * v - 0.050 * sin(u * PI) * v, -cos(a) * (w + 0.006)), DuelSculpt.steps(6), DuelSculpt.row_steps(3), 0.012, func(_u: float, v: float) -> float: return 0.78 + 0.32 * DuelSculpt.in_row(v, 3)), Transform3D.IDENTITY]]), _plate, "ThighPlate")
	_add_part(shin, ToonSculpt.cached("shad2_shin", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.038, 0.040, -0.41, 0.0, 0.82], [0.052, 0.060, -0.14, 0.008, 1.0], [0.054, 0.056, 0.0, 0.0, 0.92]], 12)), _suit, "Shin")
	_add_part(shin, MorviWeapon.merge_cached("shad2_wraps", func() -> Array:
		var parts: Array = []
		for i in 6:
			parts.append([ToonSculpt.sculpted_lathe([[0.044 + 0.002 * i, 0.047 + 0.003 * i, -0.016, 0.0, 0.84], [0.050 + 0.002 * i, 0.054 + 0.003 * i, 0.0, 0.0, 1.06], [0.045 + 0.002 * i, 0.048 + 0.003 * i, 0.018, 0.0, 0.88]], 12), MorviWeapon.xf(Vector3(0.0, -0.385 + 0.030 * i, 0.004), Vector3(0.0, 0.0, 10.0 if i % 2 == 0 else -8.0))])
		return parts), _wrap, "Wraps")
	_add_part(shin, MorviWeapon.merge_cached("shad2_greave", func() -> Array:
		return [[_fang(0.25, 0.050, 0.02), MorviWeapon.xf(Vector3(0.0, -0.205, -0.050), Vector3(4.0, 0.0, 0.0))]]), _plate, "Greave")
	_add_part(foot, MorviWeapon.merge_cached("shad2_foot", func() -> Array:
		return [[ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, -0.004, 0.066), Vector3(0.0, 0.002, -0.03), Vector3(0.0, -0.018, -0.130), Vector3(0.0, -0.026, -0.168)]),
			PackedFloat32Array([0.036, 0.046, 0.034, 0.012]), PackedFloat32Array([0.88, 1.0, 1.04, 1.06]), 10, Vector2(1.0, 0.74)), Transform3D.IDENTITY]]), _wrap, "Foot")


func _build_blade_arm(side: float) -> void:
	var arm := _left_arm if side < 0.0 else _right_arm
	var forearm := _left_forearm if side < 0.0 else _right_forearm
	_add_part(arm, ToonSculpt.cached("shad2_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.042, 0.042, -0.28, 0.0, 0.8], [0.054, 0.054, -0.14, 0.0, 0.98], [0.062, 0.062, -0.04, 0.0, 1.05], [0.044, 0.044, 0.03, 0.0, 0.92]], 12)), _suit, "UpperArm")
	_add_part(arm, MorviWeapon.merge_cached("shad2_arm_wraps", func() -> Array:
		var parts: Array = []
		for i in 3:
			parts.append([ToonSculpt.sculpted_lathe([[0.050, 0.050, -0.014, 0.0, 0.84], [0.058, 0.058, 0.0, 0.0, 1.06], [0.051, 0.051, 0.014, 0.0, 0.88]], 12), MorviWeapon.xf(Vector3(0.0, -0.190 + 0.026 * i, 0.0), Vector3(0.0, 0.0, 12.0 if i % 2 == 0 else -10.0))])
		return parts), _wrap, "ArmWraps")
	_add_part(forearm, MorviWeapon.merge_cached("shad2_forearm", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([[0.032, 0.032, -0.245, 0.0, 0.84], [0.044, 0.044, -0.11, 0.0, 1.0], [0.044, 0.044, 0.02, 0.0, 0.92]], 12), Transform3D.IDENTITY],
				[ToonSculpt.chamfered_block(Vector3(0.060, 0.070, 0.066), 0.022), MorviWeapon.xf(Vector3(0.0, -0.280, 0.0))]]), _suit, "Forearm")
	_add_part(forearm, MorviWeapon.merge_cached("shad2_gauntlet_%d" % side, func() -> Array:
		# Segmented gauntlet with a blade along the outer side.
		var parts: Array = [[DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			var a := side * PI * 0.5 + (u - 0.5) * 3.4
			var w := lerpf(0.056, 0.047, v)
			return Vector3(sin(a) * w, -0.010 - 0.215 * v, -cos(a) * w), DuelSculpt.steps(8), DuelSculpt.row_steps(4), 0.010, func(_u: float, v: float) -> float: return 0.78 + 0.32 * DuelSculpt.in_row(v, 4)), Transform3D.IDENTITY]]
		parts.append([_fang(0.27, 0.034, 0.05), MorviWeapon.xf(Vector3(side * 0.056, -0.190, 0.004), Vector3(0.0, side * 90.0, side * -7.0))])
		return parts), _plate, "Gauntlet")
	_add_part(forearm, MorviWeapon.merge_cached("shad2_gauntlet_light_%d" % side, func() -> Array:
		return [[_crack([Vector3(side * 0.050, -0.030, -0.036), Vector3(side * 0.044, -0.080, -0.042), Vector3(side * 0.048, -0.130, -0.034), Vector3(side * 0.038, -0.190, -0.036)], 0.0045), Transform3D.IDENTITY]]), _glow, "GauntletLight")

#endregion


func weapon_nodes() -> Array[Node3D]:
	return [_left_weapon, _right_weapon]


func light_color() -> Color:
	return Color(0.35, 1.0, 0.55)


func _skin_key() -> String:
	return "shad"
