extends "res://art/characters/morvi_model.gd"
## Drak: a lanky vampire past his best years. Huge collar, bat ears, hooked nose, one gold fang and
## claws as long as his forearms. Skeleton and motion come from Morvi.

var _skin: Material
var _cloth: Material
var _lining: Material
var _shirt: Material
var _gold: Material
var _claws: Array[Node3D] = []
var _claw: Material
var _eyes: Material


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([DrakWeapon.CLOTH, DrakWeapon.LINING, DrakWeapon.CLAW, DrakWeapon.SHIRT])


func set_crow(_on: bool) -> void:
	pass


## An old stage actor: upright, chin high, the hands dangling in front of the chest until they strike.
## The edges of the hands say where the palms look.
func _make_moves() -> void:
	_pace = 1.6
	_life = 1.6
	_armed = [false, false]
	_whole.append_array([&"pounce", &"cloud", &"feast"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.06, 0.0), HIPS_TURN: Vector3(0.02, -0.18, 0.0), TORSO: Vector3(-0.10, 0.10, 0.0), HEAD: Vector3(0.16, 0.06, -0.05),
		R: Vector3(0.20, 0.32, -0.40), R_EDGE: Vector3(0.0, -0.9, -0.4), L: Vector3(-0.24, 0.24, -0.42), L_EDGE: Vector3(0.0, -0.9, -0.4), R_ELBOW: Vector3(1.0, 0.1, 0.1), L_ELBOW: Vector3(-1.0, 0.1, 0.1),
		FOOT_L: Vector3(-0.10, 0.0, -0.18), FOOT_R: Vector3(0.12, 0.0, 0.18),
	})
	_stance = s
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.08, 0.0), HIPS_TURN: Vector3(-0.22, 0.0, 0.0), TORSO: Vector3(-0.34, 0.0, 0.0), HEAD: Vector3(0.52, 0.0, 0.0), R: Vector3(0.50, 0.06, 0.24), L: Vector3(-0.50, 0.06, 0.24), R_EDGE: Vector3(0.0, 0.4, 0.9), L_EDGE: Vector3(0.0, 0.4, 0.9), R_ELBOW: Vector3(0.9, 0.3, 0.2), L_ELBOW: Vector3(-0.9, 0.3, 0.2),
	})
	_arm_swing = 0.4
	_air = change(s, {
		HIPS: Vector3(0.0, 0.02, 0.0), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.10, 0.0, 0.0), HEAD: Vector3(0.24, 0.0, 0.0), R: Vector3(0.54, 0.54, 0.0), L: Vector3(-0.54, 0.54, 0.0), R_EDGE: Vector3(0.0, -1.0, -0.2), L_EDGE: Vector3(0.0, -1.0, -0.2),
		FOOT_L: Vector3(-0.09, 0.26, -0.10), FOOT_R: Vector3(0.09, 0.12, 0.20), MISC: Vector3(0.0, -0.8, -1.1),
	})
	# Rakes from high above the shoulder; the other claw is already drawn back.
	var step := change(s, {HIPS: Vector3(0.0, -0.16, -0.18), FOOT_R: Vector3(0.12, 0.0, -0.50), FOOT_L: Vector3(-0.13, 0.0, 0.28), L: Vector3(-0.42, 0.44, 0.04), MISC: Vector3(0.0, -0.9, 0.0)})
	var rake: Array = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS_TURN: Vector3(0.04, -0.36, 0.0), TORSO: Vector3(0.12, -0.46, 0.0), HEAD: Vector3(0.0, 0.70, 0.0), R: Vector3(0.42, 0.78, 0.04), R_EDGE: Vector3(0.0, -0.3, -1.0)}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.12, 0.16, 0.0), TORSO: Vector3(-0.26, 0.24, 0.0), HEAD: Vector3(0.40, -0.30, 0.0), R: Vector3(0.10, 0.36, -0.54), R_EDGE: Vector3(-0.6, -0.8, 0.2)}), EVEN],
		[0.125, change(step, {HIPS_TURN: Vector3(-0.14, 0.40, 0.0), TORSO: Vector3(-0.36, 0.64, 0.12), HEAD: Vector3(0.50, -0.80, 0.0), R: Vector3(-0.26, -0.04, -0.32), R_EDGE: Vector3(-0.6, 0.0, 0.8)}), EVEN],
		[0.185, change(step, {HIPS_TURN: Vector3(-0.14, 0.42, 0.0), TORSO: Vector3(-0.36, 0.72, 0.12), HEAD: Vector3(0.50, -0.86, 0.0), R: Vector3(-0.30, -0.06, -0.20), R_EDGE: Vector3(-0.3, 0.2, 0.9)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	_moves[&"right"] = rake
	_moves[&"left"] = mirror_keys(rake)
	# Rises on tiptoe with both claws up like a bat, and comes down on you with all of it.
	var bat := change(s, {HIPS: Vector3(0.0, 0.03, 0.06), HIPS_TURN: Vector3(0.10, 0.0, 0.0), TORSO: Vector3(0.24, 0.0, 0.0), HEAD: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.44, 0.84, -0.06), L: Vector3(-0.44, 0.84, -0.06), R_EDGE: Vector3(0.0, -0.3, -1.0), L_EDGE: Vector3(0.0, -0.3, -1.0), MISC: Vector3(0.0, -0.8, -0.8)})
	var torn := change(s, {HIPS: Vector3(0.0, -0.30, -0.20), HIPS_TURN: Vector3(-0.22, 0.0, 0.0), TORSO: Vector3(-0.56, 0.0, 0.0), HEAD: Vector3(0.66, 0.0, 0.0), FOOT_L: Vector3(-0.17, 0.0, -0.52), FOOT_R: Vector3(0.18, 0.0, 0.32), MISC: Vector3(0.0, 0.0, -0.9)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.12, bat, SETTLE],
		[0.17, change(bat, {TORSO: Vector3(0.30, 0.0, 0.0), R: Vector3(0.42, 0.86, 0.06), L: Vector3(-0.42, 0.86, 0.06)}), SMOOTH],
		[HEAVY_IMPACT, change(torn, {TORSO: Vector3(-0.30, 0.0, 0.0), HEAD: Vector3(0.44, 0.0, 0.0), R: Vector3(0.18, 0.38, -0.52), L: Vector3(-0.18, 0.38, -0.52), R_EDGE: Vector3(-0.5, -0.9, 0.0), L_EDGE: Vector3(0.5, -0.9, 0.0)}), FAST],
		[0.32, change(torn, {R: Vector3(-0.14, 0.02, -0.40), L: Vector3(0.14, -0.02, -0.42), R_EDGE: Vector3(-0.8, 0.0, 0.6), L_EDGE: Vector3(0.8, 0.0, 0.6)}), EVEN],
		[0.52, change(torn, {TORSO: Vector3(-0.60, 0.0, 0.0), R: Vector3(-0.18, 0.0, -0.32), L: Vector3(0.18, -0.04, -0.34), R_EDGE: Vector3(-0.8, 0.0, 0.6), L_EDGE: Vector3(0.8, 0.0, 0.6)}), SETTLE],
		[0.78, change(s, {HIPS: Vector3(0.0, -0.10, -0.04), TORSO: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.40, 0.10, -0.24), L: Vector3(-0.40, 0.08, -0.26)}), SMOOTH],
		[HEAVY_DURATION, null, SMOOTH],
	]
	# A dancer's turn with both arms out.
	var spin := change(s, {HIPS: Vector3(0.0, -0.10, 0.0), HIPS_TURN: Vector3(0.0, 0.0, 0.0), TORSO: Vector3(-0.08, -0.10, 0.0), HEAD: Vector3(0.10, -0.4, 0.0), R: Vector3(0.60, 0.40, -0.08), L: Vector3(-0.58, 0.32, 0.08), R_EDGE: Vector3(0.0, 0.0, 1.0), L_EDGE: Vector3(0.0, 0.0, -1.0), FOOT_L: Vector3(-0.06, 0.0, 0.0), FOOT_R: Vector3(0.26, 0.16, 0.10), MISC: Vector3(0.0, -0.8, -0.6)})
	var whirl: Array = [[0.0, null, SMOOTH], [0.05, turned(spin, 0.6), SETTLE]]
	for i in 7:
		whirl.append([0.05 + 0.045 * (i + 1), turned(spin, 0.6 - (TAU + 0.6) * (i + 1) / 7.0), EVEN])
	whirl.append([0.3651, spin, EVEN])
	whirl.append([0.45, null, SMOOTH])
	_moves[&"claws"] = whirl
	# Flies at a throat with spread arms and closes them around it.
	_moves[&"pounce"] = [
		[0.0, null, SMOOTH],
		[0.07, change(s, {HIPS: Vector3(0.0, -0.30, 0.10), TORSO: Vector3(-0.40, 0.0, 0.0), HEAD: Vector3(0.50, 0.0, 0.0), R: Vector3(0.44, 0.10, 0.12), L: Vector3(-0.44, 0.10, 0.12)}), SETTLE],
		[0.18, change(_air, {HIPS: Vector3(0.0, 0.0, -0.10), HIPS_TURN: Vector3(-0.90, 0.0, 0.0), TORSO: Vector3(-0.20, 0.0, 0.0), HEAD: Vector3(0.90, 0.0, 0.0), R: Vector3(0.40, 0.72, -0.24), L: Vector3(-0.40, 0.72, -0.24), FOOT_L: Vector3(-0.10, 0.52, 0.56), FOOT_R: Vector3(0.10, 0.40, 0.62), MISC: Vector3(0.0, -1.3, -1.3)}), FAST],
		[0.40, change(_air, {HIPS: Vector3(0.0, 0.0, -0.10), HIPS_TURN: Vector3(-0.86, 0.0, 0.0), TORSO: Vector3(-0.16, 0.0, 0.0), HEAD: Vector3(0.90, 0.0, 0.0), R: Vector3(0.44, 0.74, -0.20), L: Vector3(-0.44, 0.74, -0.20), FOOT_L: Vector3(-0.10, 0.46, 0.56), FOOT_R: Vector3(0.10, 0.36, 0.62), MISC: Vector3(0.0, -1.3, -1.3)}), SMOOTH],
		[0.50, change(torn, {HIPS: Vector3(0.0, -0.18, -0.20), TORSO: Vector3(-0.46, 0.0, 0.0), HEAD: Vector3(0.30, 0.20, 0.20), R: Vector3(0.0, 0.34, -0.46), L: Vector3(0.02, 0.26, -0.46), R_EDGE: Vector3(-0.8, 0.0, 0.6), L_EDGE: Vector3(0.8, 0.0, 0.6)}), FAST],
		[0.62, change(torn, {HIPS: Vector3(0.0, -0.20, -0.16), TORSO: Vector3(-0.54, 0.10, 0.0), HEAD: Vector3(0.16, 0.24, 0.26), R: Vector3(0.0, 0.32, -0.40), L: Vector3(0.02, 0.24, -0.40), R_EDGE: Vector3(-0.8, 0.0, 0.6), L_EDGE: Vector3(0.8, 0.0, 0.6)}), SETTLE],
		[0.80, null, SMOOTH],
	]
	# Throws the cape over his face like a curtain and lets it fall open.
	_moves[&"cloud"] = [
		[0.0, null, SMOOTH],
		[0.11, change(s, {HIPS: Vector3(0.0, -0.16, 0.0), HIPS_TURN: Vector3(-0.06, 0.40, 0.0), TORSO: Vector3(-0.20, 0.30, 0.0), HEAD: Vector3(-0.10, -0.10, 0.0), R: Vector3(-0.10, 0.50, -0.34), R_EDGE: Vector3(0.0, 0.0, 1.0), L: Vector3(-0.30, 0.10, 0.10), L_EDGE: Vector3(0.0, -0.3, 1.0)}), SETTLE],
		[0.17, change(s, {HIPS: Vector3(0.0, -0.18, 0.0), HIPS_TURN: Vector3(-0.06, 0.44, 0.0), TORSO: Vector3(-0.24, 0.34, 0.0), HEAD: Vector3(-0.12, -0.10, 0.0), R: Vector3(-0.12, 0.50, -0.32), R_EDGE: Vector3(0.0, 0.0, 1.0), L: Vector3(-0.30, 0.10, 0.10), L_EDGE: Vector3(0.0, -0.3, 1.0)}), SMOOTH],
		[0.28, change(s, {HIPS: Vector3(0.0, -0.02, 0.0), HIPS_TURN: Vector3(0.04, -0.30, 0.0), TORSO: Vector3(0.18, -0.30, 0.0), HEAD: Vector3(-0.10, 0.40, 0.0), R: Vector3(0.58, 0.64, 0.0), R_EDGE: Vector3(0.0, 0.0, -1.0), L: Vector3(-0.56, 0.44, 0.10), L_EDGE: Vector3(0.0, 0.0, -1.0), MISC: Vector3(0.0, -0.5, -0.5)}), FAST],
		[0.45, null, SMOOTH],
	]
	# Conducts the blood out of everyone, chokes it in his fists and drinks.
	var call_ := change(s, {HIPS: Vector3(0.0, -0.02, 0.0), HIPS_TURN: Vector3(0.08, 0.0, 0.0), TORSO: Vector3(0.22, 0.0, 0.0), HEAD: Vector3(-0.10, 0.0, 0.0), R: Vector3(0.52, 0.62, -0.26), L: Vector3(-0.52, 0.62, -0.26), R_EDGE: Vector3(0.0, 1.0, 0.0), L_EDGE: Vector3(0.0, 1.0, 0.0)})
	_moves[&"feast"] = [
		[0.0, null, SMOOTH],
		[0.12, change(s, {HIPS: Vector3(0.0, -0.20, 0.0), TORSO: Vector3(-0.36, 0.0, 0.0), HEAD: Vector3(0.20, 0.0, 0.0), R: Vector3(0.12, 0.10, -0.40), L: Vector3(-0.12, 0.10, -0.40), R_EDGE: Vector3(0.0, 1.0, 0.0), L_EDGE: Vector3(0.0, 1.0, 0.0)}), SETTLE],
		[0.28, call_, FLOW],
		[0.45, change(call_, {TORSO: Vector3(0.30, 0.0, 0.0), HEAD: Vector3(-0.06, 0.0, 0.0), R: Vector3(0.54, 0.70, -0.20), L: Vector3(-0.54, 0.70, -0.20)}), FLOW],
		[0.54, change(torn, {HIPS: Vector3(0.0, -0.26, -0.04), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.46, 0.0, 0.0), HEAD: Vector3(0.10, 0.0, 0.0), R: Vector3(0.06, 0.30, -0.30), L: Vector3(-0.06, 0.26, -0.32), R_EDGE: Vector3(-0.4, 0.0, 0.9), L_EDGE: Vector3(0.4, 0.0, 0.9)}), FAST],
		[0.70, change(s, {HIPS: Vector3(0.0, -0.08, 0.04), HIPS_TURN: Vector3(0.10, 0.0, 0.0), TORSO: Vector3(0.20, 0.0, 0.0), HEAD: Vector3(0.50, 0.0, 0.0), R: Vector3(0.10, 0.40, -0.26), L: Vector3(-0.10, 0.36, -0.28), R_EDGE: Vector3(-0.4, 0.0, 0.9), L_EDGE: Vector3(0.4, 0.0, 0.9)}), SMOOTH],
		[0.90, null, SMOOTH],
	]


