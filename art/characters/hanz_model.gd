extends "res://art/characters/duel_model.gd"
## Hanz: a samurai in midnight blue plates tied with azure cords, with an iron war mask, a white mane, a golden
## crescent on the helmet, an azure surcoat and a long katana.

const HIT := 0.11
const HIT_END := 0.62
## The cuts of the chain, as in first person; a pause starts it again.
const CHAIN: Array[StringName] = [&"quick", &"back", &"level", &"split"]
const CHAIN_SECONDS := 1.1
const BLOW := 0.30
const BLOW_END := 1.15

var _armor: Material
var _cloth: Material
var _coat: Material
var _cord: Material
var _gold: Material
var _iron: Material
var _mask: Material
var _hair: Material
var _steel: Material
var _glow: Material
var _scabbard: Node3D
var _step := 3
var _since_cut := 10.0
var _guards: Array[PackedVector3Array] = []
var _guard := 0
var _guard_before := 0
var _parry_time := 1.0


const KNEEL_SECONDS := 0.55
var _kneeling: PackedVector3Array
## Moments on the own clock: last seen in the air after the dragon, and landed from it.
var _fell_at := -1.0
var _knelt_at := -10.0


func _get_attack_duration(heavy: bool) -> float:
	return BLOW_END if heavy else HIT_END


func _get_attack_impact(heavy: bool) -> float:
	return BLOW if heavy else HIT


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([HanzWeapon.COAT, HanzWeapon.GLOW, HanzWeapon.GOLD, HanzWeapon.CORD])


## Turns a blade away, from another side each time.
func parry() -> void:
	_guard_before = _guard
	_guard = (_guard + 1) % _guards.size()
	_parry_time = 0.0


#region Movement

