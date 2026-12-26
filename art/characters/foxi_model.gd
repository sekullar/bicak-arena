extends CharacterModel
## Foxi third-person model: slim sly fox trickster with huge fluffy tail, half-mask,
## short violet cape with dark lining, bandaged wrists, gold charms, and kusarigama.

const QUICK_IMPACT := 0.08
const QUICK_DURATION := 0.38
const HEAVY_IMPACT := 0.26
const HEAVY_DURATION := 1.15
const HEAVY_REACH := 5.5

var _cape_pivot: Node3D

var _tail_segs: Array[Node3D] = []
var _right_hand_anchor: Node3D
var _left_chain_anchor: Node3D
var _sickle_root: Node3D
var _sickle_turn := Vector3.ZERO
var _hook_state := 0
var _sickle_pommel: Node3D
var _weight_pivot: Node3D
var _chain_mmi: MultiMeshInstance3D
var _chain_mat: ShaderMaterial

# Springy tail follow-through state.
var _tail_yaw := 0.42
var _tail_yaw_vel := 0.0
var _tail_pitch := 0.0
var _tail_pitch_vel := 0.0
var _prev_torso_yaw := 0.0
var _prev_hips_y := 0.90


func _get_attack_duration(heavy: bool) -> float:
	return HEAVY_DURATION if heavy else QUICK_DURATION


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([
		Color(0.96, 0.44, 0.14),
		Color(0.68, 0.32, 0.98),
		Color(1.00, 0.80, 0.20),
		Color(0.98, 0.95, 0.90),
	])