func _adjust(pose: PackedVector3Array, _live: PackedVector3Array) -> PackedVector3Array:
	if _gesture == &"feast":
		var shake := smoothstep(0.20, 0.44, _gesture_time) * (1.0 - smoothstep(0.62, 0.72, _gesture_time))
		pose[R] += Vector3(sin(_idle_time * 47.0), sin(_idle_time * 41.0), 0.0) * 0.010 * shake
		pose[L] += Vector3(sin(_idle_time * 43.0), sin(_idle_time * 52.0), 0.0) * 0.010 * shake
	return pose


func _build_character(root: Node3D) -> void:
	_skin = _register_material(DrakWeapon.skin())
	_cloth = _register_material(DrakWeapon.cloth())
	_lining = _register_material(DrakWeapon.lining())
	_shirt = _register_material(DrakWeapon.shirt())
	_gold = _register_material(DrakWeapon.gold())
	_claw = _register_material(DrakWeapon.claw())
	_eyes = _register_material(DrakWeapon.eyes())

	_hips = _node(root, "Hips", Vector3(0.0, 0.918, 0.0))
	_add_part(_hips, MorviWeapon.merge_cached("drak_hips_v1", func() -> Array:
		return [
			[ToonSculpt.sculpted_lathe([
				[0.120, 0.098, -0.090, 0.0, 0.80], [0.146, 0.118, 0.0, 0.0, 0.98], [0.136, 0.110, 0.09, 0.0, 0.94],
			], 12), Transform3D.IDENTITY],
		]), _cloth, "HipsCloth")
	_add_part(_hips, MorviWeapon.merge_cached("drak_sash_v1", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([
			[0.146, 0.118, 0.030, 0.0, 0.84], [0.164, 0.134, 0.070, 0.0, 1.04], [0.150, 0.122, 0.112, 0.0, 0.9],
		], 12, true, true, 0.02, 5.0), Transform3D.IDENTITY]]), _lining, "Sash")

	_left_leg = _build_long_leg(-0.098, true)
	_right_leg = _build_long_leg(0.098, false)

	_torso = _node(_hips, "Torso", Vector3(0.0, 0.07, 0.0))
	_build_chest()
	_build_cape()
	_build_face()
	_left_arm = _build_claw_arm(-0.205, true)
	_right_arm = _build_claw_arm(0.205, false)


