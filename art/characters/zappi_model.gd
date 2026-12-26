extends "res://art/characters/morvi_model.gd"
## Zappi: a blue alley cat in a yellow rain jacket with goggles, whiskers like lightning and a power plug
## at the end of his tail. Skeleton and motion come from Morvi.

var _fur: Material
var _pale: Material
var _sole: Material
var _jacket: Material
var _rubber: Material
var _copper: Material
var _pink: Material
var _glow: Material
var _core: Material
var _steel: Material

var _weapon: Node3D
var _arc: SparkLines

var _tail: Node3D
var _tail_tip: Node3D


func _get_confetti_colors() -> PackedColorArray:
	return PackedColorArray([ZappiWeapon.FUR, ZappiWeapon.JACKET, ZappiWeapon.BLADE, ZappiWeapon.PALE])


func set_crow(_on: bool) -> void:
	pass


func _build_character(root: Node3D) -> void:
	_fur = _register_material(ZappiWeapon.fur())
	_pale = _register_material(ZappiWeapon.pale())
	_sole = _register_material(ZappiWeapon.sole())
	_jacket = _register_material(ZappiWeapon.jacket())
	_rubber = _register_material(ZappiWeapon.rubber())
	_copper = _register_material(ZappiWeapon.copper())
	_pink = _register_material(ZappiWeapon.pink())
	_glow = _register_material(ZappiWeapon.glow())
	_core = _register_material(ZappiWeapon.core())
	_steel = _register_material(ZappiWeapon.steel())

	_hips = _node(root, "Hips", Vector3(0.0, 0.918, 0.0))
	_add_part(_hips, ToonSculpt.cached("zappi_hips", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.118, 0.100, -0.095, 0.0, 0.80], [0.148, 0.122, 0.0, 0.0, 0.98], [0.140, 0.114, 0.09, 0.0, 0.94],
		], 12)), _rubber, "Trousers")
	_add_part(_hips, ToonSculpt.cached("zappi_belt", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.148, 0.122, 0.040, 0.0, 0.86], [0.160, 0.133, 0.052, 0.0, 1.08], [0.160, 0.133, 0.078, 0.0, 1.08], [0.148, 0.122, 0.090, 0.0, 0.86],
		], 14)), _copper, "Belt")
	_add_part(_hips, SparkFx.sign_mesh(), _core, "Buckle", Vector3(0.0, 0.065, -0.142)).scale = Vector3(0.11, 0.11, 0.12)
	_build_tail()
	_left_leg = _build_cat_leg(-0.094, true)
	_right_leg = _build_cat_leg(0.094, false)
	_torso = _node(_hips, "Torso", Vector3(0.0, 0.07, 0.0))
	_build_jacket()
	_build_cat_head()
	_left_arm = _build_cat_arm(-0.200, true)
	_right_arm = _build_cat_arm(0.200, false)


func _node(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _build_tail() -> void:
	_tail = _node(_hips, "Tail", Vector3(0.0, 0.02, 0.105))
	_add_part(_tail, ToonSculpt.cached("zappi_tail", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.02, 0.12), Vector3(0.0, 0.05, 0.25), Vector3(0.0, 0.20, 0.32)]),
			PackedFloat32Array([0.034, 0.038, 0.038, 0.034]), PackedFloat32Array([0.8, 0.94, 1.0, 1.04]), 10)), _fur, "TailBase")
	_tail_tip = _node(_tail, "TailTip", Vector3(0.0, 0.20, 0.32))
	_add_part(_tail_tip, ToonSculpt.cached("zappi_tail_tip", func() -> ArrayMesh:
		return ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, -0.01, -0.004), Vector3(0.0, 0.12, 0.02), Vector3(0.0, 0.25, -0.01), Vector3(0.0, 0.34, -0.09)]),
			PackedFloat32Array([0.035, 0.032, 0.028, 0.024]), PackedFloat32Array([1.04, 1.0, 1.0, 1.06]), 10)), _fur, "TailEnd")
	var plug := MorviWeapon.xf(Vector3(0.0, 0.352, -0.104), Vector3(-42.0, 0.0, 0.0))
	_add_part(_tail_tip, MorviWeapon.merge_cached("zappi_plug", func() -> Array:
		return [[ToonSculpt.sculpted_lathe([
			[0.028, 0.026, -0.030, 0.0, 0.8], [0.050, 0.036, 0.0, 0.0, 0.96], [0.054, 0.038, 0.055, 0.0, 1.06], [0.046, 0.032, 0.070, 0.0, 1.1],
		], 12), plug]]), _rubber, "Plug")
	_add_part(_tail_tip, MorviWeapon.merge_cached("zappi_pins", func() -> Array:
		var pin := ToonSculpt.chamfered_block(Vector3(0.014, 0.066, 0.018), 0.004)
		return [[pin, plug * Transform3D(Basis.IDENTITY, Vector3(-0.024, 0.100, 0.0))], [pin, plug * Transform3D(Basis.IDENTITY, Vector3(0.024, 0.100, 0.0))]]),
		_copper, "Pins")


