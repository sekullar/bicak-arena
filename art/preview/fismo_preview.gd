extends Node3D
## Fismo third-person & first-person visual inspection showcase with budget audit and fixed-fps capture.

const FISMO_MODEL_SCENE: PackedScene = preload("res://art/characters/fismo_model.tscn")
const FISMO_VM_SCENE: PackedScene = preload("res://art/weapons/fismo_viewmodel.tscn")
const WINDY_MODEL_SCENE: PackedScene = preload("res://art/characters/windy_model.tscn")
const BULLI_MODEL_SCENE: PackedScene = preload("res://art/characters/bulli_model.tscn")

var _fismo: CharacterModel
var _windy: CharacterModel
var _bulli: CharacterModel
var _scythe_show: Node3D
var _vm: ViewmodelBase
var _camera: Camera3D
var _wall_cover: MeshInstance3D
var _label: Label
var _crosshair: Label
var _out_dir := ""
var _frame := 0
var _dummy_mats: Array[ShaderMaterial] = []
var _dummy_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			_out_dir = args[i + 1]

	_setup_stage()

	_fismo = FISMO_MODEL_SCENE.instantiate() as CharacterModel
	_fismo.position = Vector3(0.0, 0.0, 0.0)
	_fismo.rotation_degrees = Vector3(0.0, 170.0, 0.0)
	add_child(_fismo)

	_windy = WINDY_MODEL_SCENE.instantiate() as CharacterModel
	_windy.position = Vector3(-1.65, 0.0, -0.25)
	_windy.rotation_degrees = Vector3(0.0, 162.0, 0.0)
	add_child(_windy)

	_bulli = BULLI_MODEL_SCENE.instantiate() as CharacterModel
	_bulli.position = Vector3(1.75, 0.0, -0.25)
	_bulli.rotation_degrees = Vector3(0.0, -162.0, 0.0)
	add_child(_bulli)

	_scythe_show = FismoWeapon.build_scythe(_dummy_mats, _dummy_meshes, 1.0, 0.0022, true)
	_scythe_show.position = Vector3(-1.05, 0.95, 0.75)
	_scythe_show.rotation_degrees = Vector3(6.0, 42.0, -10.0)
	add_child(_scythe_show)
	FismoWeapon.set_weapon_burning(_scythe_show, true)

	_wall_cover = MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(2.8, 2.3, 0.30)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.35, 0.45, 0.75)
	wall_mat.roughness = 1.0
	wall_mesh.material = wall_mat
	_wall_cover.mesh = wall_mesh
	_wall_cover.position = Vector3(0.0, 1.15, 1.8)
	_wall_cover.visible = false
	add_child(_wall_cover)

	_camera = Camera3D.new()
	_camera.fov = 48.0
	_camera.near = 0.015
	_camera.current = true
	add_child(_camera)

	_vm = FISMO_VM_SCENE.instantiate() as ViewmodelBase
	_vm.scale = Vector3.ONE * 0.3
	_vm.visible = false
	_camera.add_child(_vm)

	_build_hud()
	_print_budget_report()