func _node(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _build_chest() -> void:
	_add_part(_torso, MorviWeapon.merge_cached("drak_vest_v1", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([
			[0.126, 0.096, 0.00, 0.000, 0.80], [0.142, 0.112, 0.13, -0.006, 0.96], [0.186, 0.130, 0.30, -0.008, 1.05],
			[0.182, 0.122, 0.40, 0.000, 1.02], [0.090, 0.082, 0.46, 0.000, 0.88],
		], 14), Transform3D.IDENTITY]]), _cloth, "Vest")
	_add_part(_torso, MorviWeapon.merge_cached("drak_shirt_v1", func() -> Array:
		var front := ToonSculpt.chamfered_block(Vector3(0.150, 0.300, 0.030), 0.010, 0.9, 0.9, 0.98, 0.7)
		var ruffle := ToonSculpt.chamfered_block(Vector3(0.098, 0.052, 0.030), 0.010, 0.8, 0.8, 0.96, 0.6)
		var parts: Array = [[front, MorviWeapon.xf(Vector3(0.0, 0.245, -0.118), Vector3(-5.0, 0.0, 0.0))]]
		for i in 4:
			parts.append([ruffle, MorviWeapon.xf(Vector3(0.0, 0.330 - i * 0.056, -0.142 + i * 0.004),
					Vector3(12.0, 0.0, 9.0 if i % 2 == 0 else -9.0), Vector3.ONE * (1.0 - i * 0.12))])
		return parts), _shirt, "Shirt")
	_add_part(_torso, MorviWeapon.merge_cached("drak_bow_v1", func() -> Array:
		# A bat instead of a bow tie.
		var wing := ToonSculpt.chamfered_block(Vector3(0.088, 0.058, 0.026), 0.008, 1.0, 1.0, 1.0, 0.6)
		var tip := ToonSculpt.chamfered_block(Vector3(0.052, 0.036, 0.022), 0.007, 1.0, 1.0, 1.0, 0.6)
		var knot := ToonSculpt.chamfered_block(Vector3(0.040, 0.050, 0.036), 0.010, 1.0, 1.0, 1.06, 0.6)
		return [
			[wing, MorviWeapon.xf(Vector3(-0.052, 0.408, -0.142), Vector3(0.0, 12.0, 14.0))],
			[wing, MorviWeapon.xf(Vector3(0.052, 0.408, -0.142), Vector3(0.0, -12.0, -14.0))],
			[tip, MorviWeapon.xf(Vector3(-0.104, 0.422, -0.130), Vector3(0.0, 20.0, -24.0))],
			[tip, MorviWeapon.xf(Vector3(0.104, 0.422, -0.130), Vector3(0.0, -20.0, 24.0))],
			[knot, MorviWeapon.xf(Vector3(0.0, 0.408, -0.150))],
		]), _lining, "BatTie")
	_add_part(_torso, MorviWeapon.merge_cached("drak_medal_v1", func() -> Array:
		var medal := ToonSculpt.sculpted_lathe([
			[0.030, 0.030, -0.010, 0.0, 0.86], [0.046, 0.046, 0.0, 0.0, 1.1], [0.030, 0.030, 0.010, 0.0, 0.9],
		], 12)
		var button := ToonSculpt.chamfered_block(Vector3(0.024, 0.024, 0.016), 0.006)
		return [
			[medal, MorviWeapon.xf(Vector3(0.0, 0.150, -0.150), Vector3(90.0, 0.0, 0.0))],
			[button, MorviWeapon.xf(Vector3(-0.098, 0.18, -0.108), Vector3(0.0, 24.0, 0.0))],
			[button, MorviWeapon.xf(Vector3(0.098, 0.18, -0.108), Vector3(0.0, -24.0, 0.0))],
			[button, MorviWeapon.xf(Vector3(-0.094, 0.09, -0.100), Vector3(0.0, 24.0, 0.0))],
			[button, MorviWeapon.xf(Vector3(0.094, 0.09, -0.100), Vector3(0.0, -24.0, 0.0))],
		]), _gold, "Medal")