func _build_jacket() -> void:
	_add_part(_torso, MorviWeapon.merge_cached("zappi_jacket", func() -> Array:
		var body := ToonSculpt.sculpted_lathe([
			[0.150, 0.124, -0.015, 0.0, 0.78], [0.170, 0.142, 0.03, 0.0, 1.02], [0.160, 0.132, 0.13, 0.0, 0.96], [0.194, 0.142, 0.29, -0.004, 1.05],
			[0.184, 0.130, 0.39, 0.0, 1.0], [0.100, 0.092, 0.455, 0.0, 0.86],
		], 16)
		# The hood lies folded on the back.
		var hood := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(-0.150, 0.415, -0.055), Vector3(-0.140, 0.425, 0.075), Vector3(0.0, 0.400, 0.165), Vector3(0.140, 0.425, 0.075),
					Vector3(0.150, 0.415, -0.055)]),
			PackedFloat32Array([0.034, 0.058, 0.074, 0.058, 0.034]), PackedFloat32Array([0.94, 1.02, 1.05, 1.02, 0.94]), 10)
		return [[body, Transform3D.IDENTITY], [hood, Transform3D.IDENTITY]]), _jacket, "Jacket")
	_add_part(_torso, MorviWeapon.merge_cached("zappi_chest", func() -> Array:
		return [[ToonSculpt.chamfered_block(Vector3(0.092, 0.230, 0.030), 0.012, 0.9, 0.9, 0.98, 0.7), MorviWeapon.xf(Vector3(0.0, 0.335, -0.116), Vector3(-9.0, 0.0, 0.0))]]),
		_pale, "Chest")
	_add_part(_torso, MorviWeapon.merge_cached("zappi_zip", func() -> Array:
		var strip := ToonSculpt.chamfered_block(Vector3(0.020, 0.200, 0.014), 0.004)
		var band := ToonSculpt.sculpted_lathe([[0.168, 0.138, 0.150, 0.0, 0.9], [0.176, 0.144, 0.158, 0.0, 1.1], [0.182, 0.146, 0.196, 0.0, 1.1], [0.178, 0.138, 0.204, 0.0, 0.9]], 16)
		return [[strip, MorviWeapon.xf(Vector3(0.0, 0.105, -0.145), Vector3(3.0, 0.0, 0.0))], [band, Transform3D.IDENTITY]]), _rubber, "Zip")
	_add_part(_torso, SparkFx.sign_mesh(), _rubber, "BackSign", Vector3(0.0, 0.285, 0.142), Vector3(-4.0, 180.0, 0.0)).scale = Vector3(0.22, 0.20, 0.16)
	# Drawstrings of the hood, which swing like Morvi's cloak.
	_cloak_left = _node(_torso, "StringLeft", Vector3(-0.060, 0.400, -0.128))
	_cloak_right = _node(_torso, "StringRight", Vector3(0.060, 0.400, -0.128))
	for pivot: Node3D in [_cloak_left, _cloak_right]:
		_add_part(pivot, ToonSculpt.cached("zappi_string", func() -> ArrayMesh:
			return ToonSculpt.curved_tube_shaded(
				PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.07, -0.022), Vector3(0.0, -0.15, -0.024)]),
				PackedFloat32Array([0.008, 0.008, 0.013]), PackedFloat32Array([0.9, 1.0, 1.1]), 7)), _rubber, "String")