func _make_moves() -> void:
	_heft = 42.0
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.075, 0.0), HIPS_TURN: Vector3(-0.05, 0.34, 0.0), TORSO: Vector3(-0.06, -0.26, 0.0), HEAD: Vector3(0.04, -0.06, 0.0),
		R: Vector3(0.05, 0.10, -0.37), R_BLADE: Vector3(-0.10, 0.52, -0.85), R_EDGE: Vector3(0.0, -0.85, -0.52),
		L: Vector3(0.05, 0.0, -0.30), FOOT_R: Vector3(0.15, 0.0, -0.25), FOOT_L: Vector3(-0.17, 0.0, 0.25), MISC: Vector3(1.0, 0.0, 0.0),
	})
	_stance = s
	# Runs with the sword trailing low behind him.
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.06, 0.0), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.24, -0.12, 0.0), HEAD: Vector3(0.30, 0.05, 0.0),
		R: Vector3(0.34, 0.02, 0.02), R_BLADE: Vector3(0.34, -0.16, 0.92), R_EDGE: Vector3(0.1, -1.0, 0.0), R_ELBOW: Vector3(0.7, 0.2, 0.8),
		L: Vector3(-0.30, 0.10, -0.16), MISC: Vector3.ZERO,
	})
	_air = change(s, {
		HIPS: Vector3(0.0, 0.04, 0.0), HIPS_TURN: Vector3(-0.22, 0.15, 0.0), TORSO: Vector3(-0.12, -0.25, 0.0),
		R: Vector3(0.22, 0.22, -0.30), R_BLADE: Vector3(0.45, 0.70, 0.35), R_EDGE: Vector3(0.2, 0.3, -1.0),
		FOOT_R: Vector3(0.14, 0.36, -0.26), FOOT_L: Vector3(-0.15, 0.16, 0.34), MISC: Vector3(1.0, -0.7, -0.3),
	})
	var lunge := {FOOT_R: Vector3(0.15, 0.0, -0.46), FOOT_L: Vector3(-0.17, 0.0, 0.34), HIPS: Vector3(0.0, -0.17, -0.10)}
	var deep := change(s, lunge)
	# From the right shoulder to the left hip and the same way back up.
	_moves[&"quick"] = [
		[0.0, null, SMOOTH],
		[0.05, change(s, {TORSO: Vector3(0.04, -0.70, 0.0), R: Vector3(0.30, 0.52, -0.18), R_BLADE: Vector3(0.50, 0.74, 0.45), R_EDGE: Vector3(0.40, 0.35, -0.85), HIPS: Vector3(0.0, -0.06, 0.03)}), SETTLE],
		[HIT, change(deep, {TORSO: Vector3(-0.16, 0.02, 0.06), R: Vector3(0.10, 0.22, -0.50), R_BLADE: Vector3(0.22, 0.12, -0.97), R_EDGE: Vector3(-0.70, -0.70, -0.24)}), FAST],
		[0.17, change(deep, {TORSO: Vector3(-0.28, 0.66, 0.10), R: Vector3(-0.24, -0.02, -0.36), R_BLADE: Vector3(-0.80, -0.46, -0.38), R_EDGE: Vector3(-0.36, -0.40, 0.85)}), EVEN],
		[0.27, change(deep, {TORSO: Vector3(-0.28, 0.82, 0.08), R: Vector3(-0.30, -0.06, -0.26), R_BLADE: Vector3(-0.84, -0.40, 0.36), R_EDGE: Vector3(0.36, -0.20, 0.90)}), SETTLE],
		[0.38, change(deep, {TORSO: Vector3(-0.26, 0.80, 0.08), R: Vector3(-0.30, -0.05, -0.26), R_BLADE: Vector3(-0.84, -0.38, 0.38), R_EDGE: Vector3(0.36, -0.20, 0.90)}), SMOOTH],
		[HIT_END, null, SMOOTH],
	]
	_moves[&"back"] = [
		[0.0, null, SMOOTH],
		[0.05, change(deep, {TORSO: Vector3(-0.24, 0.70, 0.0), R: Vector3(-0.26, -0.04, -0.30), R_BLADE: Vector3(-0.80, -0.44, 0.36), R_EDGE: Vector3(-0.45, 0.2, -0.9)}), SETTLE],
		[HIT, change(deep, {TORSO: Vector3(-0.10, -0.05, -0.06), R: Vector3(0.06, 0.20, -0.50), R_BLADE: Vector3(-0.18, 0.06, -0.98), R_EDGE: Vector3(0.72, 0.68, -0.10)}), FAST],
		[0.17, change(deep, {TORSO: Vector3(0.04, -0.66, -0.10), R: Vector3(0.36, 0.40, -0.30), R_BLADE: Vector3(0.74, 0.58, -0.34), R_EDGE: Vector3(0.36, 0.10, 0.93)}), EVEN],
		[0.27, change(deep, {TORSO: Vector3(0.08, -0.82, -0.08), R: Vector3(0.38, 0.46, -0.20), R_BLADE: Vector3(0.70, 0.62, 0.36), R_EDGE: Vector3(-0.40, 0.10, 0.90)}), SETTLE],
		[0.38, change(deep, {TORSO: Vector3(0.06, -0.80, -0.08), R: Vector3(0.38, 0.45, -0.20), R_BLADE: Vector3(0.70, 0.62, 0.36), R_EDGE: Vector3(-0.40, 0.10, 0.90)}), SMOOTH],
		[HIT_END, null, SMOOTH],
	]
	_moves[&"level"] = [
		[0.0, null, SMOOTH],
		[0.05, change(s, {TORSO: Vector3(-0.05, -0.75, 0.0), R: Vector3(0.33, 0.30, -0.24), R_BLADE: Vector3(0.74, 0.42, 0.52), R_EDGE: Vector3(0.57, 0.0, -0.82), HIPS: Vector3(0.0, -0.10, 0.02)}), SETTLE],
		[HIT, change(deep, {TORSO: Vector3(-0.12, 0.05, 0.05), R: Vector3(0.10, 0.22, -0.50), R_BLADE: Vector3(0.28, 0.10, -0.95), R_EDGE: Vector3(-0.96, -0.1, -0.28)}), FAST],
		[0.17, change(deep, {TORSO: Vector3(-0.14, 0.72, 0.08), R: Vector3(-0.24, 0.14, -0.38), R_BLADE: Vector3(-0.93, 0.0, -0.36), R_EDGE: Vector3(-0.36, -0.1, 0.93)}), EVEN],
		[0.27, change(deep, {TORSO: Vector3(-0.12, 0.86, 0.06), R: Vector3(-0.30, 0.10, -0.30), R_BLADE: Vector3(-0.90, -0.05, 0.42), R_EDGE: Vector3(0.42, -0.1, 0.90)}), SETTLE],
		[HIT_END, null, SMOOTH],
	]
	var above := change(s, {TORSO: Vector3(0.20, -0.18, 0.0), HEAD: Vector3(-0.12, 0.0, 0.0), HIPS: Vector3(0.0, -0.01, 0.05), R: Vector3(0.05, 0.74, -0.24), R_BLADE: Vector3(0.12, 0.42, 0.90),
			R_EDGE: Vector3(0.0, 0.90, -0.42), R_ELBOW: Vector3(1.0, 0.1, -0.3), L_ELBOW: Vector3(-1.0, 0.1, -0.3), FOOT_R: Vector3(0.15, 0.14, -0.20)})
	var landed := change(s, {FOOT_R: Vector3(0.15, 0.0, -0.56), FOOT_L: Vector3(-0.17, 0.0, 0.36), HIPS: Vector3(0.0, -0.22, -0.16)})
	_moves[&"split"] = [
		[0.0, null, SMOOTH],
		[0.055, change(above, {FOOT_R: Vector3(0.15, 0.06, -0.30)}), SETTLE],
		[HIT, change(deep, {TORSO: Vector3(-0.20, 0.06, 0.0), R: Vector3(0.02, 0.28, -0.50), R_BLADE: Vector3(0.0, 0.12, -1.0), R_EDGE: Vector3(0.0, -1.0, -0.12)}), FAST],
		[0.17, change(landed, {TORSO: Vector3(-0.42, 0.16, 0.0), R: Vector3(-0.02, -0.02, -0.40), R_BLADE: Vector3(-0.10, -0.48, -0.87), R_EDGE: Vector3(0.0, -0.87, 0.48)}), EVEN],
		[0.38, change(landed, {TORSO: Vector3(-0.40, 0.18, 0.0), R: Vector3(-0.02, -0.01, -0.39), R_BLADE: Vector3(-0.12, -0.44, -0.89), R_EDGE: Vector3(0.0, -0.89, 0.44)}), SMOOTH],
		[HIT_END, null, SMOOTH],
	]
	# Crouches over the scabbard at the hip; the cut is already over when the blade can be seen.
	var sheathed := change(s, {HIPS: Vector3(0.0, -0.20, 0.04), HIPS_TURN: Vector3(-0.12, 0.46, 0.0), TORSO: Vector3(-0.34, 0.46, 0.0), HEAD: Vector3(0.28, -0.50, 0.0),
			R: Vector3(-0.16, 0.00, -0.28), R_BLADE: Vector3(-0.62, -0.16, 0.77), R_EDGE: Vector3(-0.75, 0.2, -0.62), FOOT_R: Vector3(0.17, 0.0, -0.36), FOOT_L: Vector3(-0.20, 0.0, 0.38)})
	var drawn := change(landed, {TORSO: Vector3(-0.10, -0.80, 0.0), R: Vector3(0.44, 0.34, -0.20), R_BLADE: Vector3(0.80, 0.40, 0.44), R_EDGE: Vector3(-0.48, 0.0, 0.88)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.14, sheathed, SETTLE],
		[0.23, change(sheathed, {HIPS: Vector3(0.0, -0.25, 0.06), TORSO: Vector3(-0.38, 0.56, 0.0)}), SMOOTH],
		[BLOW, change(landed, {TORSO: Vector3(-0.22, -0.06, 0.0), R: Vector3(0.08, 0.24, -0.50), R_BLADE: Vector3(-0.10, 0.08, -0.99), R_EDGE: Vector3(0.99, 0.0, -0.10)}), FAST],
		[0.36, change(landed, {TORSO: Vector3(-0.14, -0.66, 0.0), R: Vector3(0.40, 0.30, -0.30), R_BLADE: Vector3(0.92, 0.22, -0.30), R_EDGE: Vector3(0.30, 0.0, 0.95)}), EVEN],
		[0.46, drawn, SETTLE],
		[0.62, drawn, SMOOTH],
		# Shakes the blood off.
		[0.74, change(s, {TORSO: Vector3(-0.10, -0.40, 0.0), R: Vector3(0.34, -0.06, -0.30), R_BLADE: Vector3(0.44, -0.62, -0.65), R_EDGE: Vector3(0.0, -0.7, 0.7)}), FAST],
		[0.86, change(s, {TORSO: Vector3(-0.08, -0.38, 0.0), R: Vector3(0.34, -0.05, -0.30), R_BLADE: Vector3(0.44, -0.60, -0.67), R_EDGE: Vector3(0.0, -0.7, 0.7)}), SMOOTH],
		[BLOW_END, null, SMOOTH],
	]
	var dash := {HIPS: Vector3(0.0, -0.30, -0.06), HIPS_TURN: Vector3(-0.30, 0.20, 0.0), FOOT_R: Vector3(0.15, 0.0, -0.58), FOOT_L: Vector3(-0.17, 0.10, 0.62), HEAD: Vector3(0.45, 0.0, 0.0), MISC: Vector3(1.0, -0.9, 0.1)}
	_moves[&"iai"] = [
		[0.0, null, SMOOTH],
		[0.05, change(change(s, dash), {TORSO: Vector3(-0.40, 0.55, 0.0), R: Vector3(-0.20, 0.02, -0.30), R_BLADE: Vector3(-0.66, -0.05, 0.75), R_EDGE: Vector3(-0.75, 0.0, -0.66)}), SETTLE],
		[0.11, change(change(s, dash), {TORSO: Vector3(-0.36, -0.10, 0.0), R: Vector3(0.08, 0.20, -0.50), R_BLADE: Vector3(-0.15, 0.06, -0.98), R_EDGE: Vector3(0.98, 0.0, -0.15)}), FAST],
		[0.18, change(change(s, dash), {TORSO: Vector3(-0.32, -0.80, 0.0), R: Vector3(0.42, 0.20, -0.20), R_BLADE: Vector3(0.84, 0.12, 0.52), R_EDGE: Vector3(-0.52, 0.0, 0.84)}), EVEN],
		[0.34, change(change(s, dash), {TORSO: Vector3(-0.28, -0.86, 0.0), R: Vector3(0.44, 0.18, -0.16), R_BLADE: Vector3(0.78, 0.10, 0.62), R_EDGE: Vector3(-0.62, 0.0, 0.78)}), SETTLE],
		[0.50, null, SMOOTH],
	]
	# Down from above, then a whole turn on the spot into the level cut.
	var split := change(landed, {TORSO: Vector3(-0.44, 0.10, 0.0), R: Vector3(0.0, 0.0, -0.42), R_BLADE: Vector3(-0.08, -0.45, -0.89), R_EDGE: Vector3(0.0, -0.89, 0.45)})
	var turned := change(deep, {TORSO: Vector3(-0.14, 0.62, 0.0), R: Vector3(-0.22, 0.20, -0.40), R_BLADE: Vector3(-0.88, 0.06, -0.46), R_EDGE: Vector3(-0.46, 0.0, 0.88)})
	_moves[&"twin_cut"] = [
		[0.0, null, SMOOTH],
		[0.09, above, SETTLE],
		[0.16, split, FAST],
		[0.24, change(split, {TORSO: Vector3(-0.36, -0.30, 0.0)}), SETTLE],
		[0.32, _spun(change(s, {HIPS: Vector3(0.0, -0.02, -0.05), TORSO: Vector3(-0.10, -0.55, 0.0), R: Vector3(0.34, 0.20, -0.22), R_BLADE: Vector3(0.80, 0.10, 0.56), R_EDGE: Vector3(0.57, 0.0, -0.82)}), 2.2, 0.16), SMOOTH],
		[0.40, _spun(change(s, {HIPS: Vector3(0.0, 0.0, -0.08), TORSO: Vector3(-0.10, -0.60, 0.0), R: Vector3(0.35, 0.22, -0.22), R_BLADE: Vector3(0.80, 0.10, 0.56), R_EDGE: Vector3(0.57, 0.0, -0.82)}), 4.6, 0.16), EVEN],
		[0.46, _spun(change(deep, {TORSO: Vector3(-0.14, 0.05, 0.0), R: Vector3(0.08, 0.22, -0.50), R_BLADE: Vector3(0.20, 0.08, -0.97), R_EDGE: Vector3(-0.97, 0.0, -0.20)}), TAU, 0.0), EVEN],
		[0.52, _spun(turned, TAU, 0.0), EVEN],
		[0.5201, turned, EVEN],
		[0.62, turned, SMOOTH],
		[0.75, null, SMOOTH],
	]
	# Drives the sword into the ground, tears the dragon out of it, leaps after his prey and cuts it in the air.
	var strike := HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP + HanzWeapon.DRAGON_CLIMB
	var jump := HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP
	var stab := change(s, {HIPS: Vector3(0.0, -0.38, -0.02), HIPS_TURN: Vector3(-0.20, 0.10, 0.0), TORSO: Vector3(-0.42, -0.10, 0.0), HEAD: Vector3(0.50, 0.0, 0.0), R: Vector3(0.03, 0.10, -0.40),
			R_BLADE: Vector3(0.0, -0.80, -0.60), R_EDGE: Vector3(0.0, -0.60, 0.80), FOOT_R: Vector3(0.18, 0.0, -0.40), FOOT_L: Vector3(-0.18, 0.04, 0.42), MISC: Vector3(1.0, -0.9, 0.0)})
	var call_ := change(s, {HIPS: Vector3(0.0, -0.06, -0.04), TORSO: Vector3(0.24, 0.0, 0.0), HEAD: Vector3(-0.05, 0.0, 0.0), R: Vector3(0.05, 0.72, -0.30), R_BLADE: Vector3(0.0, 0.97, -0.22),
			R_EDGE: Vector3(0.0, 0.22, 0.97), R_ELBOW: Vector3(1.0, 0.0, -0.2), L_ELBOW: Vector3(-1.0, 0.0, -0.2)})
	# One hand sends the dragon off, the other keeps the sword back over the shoulder; then the fist tears back.
	var sending := change(s, {HIPS: Vector3(0.0, -0.16, -0.08), HIPS_TURN: Vector3(-0.06, -0.30, 0.0), TORSO: Vector3(-0.10, -0.55, 0.0), HEAD: Vector3(0.10, 0.70, 0.0), R: Vector3(0.44, 0.42, -0.04),
			R_BLADE: Vector3(0.35, 0.72, 0.60), R_EDGE: Vector3(-0.2, -0.6, 0.8), L: Vector3(-0.16, 0.34, -0.62), L_ELBOW: Vector3(-1.0, -0.4, 0.0),
			FOOT_L: Vector3(-0.18, 0.0, -0.36), FOOT_R: Vector3(0.20, 0.02, 0.32), MISC: Vector3(0.0, -0.6, 0.0)})
	var torn := change(sending, {HIPS: Vector3(0.0, -0.22, 0.02), TORSO: Vector3(-0.18, -0.30, 0.0), HEAD: Vector3(0.20, 0.45, 0.0), L: Vector3(-0.30, 0.10, -0.34)})
	# In the air: a leap off one leg, two cuts in one whole turn with the legs crossing over, a moment of
	# hanging with the knees drawn up, and the level cut that throws the legs the other way.
	var crouch := change(s, {HIPS: Vector3(0.0, -0.36, 0.04), HIPS_TURN: Vector3(-0.30, -0.25, 0.0), TORSO: Vector3(-0.42, -0.60, 0.0), HEAD: Vector3(0.55, 0.45, 0.0), R: Vector3(0.38, -0.02, -0.16),
			R_BLADE: Vector3(0.62, -0.42, 0.66), R_EDGE: Vector3(0.3, -0.85, -0.4), FOOT_R: Vector3(0.18, 0.0, -0.34), FOOT_L: Vector3(-0.20, 0.03, 0.40), MISC: Vector3(1.0, -0.8, 0.0)})
	var leap := change(s, {HIPS: Vector3(0.0, 0.10, -0.06), HIPS_TURN: Vector3(-0.26, 0.10, 0.0), TORSO: Vector3(0.05, -0.05, 0.10), HEAD: Vector3(0.10, 0.0, 0.0), R: Vector3(0.10, 0.34, -0.50),
			R_BLADE: Vector3(0.10, 0.35, -0.93), R_EDGE: Vector3(-0.40, 0.88, 0.28), FOOT_R: Vector3(0.12, 0.66, -0.34), FOOT_L: Vector3(-0.14, 0.02, 0.50), MISC: Vector3(1.0, -1.2, -0.2)})
	var risen := _spun(change(leap, {HIPS_TURN: Vector3(-0.10, 0.0, 0.10), TORSO: Vector3(0.16, 0.70, 0.12), R: Vector3(-0.24, 0.60, -0.26), R_BLADE: Vector3(-0.66, 0.72, 0.20), R_EDGE: Vector3(-0.55, -0.30, 0.78),
			FOOT_R: Vector3(0.12, 0.52, -0.30), FOOT_L: Vector3(-0.14, 0.18, 0.40)}), 1.3, 0.0)
	var crossing := _spun(change(leap, {HIPS_TURN: Vector3(-0.12, 0.0, -0.10), TORSO: Vector3(-0.08, 0.20, 0.0), R: Vector3(0.06, 0.24, -0.52), R_BLADE: Vector3(-0.20, 0.02, -0.98), R_EDGE: Vector3(0.98, 0.0, -0.20),
			FOOT_R: Vector3(0.14, 0.26, 0.10), FOOT_L: Vector3(-0.14, 0.34, -0.06)}), 3.1, 0.0)
	var opened := _spun(change(leap, {HIPS_TURN: Vector3(-0.16, 0.0, -0.08), TORSO: Vector3(-0.06, -0.62, 0.0), R: Vector3(0.42, 0.24, -0.26), R_BLADE: Vector3(0.94, 0.06, 0.32), R_EDGE: Vector3(-0.32, 0.0, 0.94),
			FOOT_R: Vector3(0.18, 0.20, 0.46), FOOT_L: Vector3(-0.16, 0.56, -0.32), MISC: Vector3(1.0, -0.2, -1.2)}), 4.8, 0.0)
	var hanging := change(s, {HIPS: Vector3(0.0, 0.12, 0.02), HIPS_TURN: Vector3(-0.36, -0.40, 0.0), TORSO: Vector3(0.10, -0.85, 0.0), HEAD: Vector3(0.20, 0.80, 0.0), R: Vector3(0.38, 0.44, -0.10),
			R_BLADE: Vector3(0.52, 0.52, 0.68), R_EDGE: Vector3(0.79, 0.0, -0.61), FOOT_R: Vector3(0.16, 0.62, -0.20), FOOT_L: Vector3(-0.16, 0.56, 0.20), MISC: Vector3(1.0, -1.0, -0.8)})
	var cutting := change(hanging, {HIPS_TURN: Vector3(-0.20, 0.10, 0.10), TORSO: Vector3(-0.22, 0.10, 0.0), HEAD: Vector3(0.20, 0.0, 0.0), R: Vector3(0.08, 0.24, -0.52), R_BLADE: Vector3(0.15, 0.02, -0.98), R_EDGE: Vector3(-0.98, 0.0, -0.15),
			FOOT_R: Vector3(0.24, 0.34, 0.24), FOOT_L: Vector3(-0.20, 0.44, -0.10)})
	var swept := change(cutting, {HIPS_TURN: Vector3(-0.14, 0.45, 0.16), TORSO: Vector3(-0.26, 0.92, 0.0), HEAD: Vector3(0.20, -0.70, 0.0), R: Vector3(-0.30, 0.14, -0.32), R_BLADE: Vector3(-0.95, -0.06, 0.20), R_EDGE: Vector3(0.20, 0.0, 0.95),
			FOOT_R: Vector3(0.34, 0.28, 0.46), FOOT_L: Vector3(-0.18, 0.50, -0.40), MISC: Vector3(1.0, -0.2, -1.2)})
	_moves[&"dragon"] = [
		[0.0, null, SMOOTH],
		[0.16, change(call_, {R: Vector3(0.05, 0.62, -0.32), R_BLADE: Vector3(0.0, 0.4, 0.9), R_EDGE: Vector3(0.0, 0.9, -0.4)}), SMOOTH],
		[0.24, stab, FAST],
		[HanzWeapon.DRAGON_WINDUP - 0.04, stab, SMOOTH],
		[HanzWeapon.DRAGON_WINDUP + 0.12, call_, FAST],
		[HanzWeapon.DRAGON_WINDUP + 0.27, sending, SETTLE],
		[jump - 0.16, change(sending, {HIPS: Vector3(0.0, -0.18, -0.11)}), EVEN],
		[jump - 0.07, torn, SMOOTH],
		[jump, crouch, SMOOTH],
		[jump + 0.08, leap, FAST],
		[jump + 0.16, risen, EVEN],
		[jump + 0.26, crossing, EVEN],
		[jump + 0.35, opened, EVEN],
		[jump + 0.44, _spun(hanging, TAU, 0.0), SETTLE],
		[jump + 0.4401, hanging, EVEN],
		[strike - 0.06, change(hanging, {TORSO: Vector3(0.12, -0.98, 0.0), HIPS: Vector3(0.0, 0.14, 0.03)}), SMOOTH],
		[strike, cutting, FAST],
		[strike + 0.07, swept, EVEN],
		[strike + 0.22, change(swept, {TORSO: Vector3(-0.24, 1.0, 0.0), FOOT_R: Vector3(0.26, 0.16, 0.40), FOOT_L: Vector3(-0.18, 0.22, -0.26)}), SETTLE],
		[strike + 0.35, null, SMOOTH],
	]
	# Lands on one knee, the sword held out to the side.
	_kneeling = change(s, {HIPS: Vector3(0.0, -0.44, 0.02), HIPS_TURN: Vector3(-0.22, 0.25, 0.0), TORSO: Vector3(-0.30, -0.45, 0.0), HEAD: Vector3(0.42, 0.20, 0.0), R: Vector3(0.44, 0.08, -0.22),
			R_BLADE: Vector3(0.90, -0.24, 0.10), R_EDGE: Vector3(0.0, -0.9, -0.4), L: Vector3(-0.22, -0.20, -0.36), FOOT_L: Vector3(-0.18, 0.0, -0.34), FOOT_R: Vector3(0.17, 0.05, 0.42), MISC: Vector3(0.0, 0.0, -1.1)})
	# Guards in which the blade always stays in front of the body.
	var low := {HIPS: Vector3(0.0, -0.14, 0.0), FOOT_R: Vector3(0.19, 0.0, -0.28), FOOT_L: Vector3(-0.22, 0.0, 0.28)}
	_guards = [
		change(change(s, low), {TORSO: Vector3(-0.06, -0.20, 0.0), R: Vector3(0.20, 0.12, -0.44), R_BLADE: Vector3(-0.74, 0.66, -0.14), R_EDGE: Vector3(-0.2, 0.0, -1.0)}),
		change(change(s, low), {TORSO: Vector3(-0.04, 0.30, 0.0), R: Vector3(-0.10, 0.10, -0.46), R_BLADE: Vector3(0.62, 0.76, -0.18), R_EDGE: Vector3(0.2, 0.0, -1.0)}),
		change(change(s, low), {TORSO: Vector3(0.06, -0.10, 0.0), R: Vector3(0.30, 0.46, -0.40), R_BLADE: Vector3(-0.98, 0.10, -0.16), R_EDGE: Vector3(0.0, 0.7, -0.7)}),
		change(change(s, low), {TORSO: Vector3(-0.10, -0.50, 0.0), R: Vector3(0.26, 0.34, -0.42), R_BLADE: Vector3(-0.30, -0.93, -0.20), R_EDGE: Vector3(0.0, -0.2, -1.0)}),
	]