func _apply_highlight_state() -> void:
	super._apply_highlight_state()
	if _chain_mmi != null:
		_chain_mmi.material_override = _highlight_material if _highlighted else _cloak_material if _cloaked else _chain_mat
		_chain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _cloaked \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _build_character(root: Node3D) -> void:
	var fur_orange := _register_material(ToonMaterial.create(Color(0.95, 0.43, 0.13), 0.014))
	ToonMaterial.with_shadow_tint(fur_orange, Color(0.48, 0.24, 0.44), 0.10)
	ToonMaterial.with_gradient(fur_orange, 0.22, -0.25, 0.45, Color(0.78, 0.64, 0.78), Color(1.08, 1.04, 0.98))
	ToonMaterial.dress(fur_orange, ToonMaterial.Kind.FUR, 0.028)

	var fur_white := _register_material(ToonMaterial.create(Color(0.98, 0.95, 0.90), 0.013))
	ToonMaterial.with_shadow_tint(fur_white, Color(0.56, 0.54, 0.76), 0.06)
	ToonMaterial.with_gradient(fur_white, 0.16, -0.25, 0.40, Color(0.84, 0.84, 0.94), Color(1.05, 1.04, 1.02))
	ToonMaterial.dress(fur_white, ToonMaterial.Kind.FUR, 0.028)

	var dark_cloth := _register_material(ToonMaterial.create(Color(0.15, 0.12, 0.23), 0.013))
	ToonMaterial.with_shadow_tint(dark_cloth, Color(0.34, 0.28, 0.56), 0.15)
	ToonMaterial.with_detail_outline(dark_cloth, 0.62)
	ToonMaterial.dress(dark_cloth, ToonMaterial.Kind.HIDE)

	var violet_cape := _register_material(ToonMaterial.create(Color(0.48, 0.20, 0.78), 0.014))
	ToonMaterial.with_shadow_tint(violet_cape, Color(0.26, 0.18, 0.56), 0.14)
	ToonMaterial.with_gradient(violet_cape, 0.24, -0.45, 0.15, Color(0.72, 0.66, 0.88), Color(1.10, 1.04, 1.08))
	ToonMaterial.dress(violet_cape, ToonMaterial.Kind.VELVET)

	var bandage := _register_material(ToonMaterial.create(Color(0.92, 0.87, 0.78), 0.010))
	ToonMaterial.with_shadow_tint(bandage, Color(0.54, 0.46, 0.64), 0.09)
	ToonMaterial.with_detail_outline(bandage, 0.52)
	ToonMaterial.dress(bandage, ToonMaterial.Kind.LINEN)

	var gold := _register_material(ToonMaterial.create_metal(Color(1.00, 0.78, 0.20), 0.010))
	gold.set_shader_parameter("metal_sheen", 0.55)
	ToonMaterial.with_shadow_tint(gold, Color(0.56, 0.36, 0.48), 0.10)
	ToonMaterial.with_detail_outline(gold, 0.56)

	var glow := _register_material(ToonMaterial.create_emissive(
		Color(0.82, 0.44, 1.00), Color(0.74, 0.26, 1.00), 1.55, 0.006
	))
	ToonMaterial.with_detail_outline(glow, 0.32)

	_chain_mat = _register_material(ToonMaterial.create_metal(Color(0.38, 0.39, 0.52), 0.008))
	ToonMaterial.with_detail_outline(_chain_mat, 0.55)

	# --- HIPS (y = 0.90 so feet soles rest cleanly at y = 0.00) ---
	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, 0.90, 0.0)
	root.add_child(_hips)

	var hips_dark_mesh := FoxiWeapon.merge_cached("foxi_hips_dark_v2", func() -> Array:
		var pelvis := ToonSculpt.sculpted_lathe([
			[0.132, 0.106, -0.085, 0.0, 0.80],
			[0.162, 0.128,  0.000, 0.0, 0.98],
			[0.144, 0.114,  0.085, 0.0, 0.94],
		], 10, true, true, 0.02, 2.0, 0.0, 0.95)
		var pouch := ToonSculpt.chamfered_block(Vector3(0.056, 0.084, 0.078), 0.012, 0.94, 0.92, 0.88, 0.44)
		return [
			[pelvis, Transform3D.IDENTITY],
			[pouch, FoxiWeapon.xform(Vector3(-0.172, 0.018, -0.025), Vector3(0.0, 0.0, -10.0))],
			[pouch, FoxiWeapon.xform(Vector3( 0.172, 0.018, -0.025), Vector3(0.0, 0.0,  10.0))],
		]
	)
	_add_part(_hips, hips_dark_mesh, dark_cloth, "HipsDark")

	var hips_violet_mesh := FoxiWeapon.merge_cached("foxi_hips_violet_v2", func() -> Array:
		var obi := ToonSculpt.sculpted_lathe([
			[0.164, 0.132, 0.005, 0.0, 0.84],
			[0.184, 0.148, 0.052, 0.0, 1.06],
			[0.168, 0.134, 0.102, 0.0, 0.88],
		], 12, true, true, 0.025, 4.0, 0.0, 0.72)
		var tab_side := ToonSculpt.pleated_ribbon(0.145, 0.095, 0.34, 0.022, 2, 0.010, 0.010, 0.042, 0.80)
		var tab_front := ToonSculpt.pleated_ribbon(0.115, 0.070, 0.28, 0.020, 2, 0.008, 0.008, 0.036, 0.76)
		return [
			[obi, Transform3D.IDENTITY],
			[tab_side, FoxiWeapon.xform(Vector3(-0.142, 0.022, 0.02), Vector3(76.0, -32.0, 0.0))],
			[tab_side, FoxiWeapon.xform(Vector3( 0.142, 0.022, 0.02), Vector3(76.0,  32.0, 0.0))],
			[tab_front, FoxiWeapon.xform(Vector3(0.0, 0.015, -0.136), Vector3(82.0, 180.0, 0.0))],
		]
	)
	_add_part(_hips, hips_violet_mesh, violet_cape, "HipsViolet")

	var hips_gold_mesh := FoxiWeapon.merge_cached("foxi_hips_gold_v2", func() -> Array:
		var buckle := ToonSculpt.chamfered_block(Vector3(0.088, 0.068, 0.034), 0.010, 1.0, 0.86, 0.96, 0.45)
		var charm_bell := ToonSculpt.sculpted_lathe([
			[0.010, 0.010, -0.024, 0.0, 0.86],
			[0.026, 0.026, -0.008, 0.0, 1.08],
			[0.024, 0.024,  0.012, 0.0, 1.02],
			[0.008, 0.008,  0.026, 0.0, 0.84],
		], 8, true, true, 0.0, 2.0, 0.0, 0.45)
		var charm_tag := ToonSculpt.chamfered_block(Vector3(0.034, 0.062, 0.014), 0.004, 1.0, 0.88, 1.02, 0.36)
		return [
			[buckle, FoxiWeapon.xform(Vector3(0.0, 0.052, -0.148))],
			[charm_bell, FoxiWeapon.xform(Vector3(-0.125, -0.008, -0.112))],
			[charm_bell, FoxiWeapon.xform(Vector3( 0.125, -0.008, -0.112))],
			[charm_tag, FoxiWeapon.xform(Vector3(0.168, -0.048, -0.068), Vector3(0.0, -30.0, 12.0))],
			[charm_bell, FoxiWeapon.xform(Vector3(0.0, 0.010, -0.164))],
		]
	)
	_add_part(_hips, hips_gold_mesh, gold, "HipsGold")

	# --- HUGE FLUFFY FOX TAIL (3 articulated segments, smooth lush S-curve!) ---
	_build_tail(fur_orange, fur_white)

	# --- LEGS (feet soles at world y = 0.0) ---
	_left_leg = _build_leg(-0.110, dark_cloth, bandage, true)
	_right_leg = _build_leg(0.110, dark_cloth, bandage, false)
	_hips.add_child(_left_leg)
	_hips.add_child(_right_leg)

	# --- TORSO & SHORT VIOLET CAPE WITH DARK LINING ---
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.06, 0.0)
	_hips.add_child(_torso)

	var torso_dark_mesh := FoxiWeapon.merge_cached("foxi_torso_dark_v2", func() -> Array:
		var tunic := ToonSculpt.sculpted_lathe([
			[0.136, 0.104, 0.00,  0.00, 0.80],
			[0.158, 0.118, 0.13, -0.006, 0.96],
			[0.204, 0.146, 0.29, -0.010, 1.04],
			[0.184, 0.130, 0.41,  0.000, 1.00],
			[0.100, 0.086, 0.46,  0.000, 0.86],
		], 12, true, true, 0.025, 4.0, 0.0, 0.98)
		var collar := ToonSculpt.sculpted_lathe([
			[0.122, 0.118, 0.420, 0.000, 0.84],
			[0.142, 0.136, 0.465, 0.005, 1.02],
			[0.126, 0.120, 0.495, 0.008, 0.90],
		], 10, true, true, 0.0, 2.0, 0.0, 0.72)
		return [
			[tunic, Transform3D.IDENTITY],
			[collar, Transform3D.IDENTITY],
		]
	)
	_add_part(_torso, torso_dark_mesh, dark_cloth, "TorsoDark")

	# Sculpted fluffy layered white fox chest fur tufts!
	var torso_white_mesh := FoxiWeapon.merge_cached("foxi_torso_white_v2", func() -> Array:
		var chest_core := ToonSculpt.sculpted_lathe([
			[0.032, 0.024, 0.215, -0.124, 0.84],
			[0.086, 0.056, 0.305, -0.130, 1.02],
			[0.112, 0.068, 0.388, -0.110, 1.08],
			[0.086, 0.058, 0.448, -0.068, 0.96],
		], 10, true, true, 0.09, 5.0, 0.0, 0.60)
		var tuft_lg := ToonSculpt.fur_tuft_cluster(3, 0.15, 0.032, 34.0, -0.025, 0.50)
		var tuft_sm := ToonSculpt.fur_tuft_cluster(2, 0.12, 0.026, 26.0, -0.020, 0.46)
		return [
			[chest_core, Transform3D.IDENTITY],
			[tuft_lg, FoxiWeapon.xform(Vector3(0.0, 0.320, -0.156), Vector3(160.0, 0.0, 0.0))],
			[tuft_sm, FoxiWeapon.xform(Vector3(-0.072, 0.382, -0.142), Vector3(148.0, 24.0, -24.0))],
			[tuft_sm, FoxiWeapon.xform(Vector3( 0.072, 0.382, -0.142), Vector3(148.0, -24.0, 24.0))],
		]
	)
	_add_part(_torso, torso_white_mesh, fur_white, "TorsoWhite")

	var torso_gold_mesh := FoxiWeapon.merge_cached("foxi_torso_gold_v2", func() -> Array:
		var clasp := ToonSculpt.chamfered_block(Vector3(0.096, 0.054, 0.036), 0.010, 1.0, 0.86, 0.98, 0.48)
		var chain_bead := ToonSculpt.sculpted_lathe([
			[0.011, 0.011, -0.014, 0.0, 0.88],
			[0.019, 0.019,  0.000, 0.0, 1.08],
			[0.011, 0.011,  0.014, 0.0, 0.88],
		], 6, true, true, 0.0, 2.0, 0.0, 0.38)
		var shoulder_pin := ToonSculpt.chamfered_block(Vector3(0.044, 0.026, 0.044), 0.006, 1.0, 0.82, 1.02, 0.40)
		return [
			[clasp, FoxiWeapon.xform(Vector3(0.0, 0.408, -0.148), Vector3(-12.0, 0.0, 0.0))],
			[chain_bead, FoxiWeapon.xform(Vector3(-0.072, 0.415, -0.132))],
			[chain_bead, FoxiWeapon.xform(Vector3( 0.072, 0.415, -0.132))],
			[shoulder_pin, FoxiWeapon.xform(Vector3(-0.185, 0.415, -0.046), Vector3(0.0, 0.0, 18.0))],
			[shoulder_pin, FoxiWeapon.xform(Vector3( 0.185, 0.415, -0.046), Vector3(0.0, 0.0, -18.0))],
		]
	)
	_add_part(_torso, torso_gold_mesh, gold, "TorsoGold")

	var torso_glow_mesh := FoxiWeapon.merge_cached("foxi_torso_glow_v2", func() -> Array:
		var gem := ToonSculpt.chamfered_block(Vector3(0.042, 0.036, 0.020), 0.006, 1.0, 0.74, 1.0, 0.25)
		var belt_gem := ToonSculpt.chamfered_block(Vector3(0.036, 0.030, 0.018), 0.005, 1.0, 0.76, 1.0, 0.24)
		return [
			[gem, FoxiWeapon.xform(Vector3(0.0, 0.408, -0.166), Vector3(-12.0, 0.0, 0.0))],
			[belt_gem, FoxiWeapon.xform(Vector3(0.0, -0.008, -0.164))],
		]
	)
	_add_part(_torso, torso_glow_mesh, glow, "TorsoGlow")

	# Short layered violet trickster cape with crisp dark inner lining & sleek shoulder lapels!
	_cape_pivot = Node3D.new()
	_cape_pivot.name = "CapePivot"
	_cape_pivot.position = Vector3(0.0, 0.425, 0.076)
	_torso.add_child(_cape_pivot)

	var cape_outer_mesh := FoxiWeapon.merge_cached("foxi_cape_outer_v2", func() -> Array:
		var shoulder_lapel := ToonSculpt.pleated_ribbon(0.115, 0.155, 0.22, 0.018, 1, 0.006, 0.012, 0.0, 0.82)
		var center_panel := ToonSculpt.pleated_ribbon(0.32, 0.48, 0.50, 0.020, 3, 0.014, 0.024, 0.105, 0.92)
		var side_wing := ToonSculpt.pleated_ribbon(0.18, 0.26, 0.46, 0.018, 2, 0.011, 0.018, 0.072, 0.88)
		return [
			[shoulder_lapel, FoxiWeapon.xform(Vector3(-0.135, 0.020, -0.068), Vector3(14.0, -148.0, -24.0))],
			[shoulder_lapel, FoxiWeapon.xform(Vector3( 0.135, 0.020, -0.068), Vector3(14.0,  148.0,  24.0))],
			[center_panel, FoxiWeapon.xform(Vector3(0.0, 0.012, 0.044), Vector3(52.0, 0.0, 0.0))],
			[side_wing, FoxiWeapon.xform(Vector3(-0.155, -0.005, 0.012), Vector3(50.0, -32.0, -18.0))],
			[side_wing, FoxiWeapon.xform(Vector3( 0.155, -0.005, 0.012), Vector3(50.0,  32.0,  18.0))],
		]
	)
	_add_part(_cape_pivot, cape_outer_mesh, violet_cape, "CapeOuter")

	var cape_lining_mesh := FoxiWeapon.merge_cached("foxi_cape_lining_v2", func() -> Array:
		# Crisp dark lining clearly visible on inner underside and peeking slightly beyond outer hem!
		var inner_center := ToonSculpt.pleated_ribbon(0.31, 0.46, 0.520, 0.018, 3, 0.012, 0.018, 0.092, 0.52)
		var inner_side := ToonSculpt.pleated_ribbon(0.17, 0.24, 0.478, 0.016, 2, 0.009, 0.014, 0.065, 0.48)
		return [
			[inner_center, FoxiWeapon.xform(Vector3(0.0, -0.008, 0.026), Vector3(52.0, 0.0, 0.0))],
			[inner_side, FoxiWeapon.xform(Vector3(-0.148, -0.024, -0.002), Vector3(50.0, -32.0, -18.0))],
			[inner_side, FoxiWeapon.xform(Vector3( 0.148, -0.024, -0.002), Vector3(50.0,  32.0,  18.0))],
		]
	)
	_add_part(_cape_pivot, cape_lining_mesh, dark_cloth, "CapeLining")

	# --- SCULPTED SLY FOX HEAD ---
	_build_head(fur_orange, fur_white, dark_cloth, gold, glow)

	# --- ARMS ---
	_left_arm = _build_arm(-0.222, fur_orange, bandage, true)
	_right_arm = _build_arm(0.222, fur_orange, bandage, false)
	_torso.add_child(_left_arm)
	_torso.add_child(_right_arm)

	# --- KUSARIGAMA WEAPON ---
	_sickle_root = Node3D.new()
	_sickle_root.name = "SickleRoot"
	root.add_child(_sickle_root)

	var sickle := FoxiWeapon.build_sickle(_toon_materials, _meshes, 1.0)
	sickle.scale = Vector3.ONE * 1.16
	_sickle_root.add_child(sickle)

	_sickle_pommel = Node3D.new()
	_sickle_pommel.name = "SicklePommel"
	_sickle_pommel.position = Vector3(0.0, -0.250, 0.0)
	_sickle_root.add_child(_sickle_pommel)

	_weight_pivot = Node3D.new()
	_weight_pivot.name = "WeightPivot"
	_weight_pivot.position = Vector3(0.0, -0.295, -0.025)
	_left_forearm.add_child(_weight_pivot)

	var weight := FoxiWeapon.build_weight(_toon_materials, _meshes, 1.0)
	weight.scale = Vector3.ONE * 1.05
	_weight_pivot.add_child(weight)

	_chain_mmi = FoxiWeapon.create_chain(root, 28, _chain_mat, "KusarigamaChain", true)