func _build_cat_head() -> void:
	_head = _node(_torso, "Head", Vector3(0.0, 0.455, 0.0))
	_add_part(_head, MorviWeapon.merge_cached("zappi_fur_head", func() -> Array:
		var skull := ToonSculpt.sculpted_lathe([
			[0.050, 0.052, -0.020, -0.004, 0.78], [0.120, 0.112, 0.030, -0.008, 0.92], [0.176, 0.150, 0.105, -0.006, 1.0],
			[0.182, 0.156, 0.180, 0.0, 1.05], [0.152, 0.138, 0.265, 0.004, 1.06], [0.080, 0.076, 0.318, 0.006, 1.04],
		], 18)
		var neck := ToonSculpt.sculpted_lathe([[0.058, 0.058, -0.07, 0.0, 0.76], [0.054, 0.054, 0.04, 0.0, 0.86]], 8)
		var tuft := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3.ZERO, Vector3(0.055, -0.006, 0.0), Vector3(0.105, -0.034, 0.012)]),
			PackedFloat32Array([0.046, 0.032, 0.002]), PackedFloat32Array([0.95, 1.0, 1.1]), 8, Vector2(1.0, 0.6))
		var parts: Array = [[skull, Transform3D.IDENTITY], [neck, Transform3D.IDENTITY]]
		for side: float in [-1.0, 1.0]:
			parts.append([_ear(side, 1.0), Transform3D.IDENTITY])
			for i in 2:
				parts.append([tuft, MorviWeapon.xf(Vector3(side * 0.142, 0.110 - i * 0.050, -0.010), Vector3(0.0, 0.0 if side > 0.0 else 180.0, -14.0 - i * 16.0))])
		return parts), _fur, "Fur")
	_add_part(_head, MorviWeapon.merge_cached("zappi_pale_head", func() -> Array:
		var puff := ToonSculpt.sculpted_lathe([[0.022, 0.024, -0.042, 0.0, 0.86], [0.056, 0.050, -0.014, 0.0, 1.0], [0.054, 0.050, 0.018, 0.0, 1.06], [0.020, 0.022, 0.044, 0.0, 1.05]], 12)
		var fang := ToonSculpt.curved_tube_shaded(PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.020, -0.004), Vector3(0.0, -0.042, 0.0)]),
				PackedFloat32Array([0.011, 0.009, 0.001]), PackedFloat32Array([0.95, 1.0, 1.1]), 6)
		return [[puff, MorviWeapon.xf(Vector3(-0.040, 0.088, -0.142))], [puff, MorviWeapon.xf(Vector3(0.040, 0.088, -0.142))],
			[puff, MorviWeapon.xf(Vector3(0.0, 0.050, -0.122), Vector3.ZERO, Vector3(0.9, 0.8, 0.8))],
			[fang, MorviWeapon.xf(Vector3(0.050, 0.056, -0.172))]]), _pale, "Muzzle")
	_add_part(_head, MorviWeapon.merge_cached("zappi_pink_head", func() -> Array:
		var nose := ToonSculpt.chamfered_block(Vector3(0.046, 0.030, 0.028), 0.011, 0.9, 0.7, 1.05, 0.5)
		return [[nose, MorviWeapon.xf(Vector3(0.0, 0.122, -0.186))], [_ear(-1.0, 0.62), MorviWeapon.xf(Vector3(-0.044, 0.110, -0.030))],
			[_ear(1.0, 0.62), MorviWeapon.xf(Vector3(0.044, 0.110, -0.030))]]), _pink, "Nose")
	_add_part(_head, MorviWeapon.merge_cached("zappi_eyes", func() -> Array:
		var eye := ToonSculpt.sculpted_lathe([[0.020, 0.024, -0.016, 0.0, 0.9], [0.044, 0.052, 0.0, 0.0, 1.0], [0.020, 0.024, 0.016, 0.0, 1.1]], 14)
		return [[eye, MorviWeapon.xf(Vector3(-0.072, 0.176, -0.142), Vector3(-90.0, 22.0, 0.0))],
			[eye, MorviWeapon.xf(Vector3(0.072, 0.176, -0.142), Vector3(-90.0, -22.0, 0.0))]]), _core, "Eyes")
	_add_part(_head, MorviWeapon.merge_cached("zappi_dark_head", func() -> Array:
		var pupil := ToonSculpt.chamfered_block(Vector3(0.018, 0.070, 0.012), 0.005, 1.0, 1.0, 1.0, 0.3)
		var strap := ToonSculpt.sculpted_lathe([[0.166, 0.150, 0.234, 0.004, 0.9], [0.173, 0.157, 0.242, 0.004, 1.05], [0.163, 0.149, 0.274, 0.004, 1.05], [0.152, 0.140, 0.280, 0.004, 0.9]], 18)
		var brow := ToonSculpt.chamfered_block(Vector3(0.078, 0.018, 0.022), 0.006, 1.0, 1.0, 1.0, 0.4)
		return [[pupil, MorviWeapon.xf(Vector3(-0.074, 0.174, -0.160), Vector3(0.0, 22.0, 0.0))], [pupil, MorviWeapon.xf(Vector3(0.074, 0.174, -0.160), Vector3(0.0, -22.0, 0.0))],
			[strap, Transform3D.IDENTITY],
			[brow, MorviWeapon.xf(Vector3(-0.074, 0.226, -0.142), Vector3(0.0, 22.0, -16.0))], [brow, MorviWeapon.xf(Vector3(0.074, 0.226, -0.142), Vector3(0.0, -22.0, 6.0))]]),
		_rubber, "Dark")
	# Goggles pushed up on the forehead.
	_add_part(_head, MorviWeapon.merge_cached("zappi_goggle_rims", func() -> Array:
		var rim := ToonSculpt.sculpted_lathe([[0.046, 0.046, -0.014, 0.0, 0.85], [0.060, 0.060, 0.0, 0.0, 1.0], [0.058, 0.058, 0.022, 0.0, 1.1], [0.046, 0.046, 0.026, 0.0, 0.9]], 16)
		return [[rim, _goggle(-1.0)], [rim, _goggle(1.0)]]), _copper, "Rims")
	_add_part(_head, MorviWeapon.merge_cached("zappi_lenses", func() -> Array:
		var lens := ToonSculpt.sculpted_lathe([[0.046, 0.046, 0.020, 0.0, 0.9], [0.038, 0.038, 0.034, 0.0, 1.0], [0.012, 0.012, 0.040, 0.0, 1.1]], 16)
		return [[lens, _goggle(-1.0)], [lens, _goggle(1.0)]]), _glow, "Lenses")
	# Static hair between the ears and whiskers, all of them small bolts.
	_add_part(_head, MorviWeapon.merge_cached("zappi_bolts", func() -> Array:
		var parts: Array = []
		for i in 3:
			parts.append([SparkFx.sign_mesh(), MorviWeapon.xf(Vector3((i - 1) * 0.045, 0.385 - absf(i - 1.0) * 0.022, 0.012 + i * 0.012), Vector3(8.0, 0.0, -(i - 1) * 24.0),
					Vector3(0.17, 0.23 if i == 1 else 0.18, 0.34))])
		for side: float in [-1.0, 1.0]:
			for i in 2:
				parts.append([SparkFx.sign_mesh(), MorviWeapon.xf(Vector3(side * 0.172, 0.100 - i * 0.034, -0.120), Vector3(0.0, side * 24.0, side * (82.0 + i * 18.0)),
						Vector3(0.055, 0.17, 0.12))])
		return parts), _glow, "Bolts")


static func _goggle(side: float) -> Transform3D:
	return MorviWeapon.xf(Vector3(side * 0.066, 0.272, -0.132), Vector3(-66.0, -side * 20.0, 0.0))


static func _ear(side: float, size: float) -> ArrayMesh:
	return ToonSculpt.curved_tube_shaded(
		PackedVector3Array([Vector3(side * 0.104, 0.250, 0.006) * size, Vector3(side * 0.136, 0.330, 0.004) * size, Vector3(side * 0.166, 0.412, 0.0) * size,
				Vector3(side * 0.186, 0.490, 0.004) * size]),
		PackedFloat32Array([0.074 * size, 0.062 * size, 0.034 * size, 0.003]), PackedFloat32Array([0.9, 1.0, 1.06, 1.12]), 10, Vector2(1.0, 0.55))