## Comes down on one knee after the dragon.
func _land(pose: PackedVector3Array) -> PackedVector3Array:
	if _gesture == &"dragon" and _gesture_time > HanzWeapon.DRAGON_WINDUP + HanzWeapon.DRAGON_LEAP + HanzWeapon.DRAGON_CLIMB + 0.1:
		_fell_at = _idle_time
	if _fell_at >= 0.0 and (_attack_active or _idle_time > _fell_at + 1.5 or _gesture != &"" and _gesture != &"dragon"):
		_fell_at = -1.0
	if _fell_at >= 0.0 and _on_floor:
		_fell_at = -1.0
		_knelt_at = _idle_time
	var down := _idle_time - _knelt_at
	if down > KNEEL_SECONDS or _attack_active or _gesture != &"" and _gesture != &"dragon":
		return pose
	# Whoever runs on at once does not kneel.
	var weight := smoothstep(0.0, 0.07, down) * (1.0 - smoothstep(KNEEL_SECONDS * 0.45, KNEEL_SECONDS, down)) * (1.0 - clampf(_speed / 5.0, 0.0, 1.0))
	return blend(pose, _kneeling, weight)


## The pose turned by `angle` on tiptoe.
func _spun(pose: PackedVector3Array, angle: float, lift: float) -> PackedVector3Array:
	var turn := Basis(Vector3.UP, angle)
	return change(pose, {HIPS_TURN: pose[HIPS_TURN] + Vector3(0.0, angle, 0.0), FOOT_L: turn * pose[FOOT_L] + Vector3.UP * lift, FOOT_R: turn * pose[FOOT_R] + Vector3.UP * lift * 0.4})