func _build_tail(fur_orange: Material, fur_white: Material) -> void:
	# Segment 0: lush orange tail root sweeping back and gently up from hips.
	var seg0 := Node3D.new()
	seg0.name = "TailSeg0"
	seg0.position = Vector3(0.0, 0.02, 0.125)
	_hips.add_child(seg0)

	var seg0_mesh := FoxiWeapon.merge_cached("foxi_tail_seg0_v2", func() -> Array:
		var body := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0,  0.00, 0.00),
				Vector3(0.0,  0.02, 0.14),
				Vector3(0.0,  0.07, 0.28),
				Vector3(0.0,  0.14, 0.42),
			]),
			PackedFloat32Array([0.088, 0.148, 0.205, 0.228]),
			PackedFloat32Array([0.82, 0.96, 1.05, 1.02]),
			10, Vector2(1.06, 0.96), true, true, 0.95
		)
		var tuft := ToonSculpt.fur_tuft_cluster(2, 0.17, 0.048, 28.0, 0.03, 0.50)
		return [
			[body, Transform3D.IDENTITY],
			[tuft, FoxiWeapon.xform(Vector3(-0.15, 0.07, 0.28), Vector3(66.0, -22.0, 56.0))],
			[tuft, FoxiWeapon.xform(Vector3( 0.15, 0.07, 0.28), Vector3(66.0,  22.0, -56.0))],
		]
	)
	_add_part(seg0, seg0_mesh, fur_orange, "TailBaseOrange")

	# Segment 1: MASSIVE plush orange belly seamlessly overlapping seg0's end!
	var seg1 := Node3D.new()
	seg1.name = "TailSeg1"
	seg1.position = Vector3(0.0, 0.11, 0.36)
	seg0.add_child(seg1)

	var seg1_mesh := FoxiWeapon.merge_cached("foxi_tail_seg1_v2", func() -> Array:
		var body := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, -0.02, -0.08),
				Vector3(0.0,  0.05,  0.10),
				Vector3(0.0,  0.14,  0.28),
				Vector3(0.0,  0.22,  0.46),
			]),
			PackedFloat32Array([0.215, 0.268, 0.278, 0.240]),
			PackedFloat32Array([0.94, 1.04, 1.08, 1.02]),
			10, Vector2(1.08, 0.98), true, true, 1.0
		)
		var tuft := ToonSculpt.fur_tuft_cluster(2, 0.20, 0.058, 30.0, 0.04, 0.56)
		return [
			[body, Transform3D.IDENTITY],
			[tuft, FoxiWeapon.xform(Vector3(-0.21, 0.12, 0.22), Vector3(64.0, -18.0, 62.0))],
			[tuft, FoxiWeapon.xform(Vector3( 0.21, 0.12, 0.22), Vector3(64.0,  18.0, -62.0))],
		]
	)
	_add_part(seg1, seg1_mesh, fur_orange, "TailMidOrange")

	# Segment 2: HUGE fluffy cream-white tail tip with clean jagged overlapping fur crown!
	var seg2 := Node3D.new()
	seg2.name = "TailSeg2"
	seg2.position = Vector3(0.0, 0.19, 0.40)
	seg1.add_child(seg2)

	var seg2_mesh := FoxiWeapon.merge_cached("foxi_tail_seg2_v2", func() -> Array:
		var body := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, -0.03, -0.07),
				Vector3(0.0,  0.06,  0.10),
				Vector3(0.0,  0.15,  0.26),
				Vector3(0.0,  0.22,  0.40),
				Vector3(0.0,  0.24,  0.52),
			]),
			PackedFloat32Array([0.236, 0.244, 0.186, 0.092, 0.014]),
			PackedFloat32Array([0.94, 1.04, 1.08, 1.06, 1.02]),
			10, Vector2(1.06, 0.98), true, true, 1.0
		)
		var crown_tuft := ToonSculpt.fur_tuft_cluster(2, 0.17, 0.052, 32.0, 0.02, 0.48)
		return [
			[body, Transform3D.IDENTITY],
			[crown_tuft, FoxiWeapon.xform(Vector3( 0.00,  0.17, 0.02), Vector3(-118.0, 0.0, 0.0))],
			[crown_tuft, FoxiWeapon.xform(Vector3(-0.19,  0.04, 0.03), Vector3(-108.0, 14.0, -76.0))],
			[crown_tuft, FoxiWeapon.xform(Vector3( 0.19,  0.04, 0.03), Vector3(-108.0, -14.0, 76.0))],
		]
	)
	_add_part(seg2, seg2_mesh, fur_white, "TailTipWhite")

	_tail_segs = [seg0, seg1, seg2]