func _build_cat_leg(x: float, is_left: bool) -> Node3D:
	var hip := _node(_hips, "LeftLeg" if is_left else "RightLeg", Vector3(x, -0.02, 0.0))
	_add_part(hip, ToonSculpt.cached("zappi_thigh", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.056, 0.058, -0.43, 0.0, 0.80], [0.070, 0.074, -0.24, -0.004, 0.98], [0.082, 0.086, -0.08, 0.0, 1.04], [0.076, 0.078, 0.0, 0.0, 0.92],
		], 10)), _rubber, "Thigh")
	var shin := _node(hip, "Shin", Vector3(0.0, -0.42, 0.0))
	_add_part(shin, ToonSculpt.cached("zappi_shin", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([[0.046, 0.048, -0.26, 0.0, 0.84], [0.056, 0.060, -0.10, 0.004, 1.0], [0.054, 0.056, 0.0, 0.0, 0.92]], 10)), _rubber, "Shin")
	_add_part(shin, MorviWeapon.merge_cached("zappi_boot", func() -> Array:
		# Rubber boots, too big for him.
		var shaft := ToonSculpt.sculpted_lathe([[0.066, 0.070, -0.400, 0.0, 0.84], [0.068, 0.072, -0.300, 0.0, 0.98], [0.080, 0.084, -0.190, 0.0, 1.08], [0.066, 0.070, -0.176, 0.0, 0.8]], 12)
		var foot := ToonSculpt.curved_tube_shaded(
			PackedVector3Array([Vector3(0.0, -0.396, 0.066), Vector3(0.0, -0.396, -0.05), Vector3(0.0, -0.402, -0.150), Vector3(0.0, -0.404, -0.200)]),
			PackedFloat32Array([0.054, 0.072, 0.070, 0.040]), PackedFloat32Array([0.86, 1.0, 1.08, 1.1]), 10, Vector2(1.0, 0.80))
		return [[shaft, Transform3D.IDENTITY], [foot, Transform3D.IDENTITY]]), _jacket, "Boot")
	_add_part(shin, MorviWeapon.merge_cached("zappi_sole", func() -> Array:
		return [[ToonSculpt.chamfered_block(Vector3(0.134, 0.034, 0.310), 0.014, 0.9, 0.86, 1.0, 0.7), MorviWeapon.xf(Vector3(0.0, -0.452, -0.070))]]), _sole, "Sole")
	if is_left:
		_left_shin = shin
	else:
		_right_shin = shin
	return hip


func _build_cat_arm(x: float, is_left: bool) -> Node3D:
	var side := -1.0 if is_left else 1.0
	var arm := _node(_torso, "LeftArm" if is_left else "RightArm", Vector3(x, 0.375, 0.0))
	_add_part(arm, ToonSculpt.cached("zappi_upper_arm", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.050, 0.050, -0.28, 0.0, 0.82], [0.060, 0.060, -0.14, 0.0, 1.0], [0.070, 0.070, -0.03, 0.0, 1.06], [0.054, 0.054, 0.025, 0.0, 0.92],
		], 10)), _jacket, "UpperArm")
	var forearm := _node(arm, "Forearm", Vector3(0.0, -0.27, 0.0))
	_add_part(forearm, ToonSculpt.cached("zappi_sleeve", func() -> ArrayMesh:
		return ToonSculpt.sculpted_lathe([
			[0.054, 0.054, -0.170, 0.0, 0.84], [0.066, 0.066, -0.145, 0.0, 1.06], [0.056, 0.056, -0.08, 0.0, 0.96], [0.050, 0.050, 0.0, 0.0, 0.92],
		], 10)), _jacket, "Sleeve")
	_add_part(forearm, MorviWeapon.merge_cached("zappi_glove_%d" % side, func() -> Array:
		var wrist := ToonSculpt.sculpted_lathe([[0.044, 0.044, -0.236, 0.0, 0.9], [0.052, 0.052, -0.200, 0.0, 1.04], [0.046, 0.046, -0.160, 0.0, 0.9]], 10)
		var palm := ToonSculpt.chamfered_block(Vector3(0.076, 0.082, 0.056), 0.018, 0.9, 1.0, 1.0, 0.8)
		return [[wrist, Transform3D.IDENTITY], [palm, MorviWeapon.xf(Vector3(0.0, -0.272, -0.010))]]), _rubber, "Glove")
	_add_part(forearm, MorviWeapon.merge_cached("zappi_fingers_%d" % side, func() -> Array:
		var finger := ToonSculpt.chamfered_block(Vector3(0.020, 0.040, 0.066), 0.008, 0.9, 0.9, 1.0, 0.6)
		var parts: Array = [[finger, MorviWeapon.xf(Vector3(-side * 0.044, -0.268, -0.034), Vector3(16.0, side * 18.0, 0.0))]]
		for i in 4:
			parts.append([finger, MorviWeapon.xf(Vector3((i - 1.5) * 0.020, -0.312, -0.036), Vector3(-18.0, 0.0, 0.0))])
		return parts), _fur, "Fingers")
	if not is_left:
		_weapon = _node(forearm, "Plug", Vector3(0.0, -0.290, -0.046))
		_weapon.rotation_degrees.x = -104.0
		var kinds := {"steel": _steel, "glow": _glow, "rubber": _rubber, "jacket": _jacket, "copper": _copper}
		for part: Array in ZappiWeapon.plug_parts():
			_add_part(_weapon, part[0], kinds[part[1]], "Plug")
		_arc = SparkLines.add_to(_weapon, 0.05)
	if is_left:
		_left_forearm = forearm
	else:
		_right_forearm = forearm
	return arm