func _stroke_name() -> StringName:
	return &"heavy" if _attack_heavy else CHAIN[_step]


func play_attack(heavy: bool) -> void:
	if not heavy:
		_step = (_step + 1) % CHAIN.size() if _since_cut < CHAIN_SECONDS else 0
		_since_cut = 0.0
	super(heavy)


func _pump(pose: PackedVector3Array, stride: float) -> void:
	pose[L] += Vector3(0.05 * stride, 0.05 * absf(stride), 0.24 * stride)
	pose[R] += Vector3(0.0, 0.015 * stride, -0.04 * stride)
	pose[R_BLADE] += Vector3(0.05 * stride, 0.04 * stride, 0.0)


func _adjust(pose: PackedVector3Array, live: PackedVector3Array) -> PackedVector3Array:
	_parry_time += get_process_delta_time()
	_since_cut += get_process_delta_time()
	if _gesture != &"guard":
		return _land(pose)
	# From one guard to the next with a jolt where the blades met.
	var moved := 1.0 - pow(1.0 - clampf(_parry_time / 0.10, 0.0, 1.0), 3.0)
	var held := blend(_guards[_guard_before], _guards[_guard], moved)
	var jolt := exp(-_parry_time * 11.0) * smoothstep(0.02, 0.07, _parry_time)
	held[R] += Vector3(sin(_idle_time * 1.9) * 0.012, sin(_idle_time * 2.6) * 0.010, 0.10 * jolt)
	held[HIPS] += Vector3(0.0, sin(_idle_time * 2.6) * 0.008 - 0.05 * jolt, 0.07 * jolt)
	held[TORSO].x += 0.16 * jolt
	return _land(blend(live, held, smoothstep(0.0, 0.14, _gesture_time) * (1.0 - smoothstep(_gesture_length - 0.16, _gesture_length, _gesture_time))))