func _build_head(
	fur_orange: Material,
	fur_white: Material,
	dark_cloth: Material,
	gold: Material,
	glow: Material
) -> void:
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 0.46, 0.0)
	_torso.add_child(_head)

	var head_orange_mesh := FoxiWeapon.merge_cached("foxi_head_orange_v2", func() -> Array:
		var skull := ToonSculpt.sculpted_lathe([
			[0.082, 0.082, 0.000, -0.008, 0.80],
			[0.132, 0.128, 0.055, -0.012, 0.95],
			[0.156, 0.148, 0.125, -0.010, 1.04],
			[0.148, 0.144, 0.195, -0.004, 1.06],
			[0.104, 0.108, 0.245,  0.004, 0.98],
			[0.054, 0.056, 0.268,  0.008, 0.92],
		], 12, true, true, 0.03, 2.0, 0.0, 0.92)
		var snout_bridge := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.118, -0.100),
				Vector3(0.0, 0.106, -0.175),
				Vector3(0.0, 0.096, -0.238),
			]),
			PackedFloat32Array([0.068, 0.048, 0.024]),
			PackedFloat32Array([0.96, 1.04, 1.06]),
			8, Vector2(1.12, 0.72), true, true, 0.80
		)
		var ear_outer := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.00, 0.00),
				Vector3(0.0, 0.08, -0.008),
				Vector3(0.0, 0.16, -0.012),
				Vector3(0.0, 0.22, -0.004),
			]),
			PackedFloat32Array([0.072, 0.058, 0.036, 0.014]),
			PackedFloat32Array([0.84, 0.98, 1.06, 1.02]),
			8, Vector2(1.18, 0.56), true, true, 0.94
		)
		var crest_tuft := ToonSculpt.fur_tuft_cluster(3, 0.11, 0.026, 26.0, 0.02, 0.45)
		return [
			[skull, Transform3D.IDENTITY],
			[snout_bridge, Transform3D.IDENTITY],
			[ear_outer, FoxiWeapon.xform(Vector3(-0.095, 0.205, 0.008), Vector3(10.0, 14.0, 22.0))],
			[ear_outer, FoxiWeapon.xform(Vector3( 0.095, 0.205, 0.008), Vector3(10.0, -14.0, -22.0))],
			[crest_tuft, FoxiWeapon.xform(Vector3(0.0, 0.252, -0.020), Vector3(26.0, 0.0, 0.0))],
		]
	)
	_add_part(_head, head_orange_mesh, fur_orange, "HeadOrange")

	var head_white_mesh := FoxiWeapon.merge_cached("foxi_head_white_v2", func() -> Array:
		var lower_muzzle := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.078, -0.088),
				Vector3(0.0, 0.074, -0.165),
				Vector3(0.0, 0.080, -0.228),
			]),
			PackedFloat32Array([0.074, 0.052, 0.024]),
			PackedFloat32Array([0.92, 1.02, 1.06]),
			8, Vector2(1.22, 0.68), true, true, 0.72
		)
		var cheek_ruff := ToonSculpt.fur_tuft_cluster(3, 0.125, 0.032, 30.0, 0.02, 0.55)
		var inner_ear := ToonSculpt.fur_tuft_cluster(2, 0.155, 0.028, 18.0, -0.01, 0.34)
		return [
			[lower_muzzle, Transform3D.IDENTITY],
			[cheek_ruff, FoxiWeapon.xform(Vector3(-0.128, 0.085, -0.042), Vector3(12.0, 22.0, 82.0))],
			[cheek_ruff, FoxiWeapon.xform(Vector3( 0.128, 0.085, -0.042), Vector3(12.0, -22.0, -82.0))],
			[inner_ear, FoxiWeapon.xform(Vector3(-0.098, 0.215, -0.018), Vector3(12.0, 14.0, 22.0))],
			[inner_ear, FoxiWeapon.xform(Vector3( 0.098, 0.215, -0.018), Vector3(12.0, -14.0, -22.0))],
		]
	)
	_add_part(_head, head_white_mesh, fur_white, "HeadWhite")

	var head_dark_mesh := FoxiWeapon.merge_cached("foxi_head_dark_v2", func() -> Array:
		var ear_tip := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([
				Vector3(0.0, 0.165, -0.012),
				Vector3(0.0, 0.228, -0.004),
				Vector3(0.0, 0.268,  0.006),
			]),
			PackedFloat32Array([0.042, 0.022, 0.004]),
			PackedFloat32Array([0.84, 0.98, 1.08]),
			6, Vector2(1.18, 0.56), true, true, 0.90
		)
		var nose := ToonSculpt.chamfered_block(Vector3(0.032, 0.024, 0.030), 0.008, 1.0, 0.72, 0.92, 0.38)
		var smirk := ToonSculpt.chamfered_block(Vector3(0.046, 0.008, 0.012), 0.003, 1.0, 0.85, 0.88, 0.18)
		var mask_bridge := ToonSculpt.chamfered_block(Vector3(0.056, 0.068, 0.044), 0.010, 0.95, 0.80, 0.90, 0.56)
		var mask_cheek := ToonSculpt.chamfered_block(Vector3(0.104, 0.064, 0.036), 0.012, 0.95, 0.82, 0.96, 0.62)
		var mask_wing := ToonSculpt.chamfered_block(Vector3(0.072, 0.040, 0.024), 0.008, 0.95, 0.65, 1.00, 0.58)
		var pupil := ToonSculpt.chamfered_block(Vector3(0.012, 0.024, 0.012), 0.003, 1.0, 0.85, 1.0, 0.0)
		return [
			[ear_tip, FoxiWeapon.xform(Vector3(-0.095, 0.205, 0.008), Vector3(10.0, 14.0, 22.0))],
			[ear_tip, FoxiWeapon.xform(Vector3( 0.095, 0.205, 0.008), Vector3(10.0, -14.0, -22.0))],
			[nose, FoxiWeapon.xform(Vector3(0.0, 0.092, -0.252), Vector3(14.0, 0.0, 0.0))],
			[smirk, FoxiWeapon.xform(Vector3(0.006, 0.058, -0.205), Vector3(0.0, -8.0, 10.0))],
			[mask_bridge, FoxiWeapon.xform(Vector3(0.0, 0.140, -0.148), Vector3(14.0, 0.0, 0.0))],
			[mask_cheek, FoxiWeapon.xform(Vector3(-0.068, 0.146, -0.132), Vector3(0.0, 26.0, -14.0))],
			[mask_cheek, FoxiWeapon.xform(Vector3( 0.068, 0.146, -0.132), Vector3(0.0, -26.0, 14.0))],
			[mask_wing, FoxiWeapon.xform(Vector3(-0.128, 0.172, -0.098), Vector3(0.0, 42.0, -24.0))],
			[mask_wing, FoxiWeapon.xform(Vector3( 0.128, 0.172, -0.098), Vector3(0.0, -42.0, 24.0))],
			[pupil, FoxiWeapon.xform(Vector3(-0.062, 0.146, -0.160), Vector3(0.0, 22.0, -10.0))],
			[pupil, FoxiWeapon.xform(Vector3( 0.062, 0.146, -0.160), Vector3(0.0, -22.0, 10.0))],
		]
	)
	_add_part(_head, head_dark_mesh, dark_cloth, "HeadDark")

	var head_gold_mesh := FoxiWeapon.merge_cached("foxi_head_gold_v2", func() -> Array:
		var brow := ToonSculpt.chamfered_block(Vector3(0.092, 0.015, 0.020), 0.004, 1.0, 0.86, 1.04, 0.36)
		var crest := ToonSculpt.chamfered_block(Vector3(0.024, 0.052, 0.020), 0.005, 1.0, 0.78, 1.06, 0.36)
		var ear_ring_pts := PackedVector3Array()
		var ear_ring_r := PackedFloat32Array()
		var ear_ring_sh := PackedFloat32Array()
		for i in 9:
			var a := TAU * float(i) / 8.0
			ear_ring_pts.append(Vector3(cos(a) * 0.026, sin(a) * 0.026, 0.0))
			ear_ring_r.append(0.0068)
			ear_ring_sh.append(0.92 + 0.14 * sin(a))
		var ear_ring := ToonSculpt.curved_tube_shaded(ear_ring_pts, ear_ring_r, ear_ring_sh, 5, Vector2.ONE, false, false, 0.42)
		return [
			[brow, FoxiWeapon.xform(Vector3(-0.068, 0.174, -0.140), Vector3(0.0, 26.0, -16.0))],
			[brow, FoxiWeapon.xform(Vector3( 0.068, 0.174, -0.140), Vector3(0.0, -26.0, 16.0))],
			[crest, FoxiWeapon.xform(Vector3(0.0, 0.164, -0.162), Vector3(16.0, 0.0, 0.0))],
			[ear_ring, FoxiWeapon.xform(Vector3(-0.168, 0.312, -0.005), Vector3(12.0, 72.0, 20.0))],
		]
	)
	_add_part(_head, head_gold_mesh, gold, "HeadGold")

	var head_glow_mesh := FoxiWeapon.merge_cached("foxi_head_glow_v2", func() -> Array:
		var eye_iris := ToonSculpt.chamfered_block(Vector3(0.048, 0.026, 0.018), 0.005, 1.0, 0.86, 1.0, 0.20)
		var mask_rune := ToonSculpt.chamfered_block(Vector3(0.036, 0.010, 0.014), 0.003, 1.0, 0.85, 1.0, 0.20)
		return [
			[eye_iris, FoxiWeapon.xform(Vector3(-0.064, 0.146, -0.152), Vector3(0.0, 24.0, -12.0))],
			[eye_iris, FoxiWeapon.xform(Vector3( 0.064, 0.146, -0.152), Vector3(0.0, -24.0, 12.0))],
			[mask_rune, FoxiWeapon.xform(Vector3(-0.112, 0.142, -0.114), Vector3(0.0, 36.0, -20.0))],
			[mask_rune, FoxiWeapon.xform(Vector3( 0.112, 0.142, -0.114), Vector3(0.0, -36.0, 20.0))],
		]
	)
	_add_part(_head, head_glow_mesh, glow, "HeadGlow")