## Curved sheet around the neck, open at the front. `inside` faces the head.
static func _collar(inside: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var steps := 18
	var rows := 4
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var v := r / float(rows)
		var line := PackedVector3Array()
		for s in steps + 1:
			var u := s / float(steps) * 2.0 - 1.0
			var angle := u * 2.15
			# Highest at both front points, lower behind the head.
			var top := 0.27 + 0.16 * pow(absf(u), 2.5) + 0.02 * cos(u * PI * 5.0)
			var out := lerpf(0.105, 0.250, pow(v, 0.8)) - (0.012 if inside else 0.0)
			line.append(Vector3(sin(angle) * out * 1.12, 0.405 + top * v, cos(angle) * out * 0.86))
		grid.append(line)
	for r in rows:
		for s in steps:
			var shade := lerpf(0.72, 1.08, (r + 0.5) / rows)
			var color := Color(shade, shade, shade, 0.9)
			var quad := [grid[r][s], grid[r + 1][s], grid[r + 1][s + 1], grid[r][s + 1]]
			if inside:
				quad.reverse()
			MorviWeapon._quad_c(st, quad[0], color, quad[1], color, quad[2], color, quad[3], color)
	st.index()
	st.generate_normals()
	return st.commit()


func _build_cape() -> void:
	_add_part(_torso, ToonSculpt.cached("drak_collar_out_v2", _collar.bind(false)), _cloth, "CollarOut")
	_add_part(_torso, ToonSculpt.cached("drak_collar_in_v2", _collar.bind(true)), _lining, "CollarIn")
	_cloak_left = _node(_torso, "CapeLeft", Vector3(-0.075, 0.425, 0.095))
	_cloak_right = _node(_torso, "CapeRight", Vector3(0.075, 0.425, 0.095))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var pivot := _cloak_left if i == 0 else _cloak_right
		var tag := "l" if i == 0 else "r"
		var hang := MorviWeapon.xf(Vector3(side * 0.070, 0.0, 0.020), Vector3(80.0, side * 12.0, 0.0))
		_add_part(pivot, MorviWeapon.merge_cached("drak_cape_out_v1_" + tag, func() -> Array:
			return [[ToonSculpt.pleated_ribbon(0.24, 0.52, 1.14, 0.022, 3, 0.020, 0.030, 0.10), hang]]), _cloth, "CapeOut")
		_add_part(pivot, MorviWeapon.merge_cached("drak_cape_in_v1_" + tag, func() -> Array:
			return [[ToonSculpt.pleated_ribbon(0.21, 0.485, 1.10, 0.016, 3, 0.020, 0.030, 0.10),
					hang.translated(Vector3(0.0, 0.0, -0.022))]]), _lining, "CapeIn")


func _build_face() -> void:
	_head = _node(_torso, "Head", Vector3(0.0, 0.46, 0.0))
	_add_part(_head, MorviWeapon.merge_cached("drak_skin_head_v1", func() -> Array:
		var skull := ToonSculpt.sculpted_lathe([
			[0.030, 0.034, -0.010, -0.030, 0.80], [0.068, 0.076, 0.030, -0.022, 0.92], [0.104, 0.112, 0.100, -0.010, 1.0],
			[0.122, 0.130, 0.185, 0.0, 1.06], [0.112, 0.122, 0.260, 0.004, 1.04], [0.062, 0.070, 0.312, 0.006, 1.0],
		], 14)
		var neck := ToonSculpt.sculpted_lathe([[0.052, 0.052, -0.07, 0.0, 0.76], [0.048, 0.048, 0.04, 0.0, 0.86]], 8)
		var nose := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, 0.200, -0.110), Vector3(0.0, 0.186, -0.190), Vector3(0.0, 0.140, -0.238),
					Vector3(0.0, 0.098, -0.226)]),
			PackedFloat32Array([0.026, 0.036, 0.040, 0.022]), PackedFloat32Array([0.98, 1.08, 1.1, 0.88]), 9)
		var chin := ToonSculpt.chamfered_block(Vector3(0.076, 0.050, 0.060), 0.016, 0.9, 0.8, 1.0, 0.8)
		var cheek := ToonSculpt.chamfered_block(Vector3(0.050, 0.040, 0.040), 0.014, 0.9, 0.8, 1.08, 0.7)
		return [
			[skull, Transform3D.IDENTITY], [neck, Transform3D.IDENTITY], [nose, Transform3D.IDENTITY],
			[_ear(-1.0), Transform3D.IDENTITY], [_ear(1.0), Transform3D.IDENTITY],
			[chin, MorviWeapon.xf(Vector3(0.0, 0.012, -0.082))],
			[cheek, MorviWeapon.xf(Vector3(-0.072, 0.128, -0.098), Vector3(0.0, 34.0, 0.0))],
			[cheek, MorviWeapon.xf(Vector3(0.072, 0.128, -0.098), Vector3(0.0, -34.0, 0.0))],
		]), _skin, "Face")
	_add_part(_head, MorviWeapon.merge_cached("drak_hair_v1", func() -> Array:
		# Greasy hair combed back over a widow's peak, one long eyebrow.
		var cap := ToonSculpt.sculpted_lathe([
			[0.129, 0.136, 0.205, 0.014, 0.80], [0.128, 0.136, 0.262, 0.014, 1.0], [0.092, 0.100, 0.318, 0.012, 1.08],
			[0.030, 0.034, 0.346, 0.012, 1.12],
		], 14, true, true, 0.03, 7.0)
		var peak := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, 0.330, -0.050), Vector3(0.0, 0.286, -0.112), Vector3(0.0, 0.234, -0.134)]),
			PackedFloat32Array([0.054, 0.040, 0.003]), PackedFloat32Array([1.05, 1.0, 0.9]), 8, Vector2(1.1, 0.5))
		var lock := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, 0.31, 0.04), Vector3(0.0, 0.27, 0.13), Vector3(0.0, 0.17, 0.165), Vector3(0.0, 0.10, 0.200)]),
			PackedFloat32Array([0.050, 0.046, 0.036, 0.003]), PackedFloat32Array([1.05, 1.0, 0.9, 1.05]), 8)
		var burn := ToonSculpt.chamfered_block(Vector3(0.020, 0.090, 0.040), 0.008, 0.9, 0.9, 0.9, 0.6)
		var brow := ToonSculpt.chamfered_block(Vector3(0.098, 0.030, 0.034), 0.009, 1.0, 0.9, 1.0, 0.6)
		return [
			[cap, Transform3D.IDENTITY], [peak, Transform3D.IDENTITY], [lock, Transform3D.IDENTITY],
			[lock, MorviWeapon.xf(Vector3(-0.055, -0.01, -0.010), Vector3(0.0, -24.0, 0.0))],
			[lock, MorviWeapon.xf(Vector3(0.055, -0.01, -0.010), Vector3(0.0, 24.0, 0.0))],
			[burn, MorviWeapon.xf(Vector3(-0.118, 0.160, -0.040))],
			[burn, MorviWeapon.xf(Vector3(0.118, 0.160, -0.040))],
			[brow, MorviWeapon.xf(Vector3(-0.046, 0.222, -0.130), Vector3(0.0, 14.0, -13.0))],
			[brow, MorviWeapon.xf(Vector3(0.046, 0.222, -0.130), Vector3(0.0, -14.0, 13.0))],
		]), _cloth, "Hair")
	_add_part(_head, MorviWeapon.merge_cached("drak_eyes_v1", func() -> Array:
		var eye := ToonSculpt.chamfered_block(Vector3(0.050, 0.030, 0.026), 0.009, 1.0, 0.9, 1.0, 0.3)
		return [
			[eye, MorviWeapon.xf(Vector3(-0.054, 0.186, -0.116), Vector3(0.0, 20.0, -9.0))],
			[eye, MorviWeapon.xf(Vector3(0.054, 0.186, -0.116), Vector3(0.0, -20.0, 9.0))],
		]), _eyes, "Eyes")
	_add_part(_head, MorviWeapon.merge_cached("drak_mouth_v1", func() -> Array:
		var mouth := ToonSculpt.chamfered_block(Vector3(0.096, 0.030, 0.030), 0.010, 0.9, 0.9, 0.7, 0.5)
		var bag := ToonSculpt.chamfered_block(Vector3(0.044, 0.010, 0.020), 0.004, 0.9, 0.9, 0.9, 0.3)
		return [
			[mouth, MorviWeapon.xf(Vector3(0.0, 0.066, -0.098), Vector3(0.0, 0.0, 4.0))],
			[bag, MorviWeapon.xf(Vector3(-0.054, 0.162, -0.120), Vector3(0.0, 20.0, 8.0))],
			[bag, MorviWeapon.xf(Vector3(0.054, 0.162, -0.120), Vector3(0.0, -20.0, -8.0))],
		]), _lining, "Mouth")
	_add_part(_head, ToonSculpt.cached("drak_fang_v1", _fang), _shirt, "Fang", Vector3(-0.030, 0.066, -0.114))
	_add_part(_head, ToonSculpt.cached("drak_fang_v1", _fang), _gold, "GoldFang", Vector3(0.030, 0.066, -0.114))