#endregion

#region Body

func _build_character(root: Node3D) -> void:
	_armor = _register_material(HanzWeapon.armor())
	_cloth = _register_material(HanzWeapon.cloth())
	_coat = _register_material(HanzWeapon.coat())
	_cord = _register_material(HanzWeapon.cord())
	_gold = _register_material(HanzWeapon.gold())
	_iron = _register_material(HanzWeapon.iron())
	_mask = _register_material(HanzWeapon.mask())
	_hair = _register_material(HanzWeapon.hair())
	_steel = _register_material(HanzWeapon.steel())
	_glow = _register_material(HanzWeapon.glow())
	_build_skeleton(root, 0.105, 0.225)
	_armed[0] = false
	_build_waist()
	_build_chest()
	_build_helmet()
	for side: float in [-1.0, 1.0]:
		_build_wide_leg(side)
		_build_plated_arm(side)
	_right_weapon = _node(_right_forearm, "Katana", Vector3(0.0, -LOWER, 0.0))
	var kinds := {"steel": _steel, "glow": _glow, "gold": _gold, "cloth": _cloth, "cord": _coat}
	for part: Array in HanzWeapon.katana_parts():
		_add_part(_right_weapon, part[0], kinds[part[1]], "Katana")
	_make_moves()


func _build_waist() -> void:
	_add_part(_hips, ToonSculpt.cached("hanz2_hips", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.150, 0.130, -0.14, 0.0, 0.8], [0.168, 0.142, -0.02, 0.0, 0.98], [0.146, 0.122, 0.09, 0.0, 0.94]], 18, true, true, 0.03, 9.0)), _cloth, "Hips")
	_add_part(_hips, MorviWeapon.merge_cached("hanz2_sash", func() -> Array:
		# Twisted rope belt with a large knot and tassels.
		var parts: Array = []
		var ring := PackedVector3Array()
		var twine := PackedVector3Array()
		var thick := PackedFloat32Array()
		var tones := PackedFloat32Array()
		for i in 25:
			var a := TAU * i / 24.0
			ring.append(Vector3(sin(a) * 0.158, 0.070 + 0.008 * sin(a * 12.0), -cos(a) * 0.134))
			twine.append(Vector3(sin(a) * 0.162, 0.048 - 0.008 * sin(a * 12.0), -cos(a) * 0.138))
			thick.append(0.017)
			tones.append(0.9 + 0.15 * float(i % 2))
		parts.append([ToonSculpt.curved_tube_shaded(ring, thick, tones, 7), Transform3D.IDENTITY])
		parts.append([ToonSculpt.curved_tube_shaded(twine, thick, tones, 7), Transform3D.IDENTITY])
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.06, -0.150), Vector3(side * 0.050, 0.100, -0.168), Vector3(side * 0.074, 0.056, -0.170), Vector3(side * 0.030, 0.040, -0.164), Vector3(side * 0.036, -0.06, -0.196), Vector3(side * 0.044, -0.13, -0.206)]),
				PackedFloat32Array([0.015, 0.014, 0.014, 0.013, 0.012, 0.012]), PackedFloat32Array([1.0, 1.1, 1.0, 0.95, 1.0, 1.0]), 7), Transform3D.IDENTITY])
			parts.append([ToonSculpt.sculpted_lathe([[0.020, 0.020, -0.075, 0.0, 0.8], [0.016, 0.016, -0.01, 0.0, 1.0], [0.012, 0.012, 0.0, 0.0, 1.1]], 9, true, true, 0.12, 4.0), MorviWeapon.xf(Vector3(side * 0.044, -0.13, -0.206))])
		return parts), _cord, "Sash")
	# Five hanging groups of plates.
	var groups := [[-0.44, 0.44], [0.62, 1.42], [1.58, 2.50], [-1.42, -0.62], [-2.50, -1.58]]
	_add_part(_hips, MorviWeapon.merge_cached("hanz2_skirt", func() -> Array:
		return groups.map(func(g: Array) -> Array:
			return [DuelSculpt.plates(0.045, -0.235, Vector2(0.166, 0.144), Vector2(0.262, 0.244), g[0], g[1], 4, 0.012), Transform3D.IDENTITY])), _armor, "Skirt")
	_add_part(_hips, MorviWeapon.merge_cached("hanz2_skirt_laces", func() -> Array:
		var parts: Array = []
		for g: Array in groups:
			parts.append_array(DuelSculpt.laces(0.045, -0.235, Vector2(0.166, 0.144), Vector2(0.262, 0.244), g[0], g[1], 4, 5, 0.012))
		return parts), _coat, "SkirtLaces")
	_add_part(_hips, MorviWeapon.merge_cached("hanz2_skirt_rim", func() -> Array:
		return groups.map(func(g: Array) -> Array:
			return [DuelSculpt.plates(-0.224, -0.242, Vector2(0.268, 0.250), Vector2(0.272, 0.254), g[0], g[1], 1, 0.002, 0.018), Transform3D.IDENTITY])), _gold, "SkirtRim")
	_scabbard = _node(_hips, "Scabbard", Vector3.ZERO)
	_add_part(_scabbard, MorviWeapon.merge_cached("hanz2_scabbard", func() -> Array:
		return [[ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(-0.178, 0.135, -0.250), Vector3(-0.225, 0.075, -0.02), Vector3(-0.270, -0.020, 0.28), Vector3(-0.300, -0.090, 0.62)]),
			PackedFloat32Array([0.026, 0.026, 0.024, 0.017]), PackedFloat32Array([1.05, 1.0, 0.96, 0.9]), 9, Vector2(0.7, 1.15)), Transform3D.IDENTITY]]), _iron, "Scabbard")
	_add_part(_scabbard, MorviWeapon.merge_cached("hanz2_scabbard_rings", func() -> Array:
		var ring := ToonSculpt.chamfered_block(Vector3(0.044, 0.068, 0.030), 0.012)
		return [[ring, MorviWeapon.xf(Vector3(-0.180, 0.132, -0.240), Vector3(14.0, 11.0, 0.0))], [ring, MorviWeapon.xf(Vector3(-0.236, 0.055, 0.050), Vector3(18.0, 8.0, 0.0))],
				[ring, MorviWeapon.xf(Vector3(-0.300, -0.090, 0.615), Vector3(12.0, 5.0, 0.0), Vector3(0.8, 0.7, 1.0))]]), _gold, "ScabbardRings")