func _build_leg(
	x_offset: float,
	dark_cloth: Material,
	bandage: Material,
	is_left: bool
) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if is_left else "RightLeg"
	hip.position = Vector3(x_offset, -0.02, 0.0)

	var thigh_mesh := FoxiWeapon.merge_cached("foxi_thigh_dark_v2", func() -> Array:
		var leg := ToonSculpt.sculpted_lathe([
			[0.058, 0.060, -0.42,  0.000, 0.80],
			[0.072, 0.076, -0.26, -0.006, 0.96],
			[0.084, 0.088, -0.11, -0.004, 1.04],
			[0.084, 0.084,  0.00,  0.000, 0.92],
		], 10, true, true, 0.02, 2.0, 0.0, 0.94)
		var knee := ToonSculpt.chamfered_block(Vector3(0.084, 0.080, 0.044), 0.014, 0.92, 0.82, 0.98, 0.48)
		return [
			[leg, Transform3D.IDENTITY],
			[knee, FoxiWeapon.xform(Vector3(0.0, -0.39, -0.056))],
		]
	)
	_add_part(hip, thigh_mesh, dark_cloth, "ThighDark")

	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0.0, -0.42, 0.0)
	hip.add_child(shin)

	var shin_wrap := ToonSculpt.cached("foxi_shin_bandage_v2", func() -> ArrayMesh:
		return ToonSculpt.helical_wrap(-0.34, 0.0, 0.048, 0.060, 4.0, 0.0040, 8, 3, Vector2(0.96, 1.06), 0.65)
	)
	_add_part(shin, shin_wrap, bandage, "ShinBandage")

	var boot_mesh := FoxiWeapon.merge_cached("foxi_boot_dark_v2", func() -> Array:
		var upper := ToonSculpt.chamfered_block(Vector3(0.110, 0.098, 0.236), 0.026, 0.94, 0.84, 0.94, 0.92)
		var sole := ToonSculpt.chamfered_block(Vector3(0.118, 0.036, 0.248), 0.010, 0.98, 0.92, 0.84, 0.72)
		var collar := ToonSculpt.sculpted_lathe([
			[0.054, 0.062, -0.352, -0.008, 0.86],
			[0.064, 0.072, -0.328, -0.008, 1.04],
			[0.056, 0.064, -0.308, -0.008, 0.90],
		], 8, true, true, 0.0, 2.0, 0.0, 0.50)
		return [
			[upper, FoxiWeapon.xform(Vector3(0.0, -0.388, -0.042))],
			[sole, FoxiWeapon.xform(Vector3(0.0, -0.422, -0.042))],
			[collar, Transform3D.IDENTITY],
		]
	)
	_add_part(shin, boot_mesh, dark_cloth, "ShinBoot")

	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_arm(
	x_offset: float,
	fur_orange: Material,
	bandage: Material,
	is_left: bool
) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftArm" if is_left else "RightArm"
	shoulder.position = Vector3(x_offset, 0.365, 0.0)
	var side := -1.0 if is_left else 1.0

	var upper_arm := ToonSculpt.cached("foxi_upper_arm_v2", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.044, 0.044, -0.27, 0.0, 0.80],
			[0.054, 0.054, -0.14, 0.0, 1.00],
			[0.060, 0.058, -0.04, 0.0, 1.04],
			[0.054, 0.054,  0.00, 0.0, 0.90],
		], 8, true, true, 0.025, 3.0, 0.0, 0.92)
	)
	_add_part(shoulder, upper_arm, fur_orange, "UpperArmOrange")

	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(0.0, -0.27, 0.0)
	shoulder.add_child(forearm)

	var forearm_wrap := FoxiWeapon.merge_cached("foxi_forearm_bandage_v2", func() -> Array:
		var wrap := ToonSculpt.helical_wrap(-0.245, 0.0, 0.042, 0.049, 4.0, 0.0040, 8, 3, Vector2.ONE, 0.68)
		var cuff := ToonSculpt.sculpted_lathe([
			[0.046, 0.046, -0.248, 0.0, 0.86],
			[0.055, 0.055, -0.222, 0.0, 1.06],
			[0.048, 0.048, -0.198, 0.0, 0.90],
		], 8, true, true, 0.0, 2.0, 0.0, 0.52)
		var tail := ToonSculpt.pleated_ribbon(0.036, 0.020, 0.135, 0.010, 1, 0.004, 0.006, 0.0, 0.45)
		return [
			[wrap, Transform3D.IDENTITY],
			[cuff, Transform3D.IDENTITY],
			[tail, FoxiWeapon.xform(Vector3(0.0, -0.218, 0.045), Vector3(58.0, 0.0, 0.0))],
		]
	)
	_add_part(forearm, forearm_wrap, bandage, "ForearmBandage")

	var hand_key := "foxi_hand_l_v2" if is_left else "foxi_hand_r_v2"
	var hand_mesh := FoxiWeapon.merge_cached(hand_key, func() -> Array:
		var palm := ToonSculpt.chamfered_block(Vector3(0.072, 0.084, 0.076), 0.018, 0.96, 0.88, 0.96, 0.82)
		var fingers := ToonSculpt.chamfered_block(Vector3(0.068, 0.044, 0.046), 0.012, 0.92, 0.78, 0.72, 0.50)
		var thumb := ToonSculpt.chamfered_block(Vector3(0.028, 0.046, 0.042), 0.009, 0.94, 0.82, 0.86, 0.45)
		return [
			[palm, FoxiWeapon.xform(Vector3(0.0, -0.278, -0.010))],
			[fingers, FoxiWeapon.xform(Vector3(0.0, -0.312, -0.032), Vector3(-24.0, 0.0, 0.0))],
			[thumb, FoxiWeapon.xform(Vector3(-side * 0.038, -0.270, -0.032), Vector3(16.0, side * 18.0, 0.0))],
		]
	)
	_add_part(forearm, hand_mesh, fur_orange, "HandOrange")

	if is_left:
		_left_forearm = forearm
		_left_chain_anchor = Node3D.new()
		_left_chain_anchor.name = "LeftChainAnchor"
		_left_chain_anchor.position = Vector3(0.0, -0.295, -0.025)
		forearm.add_child(_left_chain_anchor)
	else:
		_right_forearm = forearm
		_right_hand_anchor = Node3D.new()
		_right_hand_anchor.name = "RightHandAnchor"
		_right_hand_anchor.position = Vector3(0.0, -0.295, -0.030)
		forearm.add_child(_right_hand_anchor)
	return shoulder