static func _fang() -> ArrayMesh:
	return ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(0.0, 0.008, 0.0), Vector3(0.0, -0.026, -0.008), Vector3(0.0, -0.064, 0.0)]),
		PackedFloat32Array([0.013, 0.011, 0.001]), PackedFloat32Array([0.9, 1.05, 1.15]), 6, Vector2.ONE, true, true, 0.5)


static func _ear(side: float) -> ArrayMesh:
	return ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(side * 0.100, 0.150, 0.0), Vector3(side * 0.172, 0.190, 0.004),
				Vector3(side * 0.236, 0.258, 0.018), Vector3(side * 0.282, 0.356, 0.040)]),
		PackedFloat32Array([0.036, 0.052, 0.036, 0.003]), PackedFloat32Array([0.86, 1.0, 1.06, 1.12]), 8, Vector2(1.0, 0.6))


func _build_long_leg(x: float, is_left: bool) -> Node3D:
	var hip := _node(_hips, "LeftLeg" if is_left else "RightLeg", Vector3(x, -0.02, 0.0))
	_add_part(hip, ToonSculpt.cached("drak_thigh_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.050, 0.052, -0.43, 0.0, 0.80], [0.060, 0.064, -0.24, -0.004, 0.96], [0.076, 0.080, -0.08, 0.0, 1.02], [0.076, 0.076, 0.0, 0.0, 0.92],
		], 10)), _cloth, "Thigh")
	var shin := _node(hip, "Shin", Vector3(0.0, -0.42, 0.0))
	_add_part(shin, MorviWeapon.merge_cached("drak_shin_v1", func() -> Array:
		var calf := ToonSculpt.sculpted_lathe([[0.044, 0.046, -0.38, 0.0, 0.8], [0.054, 0.058, -0.16, 0.004, 0.98], [0.052, 0.054, 0.0, 0.0, 0.92]], 10)
		var shoe := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, -0.412, 0.062), Vector3(0.0, -0.412, -0.05), Vector3(0.0, -0.424, -0.150), Vector3(0.0, -0.392, -0.232)]),
			PackedFloat32Array([0.044, 0.056, 0.044, 0.006]), PackedFloat32Array([0.86, 1.0, 1.08, 1.12]), 9, Vector2(1.0, 0.82))
		return [[calf, Transform3D.IDENTITY], [shoe, Transform3D.IDENTITY]]), _cloth, "Shin")
	_add_part(shin, MorviWeapon.merge_cached("drak_spat_v1", func() -> Array:
		var spat := ToonSculpt.sculpted_lathe([[0.060, 0.064, -0.392, 0.0, 0.9], [0.056, 0.060, -0.340, 0.0, 1.04], [0.050, 0.054, -0.290, 0.0, 0.96]], 10)
		return [[spat, Transform3D.IDENTITY]]), _shirt, "Spat")
	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_claw_arm(x: float, is_left: bool) -> Node3D:
	var arm := _node(_torso, "LeftArm" if is_left else "RightArm", Vector3(x, 0.375, 0.0))
	_add_part(arm, ToonSculpt.cached("drak_upper_arm_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.042, 0.042, -0.28, 0.0, 0.8], [0.050, 0.050, -0.14, 0.0, 0.98], [0.062, 0.062, -0.03, 0.0, 1.06], [0.050, 0.050, 0.02, 0.0, 0.92],
		], 9)), _cloth, "UpperArm")
	var forearm := _node(arm, "Forearm", Vector3(0.0, -0.27, 0.0))
	_add_part(forearm, ToonSculpt.cached("drak_sleeve_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.066, 0.066, -0.200, 0.0, 0.86], [0.054, 0.054, -0.130, 0.0, 1.0], [0.044, 0.044, 0.0, 0.0, 0.92],
		], 10)), _cloth, "Sleeve")
	_add_part(forearm, ToonSculpt.cached("drak_cuff_v1", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.050, 0.050, -0.236, 0.0, 0.94], [0.062, 0.062, -0.214, 0.0, 1.06], [0.054, 0.054, -0.180, 0.0, 0.9],
		], 10, true, true, 0.05, 6.0)), _shirt, "Cuff")
	# The hand hangs along -Y with its back to the front.
	var hand := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, -0.235, 0.0))
	var side := -1.0 if is_left else 1.0
	_add_part(forearm, MorviWeapon.merge_cached("drak_hand_v1_%d" % side, func() -> Array:
		var parts: Array = []
		for piece: Array in _hand_parts(side):
			parts.append([piece[0], hand * (piece[1] as Transform3D)])
		return parts), _skin, "Hand")
	_claws.append(_add_part(forearm, MorviWeapon.merge_cached("drak_claws_v1", func() -> Array:
		var parts: Array = []
		for piece: Array in DrakWeapon.claw_fan(Vector3(0.0, 0.0, -0.10), 0.092, 1.12):
			parts.append([piece[0], hand * (piece[1] as Transform3D)])
		return parts), _claw, "Claws"))
	if is_left:
		_left_forearm = forearm
	else:
		_right_forearm = forearm
	return arm