func _build_chest() -> void:
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_do", func() -> Array:
		# Bands below, one large plate above.
		var bands := DuelSculpt.plates(0.235, 0.0, Vector2(0.192, 0.150), Vector2(0.164, 0.134), 0.0, TAU, 5, 0.010, 0.016)
		var plate := ToonSculpt.sculpted_lathe([[0.188, 0.148, 0.225, -0.004, 0.86], [0.204, 0.164, 0.240, -0.006, 1.06], [0.214, 0.168, 0.320, -0.008, 1.02], [0.196, 0.146, 0.395, 0.0, 1.0], [0.120, 0.104, 0.440, 0.0, 0.86]], 22)
		return [[bands, Transform3D.IDENTITY], [plate, Transform3D.IDENTITY]]), _armor, "Do")
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_do_laces", func() -> Array:
		return DuelSculpt.laces(0.235, 0.0, Vector2(0.192, 0.150), Vector2(0.164, 0.134), -1.35, 1.35, 5, 11, 0.010)), _coat, "DoLaces")
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_do_gold", func() -> Array:
		var line := DuelSculpt.plates(0.250, 0.232, Vector2(0.207, 0.167), Vector2(0.207, 0.167), 0.0, TAU, 1, 0.002, 0.012)
		# Crest: a dragon curled around a pearl.
		var body := PackedVector3Array()
		var thick := PackedFloat32Array()
		var tones := PackedFloat32Array()
		for i in 15:
			var t := i / 14.0
			var a := 0.6 + t * 5.2
			var r := lerpf(0.020, 0.052, t)
			body.append(Vector3(sin(a) * r, 0.322 + cos(a) * r, -0.176 + 0.05 * pow(sin(a) * r / 0.1, 2.0)))
			thick.append(lerpf(0.004, 0.012, sin(t * PI * 0.8)))
			tones.append(1.0 + 0.12 * (i % 2))
		return [[line, Transform3D.IDENTITY], [ToonSculpt.curved_tube_shaded(body, thick, tones, 6), Transform3D.IDENTITY]]), _gold, "DoGold")
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_pearl", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([[0.004, 0.004, -0.014, 0.0, 1.0], [0.015, 0.015, 0.0, 0.0, 1.0], [0.004, 0.004, 0.014, 0.0, 1.0]], 10), MorviWeapon.xf(Vector3(0.0, 0.322, -0.176))]]), _glow, "Pearl")
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_coat", func() -> Array:
		# Sleeveless surcoat: open in front, wide at the shoulders.
		var body := DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			var a := lerpf(0.62, TAU - 0.62, u)
			var wide := lerpf(0.150, 0.236, smoothstep(0.0, 0.22, v)) - 0.040 * smoothstep(0.30, 1.0, v)
			var deep := lerpf(0.120, 0.186, smoothstep(0.0, 0.22, v)) - 0.020 * smoothstep(0.30, 1.0, v)
			var fold := 0.005 * cos(a * 9.0) * v
			return Vector3(sin(a) * (wide + fold), lerpf(0.452, 0.030, v), -cos(a) * (deep + fold)),
			DuelSculpt.steps(24), DuelSculpt.steps(8), 0.012, func(u: float, v: float) -> float: return 1.0 + 0.08 * cos(u * 48.0) * v - 0.12 * v)
		return [[body, Transform3D.IDENTITY]]), _coat, "Coat")
	_add_part(_torso, MorviWeapon.merge_cached("hanz2_collar", func() -> Array:
		# White hems along the opening and a high collar.
		var parts: Array = [[ToonSculpt.sculpted_lathe([[0.098, 0.092, 0.430, 0.0, 0.84], [0.122, 0.110, 0.452, 0.004, 1.04], [0.126, 0.114, 0.488, 0.010, 1.0], [0.104, 0.094, 0.492, 0.010, 0.8]], 16), Transform3D.IDENTITY]]
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.090, 0.456, -0.100), Vector3(side * 0.128, 0.36, -0.156), Vector3(side * 0.116, 0.20, -0.146), Vector3(side * 0.114, 0.03, -0.142)]),
				PackedFloat32Array([0.016, 0.018, 0.017, 0.015]), PackedFloat32Array([1.0, 1.0, 0.98, 0.94]), 7, Vector2(1.3, 0.7)), Transform3D.IDENTITY])
		return parts), _cord, "Collar")
	# The tails of the coat swing.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var tail := _node(_torso, "TailLeft" if i == 0 else "TailRight", Vector3(side * 0.085, 0.050, 0.150))
		_add_part(tail, MorviWeapon.merge_cached("hanz2_tail_%d" % i, func() -> Array:
			return [[DuelSculpt.cloth(0.180, 0.300, 0.74, 2.5, 0.022, 0.045, 0.0, i * 2.0), MorviWeapon.xf(Vector3.ZERO, Vector3(-9.0, side * 16.0, 0.0))]]), _coat, "Tail")
		_add_part(tail, MorviWeapon.merge_cached("hanz2_tail_hem_%d" % i, func() -> Array:
			var hem := DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
				var fold := cos(u * TAU * 2.5 + i * 2.0) * 0.022
				return Vector3((u - 0.5) * 0.302, -0.690 - v * 0.055, fold - 0.045 * pow(absf(u - 0.5) * 2.0, 2.0)), DuelSculpt.steps(16), [0.0, 1.0], 0.016, func(_u: float, _v: float) -> float: return 1.0)
			return [[hem, MorviWeapon.xf(Vector3.ZERO, Vector3(-9.0, side * 16.0, 0.0))]]), _cord, "TailHem")
		if i == 0:
			_cloak_left = tail
		else:
			_cloak_right = tail