func _setup_stage() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(100.0, 0.4, 100.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.72, 0.48)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_node)

	# 1.8 m height reference post behind Fismo.
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.96, 0.93, 0.86)
	post_mat.roughness = 1.0
	var pm := BoxMesh.new()
	pm.size = Vector3(0.07, 1.8, 0.07)
	pm.material = post_mat
	var post := MeshInstance3D.new()
	post.mesh = pm
	post.position = Vector3(0.75, 0.9, -0.9)
	add_child(post)

	# Arena distance reference block for first-person shots.
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(2.0, 2.0, 2.0)
	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(0.94, 0.48, 0.52)
	box_mat.roughness = 1.0
	box_mesh.material = box_mat
	var target := MeshInstance3D.new()
	target.mesh = box_mesh
	target.position = Vector3(0.0, 1.0, -10.0)
	add_child(target)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	_crosshair = Label.new()
	_crosshair.text = "+"
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -20.0
	_crosshair.offset_top = -20.0
	_crosshair.offset_right = 20.0
	_crosshair.offset_bottom = 20.0
	_crosshair.add_theme_font_size_override("font_size", 28)
	_crosshair.add_theme_color_override("font_outline_color", Color.BLACK)
	_crosshair.add_theme_constant_override("outline_size", 6)
	_crosshair.visible = false
	canvas.add_child(_crosshair)

	_label = Label.new()
	_label.position = Vector2(20.0, 16.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	canvas.add_child(_label)


func _print_budget_report() -> void:
	var tp_stats := _measure_subtree(_fismo)
	var vm_stats := _measure_subtree(_vm)
	var bounds := _measure_bounds_y(_fismo)
	print("FISMO_BUDGET TP meshes=%d tris=%d min_y=%.3f max_y=%.3f" % [
		tp_stats[0], tp_stats[1], bounds.x, bounds.y
	])
	print("FISMO_BUDGET VM meshes=%d tris=%d" % [vm_stats[0], vm_stats[1]])


func _measure_subtree(root: Node) -> Array[int]:
	var mesh_count := 0
	var tri_count := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null and not (mi.mesh is ImmediateMesh):
				mesh_count += 1
				for surf in mi.mesh.get_surface_count():
					var arrays := mi.mesh.surface_get_arrays(surf)
					var indices: Variant = arrays[Mesh.ARRAY_INDEX]
					if indices != null and (indices as PackedInt32Array).size() > 0:
						tri_count += (indices as PackedInt32Array).size() / 3
					else:
						var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
						tri_count += verts.size() / 3
		for c in n.get_children():
			stack.append(c)
	return [mesh_count, tri_count]


func _measure_bounds_y(root: Node3D) -> Vector2:
	var min_y := 999.0
	var max_y := -999.0
	var inv_root := root.global_transform.affine_inverse()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null and mi.visible:
				var aabb := mi.mesh.get_aabb()
				var rel := inv_root * mi.global_transform
				for ix in 2:
					for iy in 2:
						for iz in 2:
							var corner := Vector3(
								aabb.position.x + aabb.size.x * float(ix),
								aabb.position.y + aabb.size.y * float(iy),
								aabb.position.z + aabb.size.z * float(iz)
							)
							var p := rel * corner
							min_y = minf(min_y, p.y)
							max_y = maxf(max_y, p.y)
		for c in n.get_children():
			stack.append(c)
	return Vector2(min_y, max_y)


func _save_shot(filename: String) -> void:
	if _out_dir.is_empty():
		return
	var img := get_viewport().get_texture().get_image()
	var full_path := _out_dir.path_join(filename)
	img.save_png(full_path)
	print("SAVED_SHOT %s" % full_path)


func _set_vm_mode(on: bool, fov := 95.0) -> void:
	_vm.visible = on
	_crosshair.visible = on
	_fismo.visible = not on
	_windy.visible = not on
	_bulli.visible = not on
	_scythe_show.visible = not on
	_wall_cover.visible = false
	_camera.fov = fov
	if on:
		_camera.position = Vector3(0.0, 1.6, 4.0)
		_camera.rotation = Vector3.ZERO


func _process(delta: float) -> void:
	_frame += 1
	_scythe_show.rotation.y += delta * 0.9

	# Apply camera motion when previewing first-person attacks or gestures.
	if _vm.visible:
		_camera.rotation = _vm.get_camera_motion()

	match _frame:
		1:
			_set_vm_mode(false, 46.0)
			_fismo.call("set_burning", false)
			_fismo.set_motion(0.0, true)
			_camera.look_at_from_position(Vector3(0.0, 1.45, 5.2), Vector3(0.0, 1.0, 0.0), Vector3.UP)
			_label.text = "Fismo, Windy ve Bulli - Boy ve Silüet"
		6:
			_save_shot("01_tp_lineup.png")
		10:
			# Close-up front 3/4 of Fismo with burning scythe.
			_windy.visible = false
			_bulli.visible = false
			_scythe_show.visible = false
			_fismo.call("set_burning", true)
			_camera.fov = 40.0
			_camera.look_at_from_position(Vector3(0.62, 1.50, 2.70), Vector3(-0.08, 1.24, 0.0), Vector3.UP)
			_label.text = "Fismo - Yakın Plan ve Alevli Tırpan"
		16:
			_save_shot("02_tp_closeup.png")
		20:
			# Back/side 3/4 running with coat billowing and burning scythe.
			_fismo.set_motion(11.0, true)
			_camera.fov = 46.0
			_camera.look_at_from_position(Vector3(-2.45, 1.55, -2.35), Vector3(0.0, 1.05, 0.0), Vector3.UP)
			_label.text = "Fismo - Arka Çapraz Koşu"
		30:
			_save_shot("03_tp_back_run.png")
		34:
			# Third-person heavy attack windup -> impact at 0.36s (22 frames later).
			_fismo.set_motion(0.0, true)
			_fismo.play_attack(true)
			_camera.fov = 46.0
			_camera.look_at_from_position(Vector3(0.45, 1.45, 3.4), Vector3(0.0, 1.05, 0.0), Vector3.UP)
			_label.text = "Fismo - Üçüncü Şahıs Ağır Biçiş"
		56:
			_save_shot("04_tp_heavy_impact.png")
		60:
			# Highlight through cover wall check.
			_fismo.reset_pose()
			_fismo.set_highlight(true)
			_wall_cover.visible = true
			_camera.look_at_from_position(Vector3(0.0, 1.45, 4.4), Vector3(0.0, 1.05, 0.0), Vector3.UP)
			_label.text = "Fismo - Duvar Arkası Vurgu"
		64:
			_save_shot("05_tp_highlight.png")
		68:
			# 40m silhouette readability test next to Windy & Bulli.
			_fismo.set_highlight(false)
			_wall_cover.visible = false
			_windy.visible = true
			_bulli.visible = true
			_fismo.position = Vector3(0.0, 0.0, 0.0)
			_windy.position = Vector3(-3.0, 0.0, 0.0)
			_bulli.position = Vector3(3.0, 0.0, 0.0)
			_camera.fov = 95.0
			_camera.look_at_from_position(Vector3(0.0, 2.0, 40.0), Vector3(0.0, 1.1, 0.0), Vector3.UP)
			_label.text = "Fismo - 40m Silüet Karşılaştırması"
		72:
			_save_shot("06_tp_40m.png")
		76:
			# First-person Rest FOV 95 (crosshair free!).
			_set_vm_mode(true, 95.0)
			_vm.call("set_burning", false)
			_vm.set_motion(0.0, true)
			_label.text = "Fismo Birinci Şahıs - Dinlenme (FOV 95)"
		82:
			_save_shot("07_vm_rest_95.png")
		86:
			# First-person Rest FOV 107 with burning scythe!
			_camera.fov = 107.0
			_vm.call("set_burning", true)
			_label.text = "Fismo Birinci Şahıs - Alevli Tırpan (FOV 107)"
		92:
			_save_shot("08_vm_rest_107_burn.png")
		96:
			# First-person Quick Attack 1 (right to left, impact at 0.16s = ~10 frames).
			_camera.fov = 95.0
			_vm.play_attack(false)
			_label.text = "Fismo Birinci Şahıs - Hızlı Biçiş 1 (Sağdan Sola)"
		106:
			_save_shot("09_vm_quick1_impact.png")
		136:
			# First-person Quick Attack 2 (left to right, impact at 0.16s = ~10 frames).
			_vm.play_attack(false)
			_label.text = "Fismo Birinci Şahıs - Hızlı Biçiş 2 (Soldan Sağa)"
		146:
			_save_shot("10_vm_quick2_impact.png")
		176:
			# First-person Heavy Attack (spin-up + diagonal reap, impact at 0.36s = 22 frames).
			_vm.play_attack(true)
			_label.text = "Fismo Birinci Şahıs - Ağır Biçiş (Savurma ve Vuruş)"
		192:
			_save_shot("11_vm_heavy_spinup.png")
		198:
			_save_shot("12_vm_heavy_impact.png")
		252:
			# Gesture 1: erupt (0.6s) — shaft pound down at 0.21s, burst outward at 0.34s.
			_vm.call("set_burning", false)
			_vm.play_gesture(&"erupt", 0.6)
			_label.text = "Fismo Yetenek - Patlama (erupt)"
		264:
			_save_shot("13_vm_erupt_pound.png")
		273:
			_save_shot("14_vm_erupt_burst.png")
		294:
			# Gesture 2: shield (0.5s) — left palm draws circle in front.
			_vm.play_gesture(&"shield", 0.5)
			_label.text = "Fismo Yetenek - Alev Kalkanı (shield)"
		307:
			_save_shot("15_vm_shield.png")
		330:
			# Gesture 3: ignite (0.4s) — left hand strokes along blade catching fire.
			_vm.play_gesture(&"ignite", 0.4)
			_label.text = "Fismo Yetenek - Tutuşturma (ignite)"
		342:
			_save_shot("16_vm_ignite.png")
		360:
			# Gesture 4: slam (0.75s) — raised overhead -> driven into ground at 0.36s.
			_vm.call("set_burning", true)
			_vm.play_gesture(&"slam", 0.75)
			_label.text = "Fismo Yetenek - Yere Çakma (slam)"
		374:
			_save_shot("17_vm_slam_raise.png")
		383:
			_save_shot("18_vm_slam_impact.png")
		412:
			# Gesture 5: beam (1.0s, hold at 0.7s) — cup at right hip -> thrust forward to (0.10, -0.20, -0.75).
			_vm.play_gesture(&"beam", 1.0, [], 0.7)
			_label.text = "Fismo Yetenek - Alev Işını (beam)"
		436:
			_save_shot("19_vm_beam_charge.png")
		462:
			# Verify actual palm center in rig space during held thrust!
			var l_hand := _vm.get_node("Sway/Rig/WeaponAssembly/LeftHand") as Node3D
			var r_hand := _vm.get_node("Sway/Rig/WeaponAssembly/RightHand") as Node3D
			var rig := _vm.get_node("Sway/Rig") as Node3D
			var inv_rig := rig.global_transform.affine_inverse()
			var mid_rig := ((inv_rig * l_hand.global_transform.origin) + (inv_rig * r_hand.global_transform.origin)) * 0.5
			print("FISMO_BEAM_PALMS_RIG_POS = (%.3f, %.3f, %.3f)" % [mid_rig.x, mid_rig.y, mid_rig.z])
			_save_shot("20_vm_beam_thrust.png")
		472:
			_vm.release_gesture()
		492:
			if not _out_dir.is_empty():
				get_tree().quit()
			else:
				_frame = 0