## Flat bony hand along -Z with its back along +Y.
static func _hand_parts(side: float) -> Array:
	var palm := ToonSculpt.chamfered_block(Vector3(0.082, 0.042, 0.082), 0.014, 0.9, 1.0, 1.0, 0.8)
	var finger := ToonSculpt.chamfered_block(Vector3(0.019, 0.021, 0.052), 0.006, 1.0, 0.84, 1.04, 0.5)
	var thumb := ToonSculpt.chamfered_block(Vector3(0.022, 0.022, 0.056), 0.007, 1.0, 0.7, 1.04, 0.5)
	var parts: Array = [
		[palm, MorviWeapon.xf(Vector3(0.0, 0.0, -0.030))],
		[thumb, MorviWeapon.xf(Vector3(-side * 0.050, -0.012, -0.034), Vector3(-14.0, side * 34.0, 0.0))],
	]
	for i in 4:
		var x := (i - 1.5) / 1.5
		parts.append([finger, MorviWeapon.xf(Vector3(x * 0.038, 0.004 - 0.005 * x * x, -0.086), Vector3(0.0, -x * 7.0, 0.0))])
	return parts


func weapon_nodes() -> Array[Node3D]:
	return [_left_forearm, _right_forearm]


func light_color() -> Color:
	return Color(1.0, 0.25, 0.25)


func _skin_key() -> String:
	return "drak"


func _skin_keeps() -> Array[Node3D]:
	return _claws


func _on_skin(_on: bool) -> void:
	pass