func _build_helmet() -> void:
	_head.scale = Vector3.ONE * 0.93
	_add_part(_head, MorviWeapon.merge_cached("hanz2_face", func() -> Array:
		# Iron war mask: cheeks, nose, jaw with a grim mouth.
		var parts: Array = [[ToonSculpt.sculpted_lathe([
			[0.044, 0.050, -0.026, -0.030, 0.8], [0.080, 0.096, 0.010, -0.020, 0.94], [0.106, 0.122, 0.080, -0.010, 1.0], [0.112, 0.124, 0.170, 0.0, 1.04], [0.104, 0.112, 0.240, 0.0, 1.0]], 18), Transform3D.IDENTITY]]
		parts.append([ToonSculpt.chamfered_block(Vector3(0.028, 0.070, 0.044), 0.012, 0.8, 1.0, 1.06, 0.45), MorviWeapon.xf(Vector3(0.0, 0.112, -0.136), Vector3(8.0, 0.0, 0.0))])
		parts.append([ToonSculpt.chamfered_block(Vector3(0.076, 0.052, 0.050), 0.018, 0.8, 0.9, 1.05, 0.7), MorviWeapon.xf(Vector3(0.0, 0.004, -0.112), Vector3(-10.0, 0.0, 0.0))])
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.022, 0.098, -0.142), Vector3(side * 0.066, 0.092, -0.118), Vector3(side * 0.098, 0.128, -0.066)]),
					PackedFloat32Array([0.012, 0.020, 0.008]), PackedFloat32Array([1.05, 1.12, 1.0]), 7), Transform3D.IDENTITY])
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.014, 0.188, -0.138), Vector3(side * 0.052, 0.198, -0.126), Vector3(side * 0.096, 0.218, -0.080)]),
					PackedFloat32Array([0.012, 0.015, 0.006]), PackedFloat32Array([1.05, 1.12, 1.0]), 7), Transform3D.IDENTITY])
		return parts), _mask, "Face")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_eyes", func() -> Array:
		var eye := ToonSculpt.chamfered_block(Vector3(0.046, 0.013, 0.018), 0.005, 1.0, 1.0, 1.0, 0.5)
		return [[eye, MorviWeapon.xf(Vector3(-0.046, 0.158, -0.120), Vector3(0.0, 22.0, -14.0))], [eye, MorviWeapon.xf(Vector3(0.046, 0.158, -0.120), Vector3(0.0, -22.0, 14.0))]]), _glow, "Eyes")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_teeth", func() -> Array:
		# Golden mouth with four fangs.
		var parts: Array = [[ToonSculpt.chamfered_block(Vector3(0.070, 0.016, 0.020), 0.006), MorviWeapon.xf(Vector3(0.0, 0.044, -0.122))]]
		for x: float in [-0.028, 0.028]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(x, 0.050, -0.130), Vector3(x * 1.1, 0.020, -0.136)]), PackedFloat32Array([0.007, 0.001]), PackedFloat32Array([1.0, 1.1]), 5), Transform3D.IDENTITY])
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(x * 0.6, 0.036, -0.130), Vector3(x * 0.6, 0.062, -0.134)]), PackedFloat32Array([0.006, 0.001]), PackedFloat32Array([1.0, 1.1]), 5), Transform3D.IDENTITY])
		return parts), _gold, "Teeth")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_hair", func() -> Array:
		# White mane that falls from the helmet, moustache and beard.
		var parts: Array = []
		for i in 13:
			var a := lerpf(-1.55, 1.55, i / 12.0)
			var root := Vector3(sin(a) * 0.116, 0.185 - 0.02 * absf(a) / 1.55, cos(a) * 0.100 + 0.020)
			var length := 0.46 - 0.12 * absf(a) + 0.04 * (i % 3)
			var out := Vector3(sin(a), 0.0, cos(a))
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([root, root + out * 0.062 + Vector3(0.0, -0.06, 0.0), root + out * 0.092 + Vector3(0.0, -length * 0.55, 0.0), root + out * (0.09 + 0.03 * (i % 2)) + Vector3(0.0, -length, 0.02)]),
					PackedFloat32Array([0.018, 0.028, 0.024, 0.002]), PackedFloat32Array([0.9, 1.06, 0.96 + 0.08 * (i % 2), 0.86]), 6, Vector2(1.2, 0.6)), Transform3D.IDENTITY])
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(side * 0.008, 0.074, -0.140), Vector3(side * 0.050, 0.066, -0.136), Vector3(side * 0.082, 0.020, -0.116)]),
					PackedFloat32Array([0.011, 0.011, 0.001]), PackedFloat32Array([1.0, 1.05, 1.0]), 6), Transform3D.IDENTITY])
		for i in 3:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3((i - 1) * 0.020, -0.010, -0.112), Vector3((i - 1) * 0.026, -0.060, -0.122), Vector3((i - 1) * 0.012, -0.120, -0.104)]),
					PackedFloat32Array([0.014, 0.013, 0.001]), PackedFloat32Array([0.95, 1.05, 1.0]), 6), Transform3D.IDENTITY])
		return parts), _hair, "Hair")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_helmet", func() -> Array:
		var parts: Array = [[ToonSculpt.sculpted_lathe([
			[0.142, 0.152, 0.196, 0.006, 0.84], [0.150, 0.160, 0.222, 0.006, 1.0], [0.140, 0.150, 0.290, 0.008, 1.04], [0.096, 0.104, 0.350, 0.010, 1.08], [0.026, 0.026, 0.380, 0.012, 1.1]], 24, true, true, 0.018, 12.0), Transform3D.IDENTITY]]
		# Peak over the eyes.
		parts.append([DuelSculpt.sheet(func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.05, 1.05, u)
			return Vector3(sin(a) * lerpf(0.146, 0.176, v), 0.214 - 0.028 * v - 0.010 * cos(a) * v, -cos(a) * lerpf(0.152, 0.222, v)), DuelSculpt.steps(10), DuelSculpt.steps(2), 0.012, func(_u: float, v: float) -> float: return 0.9 + 0.2 * v), Transform3D.IDENTITY])
		# Neck guard in four rows with turned back ends.
		parts.append([DuelSculpt.plates(0.222, 0.055, Vector2(0.154, 0.166), Vector2(0.236, 0.232), 1.08, TAU - 1.08, 4, 0.012), Transform3D.IDENTITY])
		for side: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.chamfered_block(Vector3(0.064, 0.078, 0.014), 0.008, 1.0, 0.9), MorviWeapon.xf(Vector3(side * 0.172, 0.186, -0.118), Vector3(-6.0, -side * 36.0, side * 8.0))])
		return parts), _armor, "Helmet")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_helmet_laces", func() -> Array:
		return DuelSculpt.laces(0.222, 0.055, Vector2(0.154, 0.166), Vector2(0.236, 0.232), 1.08, TAU - 1.08, 4, 15, 0.012)), _coat, "HelmetLaces")
	_add_part(_head, MorviWeapon.merge_cached("hanz2_crest", func() -> Array:
		# A wide crescent with a rising blade between its horns.
		var outline := PackedVector2Array()
		for i in 23:
			var a := lerpf(-2.25, 2.25, i / 22.0)
			outline.append(Vector2(sin(a) * 0.165, 0.150 - cos(a) * 0.150))
		for i in range(1, 22):
			var a := lerpf(2.25, -2.25, i / 22.0)
			outline.append(Vector2(sin(a) * 0.140, 0.172 - cos(a) * 0.138))
		var parts: Array = [[DuelSculpt.indexed(SparkFx.extrude(outline, 0.007)), MorviWeapon.xf(Vector3(0.0, 0.236, -0.178), Vector3(8.0, 0.0, 0.0))]]
		parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.244, -0.184), Vector3(0.0, 0.340, -0.176), Vector3(0.0, 0.450, -0.158)]), PackedFloat32Array([0.020, 0.017, 0.001]), PackedFloat32Array([0.95, 1.05, 1.12]), 6, Vector2(1.0, 0.45)), Transform3D.IDENTITY])
		var band := DuelSculpt.plates(0.226, 0.206, Vector2(0.155, 0.165), Vector2(0.157, 0.167), 0.0, TAU, 1, 0.002, 0.010)
		parts.append([band, MorviWeapon.xf(Vector3(0.0, 0.0, 0.006))])
		parts.append([DuelSculpt.plates(0.064, 0.050, Vector2(0.244, 0.240), Vector2(0.247, 0.243), 1.08, TAU - 1.08, 1, 0.002, 0.016), Transform3D.IDENTITY])
		parts.append([ToonSculpt.sculpted_lathe([[0.034, 0.034, 0.366, 0.012, 0.9], [0.030, 0.030, 0.380, 0.012, 1.1], [0.012, 0.012, 0.398, 0.012, 1.1]], 12), Transform3D.IDENTITY])
		return parts), _gold, "Crest")