func _apply_human_pose(delta: float) -> void:
	super(delta)
	_arc.lines = ZappiWeapon.climbing_arc(Transform3D.IDENTITY, _idle_time, 0.022)
	var run := clampf(_speed / 12.0, 0.0, 1.0)
	# The tail stands up at rest, streams behind in a run and whips on a blow.
	var whip := sin(PI * clampf(_attack_time / _attack_duration, 0.0, 1.0)) if _attack_active else 0.0
	_tail.rotation = Vector3(0.10 + 0.55 * run + (0.35 if not _on_floor else 0.0), sin(_idle_time * (2.1 + 5.0 * run)) * (0.28 + 0.12 * run) + whip * 0.8 - _chest_turn() * 0.4, 0.0)
	_tail_tip.rotation = Vector3(0.45 * run, 0.0, sin(_idle_time * (2.1 + 5.0 * run) - 0.9) * 0.38 + whip * 0.5)
	if _gesture == &"ride":
		var weight := smoothstep(0.0, 0.08, _gesture_time) * (1.0 - smoothstep(_gesture_length - 0.12, _gesture_length, _gesture_time))
		_tail.rotation = _tail.rotation.lerp(Vector3(1.1, sin(_idle_time * 24.0) * 0.25, 0.0), weight)


## A cat in rubber boots: knees soft, weight on the front paw, the plug held back like a fencer's point.
func _make_moves() -> void:
	_heft = 50.0
	_pace = 3.6
	_life = 1.4
	_armed[0] = false
	_right_weapon = _weapon
	_palm = Vector3(0.0, -0.005, -0.046)
	_whole.append_array([&"spark", &"thunder", &"bounce", &"ride"])
	var s := change(rest(), {
		HIPS: Vector3(0.0, -0.15, 0.0), HIPS_TURN: Vector3(-0.16, -0.40, 0.0), TORSO: Vector3(-0.18, 0.20, 0.0), HEAD: Vector3(0.28, 0.20, 0.08),
		R: Vector3(0.32, 0.04, -0.20), R_BLADE: Vector3(-0.16, 0.44, -0.88), R_EDGE: Vector3(-1.0, 0.0, 0.0), L: Vector3(-0.24, 0.28, -0.40), L_EDGE: Vector3(0.2, -0.6, -0.8), L_ELBOW: Vector3(-1.0, -0.3, 0.1),
		FOOT_L: Vector3(-0.13, 0.0, -0.24), FOOT_R: Vector3(0.17, 0.0, 0.22), MISC: Vector3(0.0, 0.0, -0.35),
	})
	_stance = s
	_run = change(rest(), {
		HIPS: Vector3(0.0, -0.12, 0.0), HIPS_TURN: Vector3(-0.34, 0.0, 0.0), TORSO: Vector3(-0.36, 0.0, 0.0), HEAD: Vector3(0.62, 0.0, 0.0), R: Vector3(0.32, 0.06, -0.06), R_BLADE: Vector3(0.20, 0.10, -0.96), R_EDGE: Vector3(-1.0, 0.0, 0.0), L: Vector3(-0.30, 0.10, -0.10), L_EDGE: Vector3(1.0, 0.0, 0.0), R_ELBOW: Vector3(0.5, 0.0, 0.9), L_ELBOW: Vector3(-0.5, 0.0, 0.9),
	})
	_arm_swing = 1.2
	_air = change(s, {
		HIPS: Vector3(0.0, 0.0, 0.0), HIPS_TURN: Vector3(-0.30, 0.0, 0.0), TORSO: Vector3(-0.20, 0.0, 0.0), HEAD: Vector3(0.44, 0.0, 0.0), R: Vector3(0.46, 0.44, -0.12), R_BLADE: Vector3(0.40, 0.80, -0.40), L: Vector3(-0.44, 0.52, -0.22), L_EDGE: Vector3(0.0, -0.8, -0.6),
		FOOT_L: Vector3(-0.14, 0.50, -0.26), FOOT_R: Vector3(0.14, 0.40, 0.16), MISC: Vector3(0.0, -0.2, -0.9),
	})
	# Two swipes with the live end, from the shoulder and back out of the turn.
	var step := change(s, {HIPS: Vector3(0.0, -0.21, -0.16), FOOT_R: Vector3(0.14, 0.0, -0.48), FOOT_L: Vector3(-0.15, 0.0, 0.28), L: Vector3(-0.44, 0.36, 0.0), MISC: Vector3(0.0, -0.8, 0.0)})
	_moves[&"right"] = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS_TURN: Vector3(-0.10, -0.54, 0.0), TORSO: Vector3(-0.06, -0.48, 0.0), HEAD: Vector3(0.18, 0.90, 0.0), R: Vector3(0.44, 0.44, 0.04), R_BLADE: Vector3(0.46, 0.74, 0.48), R_EDGE: Vector3(0.4, 0.2, -0.9)}), SETTLE],
		[QUICK_IMPACT, change(step, {HIPS_TURN: Vector3(-0.20, 0.14, 0.0), TORSO: Vector3(-0.26, 0.24, 0.0), HEAD: Vector3(0.42, -0.30, 0.0), R: Vector3(0.10, 0.28, -0.53), R_BLADE: Vector3(0.05, 0.16, -0.98), R_EDGE: Vector3(-0.8, -0.6, 0.0)}), EVEN],
		[0.125, change(step, {HIPS_TURN: Vector3(-0.20, 0.42, 0.0), TORSO: Vector3(-0.32, 0.66, 0.10), HEAD: Vector3(0.46, -0.84, 0.0), R: Vector3(-0.26, 0.08, -0.34), R_BLADE: Vector3(-0.90, -0.26, -0.30), R_EDGE: Vector3(-0.2, -0.4, 0.9)}), EVEN],
		[0.185, change(step, {HIPS_TURN: Vector3(-0.20, 0.46, 0.0), TORSO: Vector3(-0.32, 0.76, 0.12), HEAD: Vector3(0.46, -0.90, 0.0), R: Vector3(-0.28, 0.06, -0.24), R_BLADE: Vector3(-0.90, -0.30, 0.26), R_EDGE: Vector3(0.2, -0.4, 0.9)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	var rise := change(s, {HIPS: Vector3(0.0, -0.12, -0.12), FOOT_L: Vector3(-0.13, 0.0, -0.46), FOOT_R: Vector3(0.17, 0.0, 0.26), L: Vector3(-0.30, 0.04, 0.08)})
	_moves[&"left"] = [
		[0.0, null, SMOOTH],
		[0.03, change(s, {HIPS: Vector3(0.0, -0.26, 0.02), HIPS_TURN: Vector3(-0.20, 0.16, 0.0), TORSO: Vector3(-0.36, 0.60, 0.0), HEAD: Vector3(0.46, -0.60, 0.0), R: Vector3(-0.22, -0.06, -0.28), R_BLADE: Vector3(-0.86, -0.30, 0.30), R_EDGE: Vector3(-0.2, 0.7, -0.6)}), SETTLE],
		[QUICK_IMPACT, change(rise, {HIPS_TURN: Vector3(-0.14, -0.16, 0.0), TORSO: Vector3(-0.12, -0.04, 0.0), HEAD: Vector3(0.24, 0.20, 0.0), R: Vector3(0.14, 0.28, -0.53), R_BLADE: Vector3(-0.16, 0.30, -0.94), R_EDGE: Vector3(0.6, 0.8, 0.0)}), EVEN],
		[0.125, change(rise, {HIPS: Vector3(0.0, -0.03, -0.10), HIPS_TURN: Vector3(-0.04, -0.48, 0.0), TORSO: Vector3(0.12, -0.50, -0.10), HEAD: Vector3(0.02, 0.80, 0.0), R: Vector3(0.50, 0.62, -0.10), R_BLADE: Vector3(0.72, 0.68, -0.10), R_EDGE: Vector3(0.1, 0.2, 1.0), MISC: Vector3(0.0, -0.4, -0.8)}), EVEN],
		[0.185, change(rise, {HIPS: Vector3(0.0, -0.04, -0.08), HIPS_TURN: Vector3(-0.04, -0.54, 0.0), TORSO: Vector3(0.14, -0.58, -0.10), HEAD: Vector3(0.0, 0.90, 0.0), R: Vector3(0.48, 0.66, 0.02), R_BLADE: Vector3(0.54, 0.70, 0.46), R_EDGE: Vector3(-0.4, 0.2, 0.9), MISC: Vector3(0.0, -0.3, -0.7)}), SETTLE],
		[QUICK_DURATION, null, SMOOTH],
	]
	# Fencer's lunge: coiled over the back leg, then one straight line from the heel to the prongs.
	var coil := change(s, {HIPS: Vector3(0.0, -0.26, 0.16), HIPS_TURN: Vector3(-0.10, -0.74, 0.0), TORSO: Vector3(-0.20, -0.34, 0.0), HEAD: Vector3(0.26, 0.96, 0.0), R: Vector3(0.40, 0.08, 0.16), R_BLADE: Vector3(-0.50, 0.10, -0.86), L: Vector3(-0.10, 0.34, -0.50), FOOT_L: Vector3(-0.12, 0.0, -0.26), FOOT_R: Vector3(0.18, 0.0, 0.30)})
	var lunge := change(s, {HIPS: Vector3(0.0, -0.32, -0.26), HIPS_TURN: Vector3(-0.24, 0.10, 0.0), TORSO: Vector3(-0.30, 0.46, 0.0), HEAD: Vector3(0.48, -0.46, 0.0), R: Vector3(0.06, 0.36, -0.56), R_BLADE: Vector3(-0.30, 0.0, -0.95), L: Vector3(-0.46, 0.40, 0.20), L_EDGE: Vector3(0.0, 0.0, 1.0), FOOT_L: Vector3(-0.14, 0.0, 0.46), FOOT_R: Vector3(0.13, 0.0, -0.64), MISC: Vector3(0.0, -0.8, 0.0)})
	_moves[&"heavy"] = [
		[0.0, null, SMOOTH],
		[0.12, coil, SETTLE],
		[0.17, change(coil, {HIPS: Vector3(0.0, -0.28, 0.18), R: Vector3(0.40, 0.08, 0.20)}), SMOOTH],
		[HEAVY_IMPACT, lunge, FAST],
		[0.42, change(lunge, {HIPS: Vector3(0.0, -0.33, -0.28)}), SETTLE],
		[0.62, change(s, {HIPS: Vector3(0.0, -0.20, -0.08), TORSO: Vector3(-0.20, 0.0, 0.0), R: Vector3(0.24, 0.20, -0.36), FOOT_R: Vector3(0.14, 0.05, -0.30)}), SMOOTH],
		[HEAVY_DURATION, null, SMOOTH],
	]
	# Rubs the ball of lightning out of his fur and pitches it overarm.
	_moves[&"orb"] = [
		[0.0, null, SMOOTH],
		[0.08, change(s, {HIPS: Vector3(0.0, -0.14, 0.10), HIPS_TURN: Vector3(0.0, 0.30, 0.0), TORSO: Vector3(0.16, 0.60, 0.0), HEAD: Vector3(-0.02, -0.80, 0.0), L: Vector3(-0.40, 0.70, 0.08), L_EDGE: Vector3(0.0, 0.0, -1.0), R: Vector3(0.10, 0.36, -0.48), FOOT_L: Vector3(-0.14, 0.20, -0.20)}), SETTLE],
		[0.17, change(s, {HIPS: Vector3(0.0, -0.20, -0.20), HIPS_TURN: Vector3(-0.20, -0.30, 0.0), TORSO: Vector3(-0.34, -0.40, 0.0), HEAD: Vector3(0.50, 0.60, 0.0), L: Vector3(-0.04, 0.44, -0.54), L_EDGE: Vector3(0.0, -0.9, -0.4), R: Vector3(0.46, 0.14, 0.10), FOOT_L: Vector3(-0.13, 0.0, -0.52), FOOT_R: Vector3(0.16, 0.0, 0.32), MISC: Vector3(0.0, 0.0, -0.9)}), FAST],
		[0.26, change(s, {HIPS: Vector3(0.0, -0.21, -0.20), HIPS_TURN: Vector3(-0.22, -0.36, 0.0), TORSO: Vector3(-0.42, -0.54, 0.0), HEAD: Vector3(0.56, 0.76, 0.0), L: Vector3(0.14, 0.10, -0.46), L_EDGE: Vector3(0.0, -0.4, 0.9), R: Vector3(0.46, 0.14, 0.12), FOOT_L: Vector3(-0.13, 0.0, -0.52), FOOT_R: Vector3(0.16, 0.0, 0.32), MISC: Vector3(0.0, 0.0, -0.9)}), SETTLE],
		[0.45, null, SMOOTH],
	]
	# All fours, then a streak.
	var streak := change(_run, {HIPS: Vector3(0.0, -0.24, -0.10), HIPS_TURN: Vector3(-0.80, 0.0, 0.0), TORSO: Vector3(-0.44, 0.0, 0.0), HEAD: Vector3(1.0, 0.0, 0.0), R: Vector3(0.38, 0.12, 0.28), L: Vector3(-0.38, 0.12, 0.28), R_BLADE: Vector3(0.24, -0.92, 0.30), R_EDGE: Vector3(-1.0, 0.0, 0.0), FOOT_L: Vector3(-0.12, 0.20, 0.50), FOOT_R: Vector3(0.12, 0.05, 0.62), MISC: Vector3(0.0, -1.2, -1.2)})
	_moves[&"spark"] = [
		[0.0, null, SMOOTH],
		[0.05, change(s, {HIPS: Vector3(0.0, -0.36, 0.06), HIPS_TURN: Vector3(-0.60, 0.0, 0.0), TORSO: Vector3(-0.50, 0.0, 0.0), HEAD: Vector3(0.80, 0.0, 0.0), R: Vector3(0.28, 0.06, -0.48), L: Vector3(-0.26, 0.04, -0.50)}), SETTLE],
		[0.12, streak, FAST],
		[0.22, change(streak, {FOOT_L: Vector3(-0.12, 0.05, 0.62), FOOT_R: Vector3(0.12, 0.20, 0.50)}), SMOOTH],
		[0.34, null, SMOOTH],
	]
	# Points the plug at the sky, it answers, and he drags the bolt down with him.
	var sky := change(s, {HIPS: Vector3(0.0, 0.04, 0.0), HIPS_TURN: Vector3(0.10, -0.10, 0.0), TORSO: Vector3(0.24, -0.10, 0.0), HEAD: Vector3(0.40, 0.0, 0.0), R: Vector3(0.26, 0.92, -0.06), R_BLADE: Vector3(0.0, 1.0, 0.0), L: Vector3(-0.48, 0.20, 0.10), MISC: Vector3(0.0, -0.8, -0.8), FOOT_L: Vector3(-0.12, 0.0, -0.08), FOOT_R: Vector3(0.12, 0.0, 0.08)})
	_moves[&"thunder"] = [
		[0.0, null, SMOOTH],
		[0.06, change(s, {HIPS: Vector3(0.0, -0.30, 0.0), TORSO: Vector3(-0.30, 0.0, 0.0), R: Vector3(0.36, -0.10, -0.10), R_BLADE: Vector3(0.10, -0.70, -0.60)}), SETTLE],
		[0.16, sky, FLOW],
		[0.23, change(sky, {TORSO: Vector3(0.30, -0.10, 0.0)}), SMOOTH],
		[0.32, change(lunge, {HIPS: Vector3(0.0, -0.36, -0.16), TORSO: Vector3(-0.52, 0.30, 0.0), HEAD: Vector3(0.66, -0.20, 0.0), R: Vector3(0.10, 0.14, -0.50), R_BLADE: Vector3(-0.10, -0.30, -0.95), FOOT_R: Vector3(0.15, 0.0, -0.46), FOOT_L: Vector3(-0.16, 0.0, 0.34), MISC: Vector3(0.0, 0.0, 0.0)}), FAST],
		[0.40, change(lunge, {HIPS: Vector3(0.0, -0.34, -0.14), TORSO: Vector3(-0.48, 0.30, 0.0), HEAD: Vector3(0.62, -0.20, 0.0), R: Vector3(0.10, 0.18, -0.50), R_BLADE: Vector3(-0.10, -0.20, -0.95), FOOT_R: Vector3(0.15, 0.0, -0.46), FOOT_L: Vector3(-0.16, 0.0, 0.34), MISC: Vector3(0.0, 0.0, 0.0)}), SETTLE],
		[0.50, null, SMOOTH],
	]
	# Presses the storm together between plug and paw until his fur stands on end, then both arms let it out.
	var charging := change(s, {HIPS: Vector3(0.0, -0.28, 0.08), HIPS_TURN: Vector3(-0.16, 0.0, 0.0), TORSO: Vector3(-0.36, 0.0, 0.0), HEAD: Vector3(0.36, 0.0, 0.0), R: Vector3(0.20, 0.16, -0.34), R_BLADE: Vector3(-0.90, 0.10, -0.40), L: Vector3(-0.20, 0.16, -0.36), L_EDGE: Vector3(1.0, 0.0, 0.0), R_ELBOW: Vector3(1.0, 0.2, 0.2), L_ELBOW: Vector3(-1.0, 0.2, 0.2), FOOT_L: Vector3(-0.20, 0.0, -0.18), FOOT_R: Vector3(0.20, 0.0, 0.18)})
	_moves[&"bounce"] = [
		[0.0, null, SMOOTH],
		[0.12, change(s, {HIPS: Vector3(0.0, -0.12, 0.0), HIPS_TURN: Vector3(0.0, 0.0, 0.0), TORSO: Vector3(0.18, 0.0, 0.0), HEAD: Vector3(0.0, 0.0, 0.0), R: Vector3(0.52, 0.42, -0.08), R_BLADE: Vector3(0.30, 0.80, -0.50), L: Vector3(-0.52, 0.42, -0.08), L_EDGE: Vector3(0.0, 0.0, -1.0)}), SETTLE],
		[0.30, charging, SMOOTH],
		[0.34, change(charging, {HIPS: Vector3(0.0, -0.31, 0.10), R: Vector3(0.17, 0.16, -0.30), L: Vector3(-0.17, 0.16, -0.32)}), SMOOTH],
		[0.42, change(lunge, {HIPS: Vector3(0.0, -0.22, -0.18), HIPS_TURN: Vector3(-0.20, 0.0, 0.0), TORSO: Vector3(-0.32, 0.0, 0.0), HEAD: Vector3(0.52, 0.0, 0.0), R: Vector3(0.12, 0.38, -0.54), R_BLADE: Vector3(-0.10, 0.10, -0.98), L: Vector3(-0.14, 0.38, -0.54), L_EDGE: Vector3(0.0, -0.3, -1.0), FOOT_R: Vector3(0.16, 0.0, -0.48), FOOT_L: Vector3(-0.17, 0.0, 0.34)}), FAST],
		[0.50, change(lunge, {HIPS: Vector3(0.0, -0.20, -0.08), HIPS_TURN: Vector3(-0.08, 0.0, 0.0), TORSO: Vector3(-0.10, 0.0, 0.0), HEAD: Vector3(0.24, 0.0, 0.0), R: Vector3(0.18, 0.50, -0.48), R_BLADE: Vector3(0.0, 0.50, -0.86), L: Vector3(-0.20, 0.48, -0.48), L_EDGE: Vector3(0.0, -0.3, -1.0), FOOT_R: Vector3(0.16, 0.0, -0.48), FOOT_L: Vector3(-0.17, 0.0, 0.34)}), SETTLE],
		[0.75, null, SMOOTH],
	]
	# Head first behind the plug, legs kicking, see `_adjust`.
	var dive := change(_air, {HIPS: Vector3(0.0, 0.10, 0.0), HIPS_TURN: Vector3(-1.42, 0.0, 0.0), TORSO: Vector3(-0.05, 0.0, 0.0), HEAD: Vector3(0.95, 0.0, 0.0), R: Vector3(0.14, 0.92, -0.04), R_BLADE: Vector3(0.0, 1.0, 0.0), L: Vector3(-0.14, 0.90, -0.04), FOOT_L: Vector3(-0.10, 0.90, 0.80), FOOT_R: Vector3(0.10, 0.90, 0.80), MISC: Vector3(0.0, -1.4, -1.4)})
	_moves[&"ride"] = [[0.0, null, SMOOTH], [0.10, dive, SETTLE], [60.0, dive, EVEN]]


func _adjust(pose: PackedVector3Array, _live: PackedVector3Array) -> PackedVector3Array:
	if _gesture == &"ride":
		var weight := smoothstep(0.0, 0.10, _gesture_time) * (1.0 - smoothstep(_gesture_length - 0.12, _gesture_length, _gesture_time))
		pose[HIPS_TURN].z += sin(_idle_time * 9.0) * 0.25 * weight
		pose[FOOT_L].y += sin(_idle_time * 38.0) * 0.09 * weight
		pose[FOOT_R].y -= sin(_idle_time * 38.0) * 0.09 * weight
	elif _gesture == &"bounce":
		var shake := smoothstep(0.12, 0.32, _gesture_time) * (1.0 - smoothstep(0.42, 0.60, _gesture_time))
		pose[R] += Vector3(sin(_idle_time * 63.0), sin(_idle_time * 55.0), 0.0) * 0.010 * shake
		pose[L] += Vector3(sin(_idle_time * 58.0), sin(_idle_time * 67.0), 0.0) * 0.010 * shake
	return pose


func weapon_nodes() -> Array[Node3D]:
	return [_weapon]


func light_color() -> Color:
	return Color(1.0, 0.85, 0.25)


func _skin_key() -> String:
	return "zappi"


func _skin_keeps() -> Array[Node3D]:
	return [_weapon]


func _on_skin(_on: bool) -> void:
	pass


func tail_bends(count: int) -> Array[Basis]:
	var bends: Array[Basis] = []
	var half := count / 2
	for i in count:
		bends.append(_share_bend(_tail.rotation, half) if i < half else _share_bend(_tail_tip.rotation, count - half))
	return bends