func _local_to_body_root(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != _body_root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _apply_pose(delta: float) -> void:
	var run_ratio := clampf(_speed / 11.0, 0.0, 1.35)
	var move_blend := clampf(_speed / 2.0, 0.0, 1.0)
	_walk_phase += delta * (7.8 + run_ratio * 7.2)

	var stride := sin(_walk_phase) * move_blend
	var bob := absf(cos(_walk_phase)) * 0.068 * move_blend + sin(_idle_time * 3.6) * 0.014 * (1.0 - move_blend)

	# Grounded agile stance (feet rest right at y = 0.00!).
	if _on_floor:
		_hips.position.y = 0.896 + bob
		_hips.rotation.x = -0.06 - 0.16 * run_ratio
		_hips.rotation.z = stride * 0.06
	else:
		_hips.position.y = 0.96 + sin(_idle_time * 5.0) * 0.02
		_hips.rotation.x = -0.16
		_hips.rotation.z = 0.0

	if _on_floor:
		var idle_weight := 1.0 - move_blend
		_left_leg.rotation = Vector3(stride * 0.92 + 0.12 * idle_weight, 0.0, -0.06 * idle_weight)
		_right_leg.rotation = Vector3(-stride * 0.92 - 0.10 * idle_weight, 0.0, 0.06 * idle_weight)
		_left_shin.rotation.x = -maxf(0.0, -stride) * 1.05 - 0.14 * move_blend - 0.16 * idle_weight
		_right_shin.rotation.x = -maxf(0.0, stride) * 1.05 - 0.14 * move_blend - 0.10 * idle_weight
	else:
		_left_leg.rotation = Vector3(0.68, 0.0, -0.05)
		_left_shin.rotation.x = -1.08
		_right_leg.rotation = Vector3(-0.34, 0.0, 0.05)
		_right_shin.rotation.x = -0.46

	var flinch := (_hit_timer / HIT_FLASH_DURATION) if _hit_timer > 0.0 else 0.0
	var torso_yaw := -stride * 0.22 + 0.10 * (1.0 - move_blend)
	var torso_pitch := _look_pitch * 0.26 + flinch * 0.26
	_head.rotation.x = _look_pitch * 0.56 + flinch * 0.18
	_head.rotation.y = -0.06 * (1.0 - move_blend)

	var l_arm_rot := Vector3(0.54 - stride * 0.68, 0.22, -0.26)
	var r_arm_rot := Vector3(0.40 + stride * 0.68, -0.20, 0.28)
	var l_fore_rot := Vector3(0.86 + maxf(0.0, -stride) * 0.35, 0.0, 0.16)
	var r_fore_rot := Vector3(0.76 + maxf(0.0, stride) * 0.35, 0.0, -0.14)
	var sickle_hand_rot := Vector3(-0.92, -0.18, 0.22)

	var fling_t := 0.0
	var fling_spin := 0.0
	var fling_bite := 0.0

	if _attack_active:
		if not _attack_heavy:
			var side := float(_attack_hand)
			if _attack_time < 0.032:
				var w := ease(_attack_time / 0.032, 0.6)
				torso_yaw += -side * 0.42 * w
				r_arm_rot = Vector3(lerpf(0.40, 1.15, w), lerpf(-0.20, -0.78 * side, w), lerpf(0.28, 0.72 * side, w))
				r_fore_rot = Vector3(lerpf(0.76, 0.48, w), 0.0, -0.20 * side)
				sickle_hand_rot = Vector3(lerpf(-0.92, -1.45, w), -0.35 * side, 0.45 * side)
			elif _attack_time <= QUICK_IMPACT:
				var s := ease((_attack_time - 0.032) / (QUICK_IMPACT - 0.032), 0.35)
				torso_yaw += lerpf(-side * 0.42, side * 0.72, s)
				torso_pitch += -0.16 * s
				r_arm_rot = Vector3(lerpf(1.15, 1.48, s), lerpf(-0.78 * side, 0.82 * side, s), lerpf(0.72 * side, -0.38 * side, s))
				r_fore_rot = Vector3(lerpf(0.48, 0.14, s), 0.0, 0.18 * side)
				sickle_hand_rot = Vector3(lerpf(-1.45, -1.78, s), lerpf(-0.35 * side, 0.55 * side, s), lerpf(0.45 * side, -0.78 * side, s))
			else:
				var r := ease((_attack_time - QUICK_IMPACT) / (QUICK_DURATION - QUICK_IMPACT), 1.75)
				torso_yaw += lerpf(side * 0.72, 0.0, r)
				torso_pitch += lerpf(-0.16, 0.0, r)
				r_arm_rot = Vector3(lerpf(1.48, 0.40, r), lerpf(0.82 * side, -0.20, r), lerpf(-0.38 * side, 0.28, r))
				r_fore_rot = Vector3(lerpf(0.14, 0.76, r), 0.0, lerpf(0.18 * side, -0.14, r))
				sickle_hand_rot = Vector3(lerpf(-1.78, -0.92, r), lerpf(0.55 * side, -0.18, r), lerpf(-0.78 * side, 0.22, r))
				sickle_hand_rot.x -= TAU * smoothstep(0.05, 0.85, r)
		else:
			if _attack_time < 0.16:
				var w := ease(_attack_time / 0.16, 0.58)
				torso_yaw += -0.65 * w
				torso_pitch += 0.22 * w
				r_arm_rot = Vector3(lerpf(0.40, 1.95, w), lerpf(-0.20, -0.52, w), lerpf(0.28, 0.78, w))
				r_fore_rot = Vector3(lerpf(0.76, 0.32, w), 0.0, -0.25)
				l_arm_rot = Vector3(lerpf(0.54, 1.38, w), lerpf(0.22, -0.18, w), lerpf(-0.26, -0.08, w))
				l_fore_rot = Vector3(lerpf(0.86, 0.42, w), 0.0, 0.22)
				sickle_hand_rot = Vector3(lerpf(-0.92, -1.95, w), -0.10, 0.35)
			elif _attack_time <= HEAVY_IMPACT:
				var s := ease((_attack_time - 0.16) / (HEAVY_IMPACT - 0.16), 0.35)
				torso_yaw += lerpf(-0.65, 0.45, s)
				torso_pitch += lerpf(0.22, -0.32, s)
				r_arm_rot = Vector3(lerpf(1.95, 1.52, s), lerpf(-0.52, 0.16, s), lerpf(0.78, 0.08, s))
				r_fore_rot = Vector3(lerpf(0.32, 0.08, s), 0.0, 0.0)
				l_arm_rot = Vector3(1.38, -0.18, -0.08)
				l_fore_rot = Vector3(0.42, 0.0, 0.22)
				fling_t = s
				fling_spin = s * PI * 1.15
			elif _attack_time < 0.44:
				var h := (_attack_time - HEAVY_IMPACT) / 0.18
				torso_yaw += lerpf(0.45, -0.22, h)
				torso_pitch += lerpf(-0.32, 0.24, h)
				r_arm_rot = Vector3(lerpf(1.52, 1.25, h), lerpf(0.16, -0.18, h), 0.12)
				r_fore_rot = Vector3(lerpf(0.08, 0.65, h), 0.0, 0.0)
				l_arm_rot = Vector3(lerpf(1.38, 1.18, h), -0.18, -0.12)
				l_fore_rot = Vector3(lerpf(0.42, 0.85, h), 0.0, 0.25)
				fling_t = 1.0 - h * 0.08
				fling_bite = sin(h * PI)
				fling_spin = PI * 1.15
			elif _attack_time < 0.88:
				var yk := ease((_attack_time - 0.44) / 0.44, 0.65)
				torso_yaw += lerpf(-0.22, 0.08, yk)
				torso_pitch += lerpf(0.24, -0.06, yk)
				r_arm_rot = Vector3(lerpf(1.25, 0.68, yk), lerpf(-0.18, -0.24, yk), lerpf(0.12, 0.34, yk))
				r_fore_rot = Vector3(lerpf(0.65, 0.92, yk), 0.0, -0.16)
				l_arm_rot = Vector3(lerpf(1.18, 0.62, yk), lerpf(-0.18, 0.18, yk), -0.22)
				l_fore_rot = Vector3(lerpf(0.85, 0.90, yk), 0.0, 0.18)
				fling_t = 0.92 * (1.0 - yk)
				fling_spin = PI * 1.15 - yk * TAU * 1.25
			else:
				var rec := ease((_attack_time - 0.88) / (HEAVY_DURATION - 0.88), 1.6)
				torso_yaw += lerpf(0.08, 0.0, rec)
				torso_pitch += lerpf(-0.06, 0.0, rec)
				r_arm_rot = Vector3(lerpf(0.68, 0.40, rec), lerpf(-0.24, -0.20, rec), lerpf(0.34, 0.28, rec))
				r_fore_rot = Vector3(lerpf(0.92, 0.76, rec), 0.0, lerpf(-0.16, -0.14, rec))
				l_arm_rot = Vector3(lerpf(0.62, 0.54, rec), lerpf(0.18, 0.22, rec), lerpf(-0.22, -0.26, rec))
				l_fore_rot = Vector3(lerpf(0.90, 0.86, rec), 0.0, lerpf(0.18, 0.16, rec))

	_torso.rotation = Vector3(torso_pitch, torso_yaw, 0.0)
	_left_arm.rotation = l_arm_rot
	_right_arm.rotation = r_arm_rot
	_left_forearm.rotation = l_fore_rot
	_right_forearm.rotation = r_fore_rot
	_apply_gesture(_torso, [_left_arm, _right_arm], [_left_forearm, _right_forearm], [_left_leg, _right_leg])

	# --- SHORT VIOLET CAPE FLUTTER (negative X lifts +Z cape panel UP and OUT so dark lining shows!) ---
	var wind_speed := 4.0 + run_ratio * 9.5
	var cape_lift := lerpf(-0.06, -0.58, clampf(run_ratio, 0.0, 1.0)) + (-0.28 if not _on_floor else 0.0)
	_cape_pivot.rotation.x = cape_lift + sin(_idle_time * wind_speed) * (0.06 + 0.10 * run_ratio)
	_cape_pivot.rotation.y = cos(_idle_time * (wind_speed * 0.7)) * (0.06 + 0.08 * run_ratio) - torso_yaw * 0.22

	# --- HUGE FLUFFY TAIL SPRINGY FOLLOW-THROUGH ---
	# Note: in Godot +X rotation pitches +Z DOWN, -X rotation pitches +Z UP.
	var dt := clampf(delta, 0.0, 0.05)
	if dt > 0.0001:
		var yaw_delta := torso_yaw - _prev_torso_yaw
		var y_delta := _hips.position.y - _prev_hips_y
		var target_yaw := 0.44 * (1.0 - move_blend) + sin(_idle_time * (2.6 + run_ratio * 4.5)) * (0.16 + 0.20 * run_ratio)
		var target_pitch := lerpf(-0.06, 0.26, clampf(run_ratio, 0.0, 1.0)) + (0.20 if not _on_floor else 0.0)
		_tail_yaw_vel -= yaw_delta * 14.0
		_tail_pitch_vel += y_delta * 20.0
		_tail_yaw_vel += ((target_yaw - _tail_yaw) * 42.0 - _tail_yaw_vel * 5.8) * dt
		_tail_pitch_vel += ((target_pitch - _tail_pitch) * 46.0 - _tail_pitch_vel * 6.0) * dt
		_tail_yaw = clampf(_tail_yaw + _tail_yaw_vel * dt, -0.85, 0.85)
		_tail_pitch = clampf(_tail_pitch + _tail_pitch_vel * dt, -0.35, 0.55)
	else:
		_tail_yaw = 0.44
		_tail_pitch = -0.06
	_prev_torso_yaw = torso_yaw
	_prev_hips_y = _hips.position.y

	for i in _tail_segs.size():
		var seg := _tail_segs[i]
		var lag := float(i) * 0.72
		var sway_y := sin(_idle_time * (3.1 + run_ratio * 5.2) - lag) * (0.08 + 0.12 * run_ratio)
		var sway_x := cos(_idle_time * (2.7 + run_ratio * 4.4) - lag) * (0.04 + 0.06 * run_ratio)
		if i == 0:
			seg.rotation = Vector3(_tail_pitch + sway_x, _tail_yaw + sway_y, -_tail_yaw * 0.16)
		elif i == 1:
			seg.rotation = Vector3(_tail_pitch * 0.28 + sway_x, _tail_yaw * 0.40 + sway_y, 0.0)
		else:
			seg.rotation = Vector3(-0.08 + _tail_pitch * 0.20 + sway_x * 1.1, _tail_yaw * 0.34 + sway_y * 1.2, 0.0)

	# --- LEFT WEIGHT SWAY & KUSARIGAMA SICKLE + CHAIN ---
	_weight_pivot.rotation = Vector3(
		0.18 + sin(_idle_time * 3.8 + _walk_phase) * (0.10 + 0.24 * run_ratio),
		0.0,
		cos(_idle_time * 3.2) * (0.08 + 0.16 * run_ratio)
	)

	var right_xf := _local_to_body_root(_right_hand_anchor)
	var left_xf := _local_to_body_root(_left_chain_anchor)
	_sickle_turn = sickle_hand_rot
	var held_sickle_xf := Transform3D(right_xf.basis * Basis.from_euler(sickle_hand_rot), right_xf.origin)

	if fling_t > 0.001:
		var aim_dir := Vector3(0.0, sin(_look_pitch), -cos(_look_pitch)).normalized()
		var target_pos := right_xf.origin + aim_dir * (HEAVY_REACH * fling_t)
		# Angle sickle forward so the curved blade visibly hooks/bites forward along -Z!
		var bite_pitch := -1.35 + fling_bite * 0.55 + fling_spin
		var flung_basis := Basis.from_euler(Vector3(bite_pitch, 0.0, 0.18))
		_sickle_root.transform = Transform3D(flung_basis, target_pos)
	else:
		_sickle_root.transform = held_sickle_xf

	# On its chain in the world, see FoxiKit.
	_sickle_root.visible = _hook_state == 0 or _attack_active or _gesture_hold >= 0.0
	var pommel_pos := _sickle_root.transform * _sickle_pommel.position
	if not _sickle_root.visible:
		FoxiWeapon.update_chain(_chain_mmi, right_xf.origin, right_xf.origin, Vector3.ZERO, 0.0, 0.05)
	elif fling_t > 0.02:
		var sag := Vector3(0.0, -0.05 * (1.0 - fling_t), 0.0)
		FoxiWeapon.update_chain(_chain_mmi, right_xf.origin, pommel_pos, sag, 1.0, 0.060)
	else:
		var sag_y := -0.26 - 0.04 * sin(_idle_time * 3.4)
		var sag_z := 0.08 + 0.12 * run_ratio
		FoxiWeapon.update_chain(_chain_mmi, left_xf.origin, pommel_pos, Vector3(0.0, sag_y, sag_z), 0.92, 0.048)


## 0 while the sickle is in the hand, more while it flies on its chain, see FoxiKit.
func set_hook(state: int) -> void:
	_hook_state = state


func weapon_nodes() -> Array[Node3D]:
	return [_sickle_root]


func light_color() -> Color:
	return Color(0.80, 0.50, 1.0)


func _skin_key() -> String:
	return "foxi"


func _skin_keeps() -> Array[Node3D]:
	return [_sickle_root, _weight_pivot]


func skin_stand() -> float:
	return 0.90


func tail_bends(count: int) -> Array[Basis]:
	var bends: Array[Basis] = []
	for i in count:
		bends.append(_share_bend(_tail_segs[mini(i * 3 / count, 2)].rotation, ceili(count / 3.0)))
	return bends


func held_axis(side: int) -> Vector3:
	return _hilt(_right_arm, _right_forearm, Basis.from_euler(_sickle_turn)) if side == 1 else Vector3.ZERO


func hilt_offset(side: int) -> Vector3:
	return Vector3(0.0, -0.01, -0.03) if side == 1 else Vector3.ZERO