func _build_wide_leg(side: float) -> void:
	var hip := _left_leg if side < 0.0 else _right_leg
	var shin := _left_shin if side < 0.0 else _right_shin
	var foot := _left_foot if side < 0.0 else _right_foot
	_add_part(hip, ToonSculpt.cached("hanz2_thigh", func() -> ArrayMesh:
		# Wide pleated trousers that hang over the greaves.
		return ToonSculpt.sculpted_lathe([[0.070, 0.074, -0.500, 0.0, 0.62], [0.122, 0.128, -0.470, 0.0, 0.86], [0.140, 0.148, -0.40, 0.0, 1.0], [0.124, 0.132, -0.22, 0.0, 1.03], [0.098, 0.106, -0.04, 0.0, 0.94], [0.070, 0.078, 0.03, 0.0, 0.84]], 40, true, true, 0.055, 10.0)), _cloth, "Thigh")
	_add_part(hip, MorviWeapon.merge_cached("hanz2_thigh_guard", func() -> Array:
		return [[DuelSculpt.plates(-0.200, -0.400, Vector2(0.126, 0.134), Vector2(0.146, 0.154), -0.72, 0.72, 3, 0.010), Transform3D.IDENTITY]]), _armor, "ThighGuard")
	_add_part(shin, ToonSculpt.cached("hanz2_shin", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.044, 0.046, -0.40, 0.0, 0.82], [0.054, 0.060, -0.18, 0.006, 0.98], [0.066, 0.068, -0.02, 0.0, 0.94]], 12)), _cloth, "Shin")
	_add_part(shin, MorviWeapon.merge_cached("hanz2_greave", func() -> Array:
		var parts: Array = []
		for i in 5:
			var a := lerpf(-1.25, 1.25, i / 4.0)
			parts.append([ToonSculpt.chamfered_block(Vector3(0.034, 0.270 - 0.03 * absf(i - 2), 0.016), 0.006, 1.0, 1.0, 0.94, 0.7), Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.070, -0.215, -cos(a) * 0.074))])
		parts.append([ToonSculpt.sculpted_lathe([[0.010, 0.010, -0.016, 0.0, 0.9], [0.054, 0.058, -0.006, 0.0, 1.0], [0.036, 0.040, 0.020, 0.0, 1.1], [0.006, 0.006, 0.028, 0.0, 1.1]], 12), MorviWeapon.xf(Vector3(0.0, -0.050, -0.074), Vector3(-90.0, 0.0, 0.0))])
		return parts), _armor, "Greave")
	_add_part(shin, MorviWeapon.merge_cached("hanz2_greave_gold", func() -> Array:
		var parts: Array = []
		for y: float in [-0.130, -0.300]:
			parts.append([DuelSculpt.plates(y + 0.009, y - 0.009, Vector2(0.080, 0.084), Vector2(0.080, 0.084), -1.5, 1.5, 1, 0.001, 0.010), Transform3D.IDENTITY])
		return parts), _gold, "GreaveGold")
	_add_part(foot, MorviWeapon.merge_cached("hanz2_sock", func() -> Array:
		return [[ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.0, 0.062), Vector3(0.0, 0.006, -0.03), Vector3(0.0, -0.010, -0.140)]),
			PackedFloat32Array([0.042, 0.050, 0.032]), PackedFloat32Array([0.9, 1.0, 1.06]), 10, Vector2(1.0, 0.74)), Transform3D.IDENTITY]]), _hair, "Sock")
	_add_part(foot, MorviWeapon.merge_cached("hanz2_sandal", func() -> Array:
		var parts: Array = [[ToonSculpt.chamfered_block(Vector3(0.106, 0.018, 0.262), 0.007), MorviWeapon.xf(Vector3(0.0, -0.040, -0.040))]]
		for side_: float in [-1.0, 1.0]:
			parts.append([ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3(0.0, 0.030, -0.110), Vector3(side_ * 0.044, 0.014, -0.05), Vector3(side_ * 0.050, -0.026, 0.02)]), PackedFloat32Array([0.007, 0.008, 0.007]), PackedFloat32Array([1.0, 1.0, 1.0]), 6), Transform3D.IDENTITY])
		return parts), _iron, "Sandal")


func _build_plated_arm(side: float) -> void:
	var arm := _left_arm if side < 0.0 else _right_arm
	var forearm := _left_forearm if side < 0.0 else _right_forearm
	_add_part(arm, ToonSculpt.cached("hanz2_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.056, 0.056, -0.29, 0.0, 0.8], [0.074, 0.074, -0.20, 0.0, 0.98], [0.078, 0.078, -0.06, 0.0, 1.02], [0.050, 0.050, 0.03, 0.0, 0.9]], 20, true, true, 0.05, 6.0)), _cloth, "UpperArm")
	# Large shoulder plate: five rows tied with cords, golden rim above and below.
	var place := func(u: float, v: float) -> Vector3:
		var z := (u - 0.5) * lerpf(0.215, 0.265, v)
		var out := 0.011 * DuelSculpt.in_row(v, 5)
		return Vector3(side * (0.060 + 0.070 * v + out - 0.7 * z * z * 2.6), 0.070 - 0.290 * v, z)
	_add_part(arm, MorviWeapon.merge_cached("hanz2_sode_%d" % side, func() -> Array:
		return [[DuelSculpt.sheet(place, DuelSculpt.steps(6), DuelSculpt.row_steps(5), 0.012, func(_u: float, v: float) -> float: return 0.72 + 0.40 * DuelSculpt.in_row(v, 5)), Transform3D.IDENTITY]]), _armor, "Sode")
	_add_part(arm, MorviWeapon.merge_cached("hanz2_sode_laces_%d" % side, func() -> Array:
		var cord := ToonSculpt.chamfered_block(Vector3(0.008, 0.030, 0.011), 0.003)
		var parts: Array = []
		for r in 5:
			for i in 7:
				var at: Vector3 = place.call((i + 0.5) / 7.0, (r + 0.42) / 5.0)
				parts.append([cord, MorviWeapon.xf(at + Vector3(side * 0.009, 0.0, 0.0), Vector3(0.0, 0.0, side * 15.0))])
		return parts), _coat, "SodeLaces")
	_add_part(arm, MorviWeapon.merge_cached("hanz2_sode_gold_%d" % side, func() -> Array:
		var parts: Array = []
		for v: float in [0.0, 1.0]:
			var points := PackedVector3Array()
			for i in 6:
				points.append(place.call(i / 5.0, v) as Vector3)
			parts.append([ToonSculpt.curved_tube_shaded(points, PackedFloat32Array([0.012, 0.012, 0.012, 0.012, 0.012, 0.012]), PackedFloat32Array([1.0, 1.0, 1.05, 1.05, 1.0, 1.0]), 7), Transform3D.IDENTITY])
		return parts), _gold, "SodeGold")
	_add_part(forearm, ToonSculpt.cached("hanz2_forearm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.034, 0.034, -0.245, 0.0, 0.86], [0.046, 0.046, -0.12, 0.0, 1.0], [0.054, 0.054, 0.02, 0.0, 0.92]], 12)), _cloth, "Forearm")
	_add_part(forearm, MorviWeapon.merge_cached("hanz2_kote", func() -> Array:
		var parts: Array = []
		for i in 6:
			var a := side * PI * 0.5 + (i - 2.5) * 0.52
			parts.append([ToonSculpt.chamfered_block(Vector3(0.026, 0.180, 0.012), 0.005, 1.0, 1.0, 0.94, 0.7), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.05), Vector3(sin(a) * 0.054, -0.120, -cos(a) * 0.054))])
		parts.append([ToonSculpt.chamfered_block(Vector3(0.022, 0.070, 0.076), 0.010), MorviWeapon.xf(Vector3(side * 0.036, -0.262, 0.0))])
		return parts), _armor, "Kote")
	_add_part(forearm, MorviWeapon.merge_cached("hanz2_wrist", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([[0.042, 0.042, -0.226, 0.0, 0.9], [0.050, 0.050, -0.218, 0.0, 1.08], [0.050, 0.050, -0.206, 0.0, 1.08], [0.044, 0.044, -0.198, 0.0, 0.9]], 14), Transform3D.IDENTITY]]), _gold, "Wrist")
	_add_part(forearm, MorviWeapon.merge_cached("hanz2_fist", func() -> Array:
		return [[ToonSculpt.chamfered_block(Vector3(0.066, 0.076, 0.074), 0.026), MorviWeapon.xf(Vector3(0.0, -0.280, 0.0))]]), _cloth, "Fist")

#endregion


func weapon_nodes() -> Array[Node3D]:
	return [_right_weapon]


func _skin_key() -> String:
	return "hanz"


func _skin_keeps() -> Array[Node3D]:
	return [_right_weapon, _scabbard]


func _on_skin(on: bool) -> void:
	_wider = 0.035 if on else 0.0
	_scabbard.position = Vector3(-0.10, 0.03, 0.0) if on else Vector3.ZERO
	_scabbard.rotation = Vector3(0.0, -0.62, 0.0) if on else Vector3.ZERO


func light_color() -> Color:
	return Color(0.45, 0.80, 1.0)
