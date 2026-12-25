extends Node3D
## Visual showcase and inspection scene for Morvi: 3rd-person human & crow forms, dagger close-up,
## 40m silhouette, budget audit, and 1st-person attacks, all ability gestures, crow wing tips, and shimmer.

const MORVI_MODEL: PackedScene = preload("res://art/characters/morvi_model.tscn")
const FOXI_MODEL: PackedScene = preload("res://art/characters/foxi_model.tscn")
const WINDY_MODEL: PackedScene = preload("res://art/characters/windy_model.tscn")
const FISMO_MODEL: PackedScene = preload("res://art/characters/fismo_model.tscn")
const MORVI_VM: PackedScene = preload("res://art/weapons/morvi_viewmodel.tscn")

var _morvi: CharacterModel
var _foxi: CharacterModel
var _windy: CharacterModel
var _fismo: CharacterModel
var _weapon_stage: Node3D
var _wall_cover: MeshInstance3D
var _camera: Camera3D
var _vm_camera: Camera3D
var _vm: ViewmodelBase
var _label: Label
var _cross: Label
var _dummy_mats: Array[ShaderMaterial] = []
var _dummy_meshes: Array[MeshInstance3D] = []

var _shot_dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--shots":
			_shot_dir = args[i + 1]
	if not _shot_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_shot_dir)

	_setup_stage()
	_setup_characters()
	_setup_cameras_and_ui()
	_print_morvi_metrics()

	_run_showcase()


func _setup_stage() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(110.0, 0.4, 110.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.72, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_node)

	# 1.8m height reference post behind Morvi.
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.95, 0.92, 0.85)
	post_mat.roughness = 1.0
	var pm := BoxMesh.new()
	pm.size = Vector3(0.08, 1.8, 0.08)
	pm.material = post_mat
	var post := MeshInstance3D.new()
	post.mesh = pm
	post.position = Vector3(0.62, 0.90, -1.10)
	add_child(post)

	# Cover wall to inspect highlight through geometry in crow form.
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(2.8, 2.2, 0.25)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.42, 0.68)
	wall_mat.roughness = 1.0
	wall_mesh.material = wall_mat
	_wall_cover = MeshInstance3D.new()
	_wall_cover.mesh = wall_mesh
	_wall_cover.position = Vector3(0.0, 1.1, 1.6)
	_wall_cover.visible = false
	add_child(_wall_cover)

	# Arena target pillar in front of the first-person camera.
	var target_mesh := BoxMesh.new()
	target_mesh.size = Vector3(1.6, 2.2, 1.6)
	var target_mat := StandardMaterial3D.new()
	target_mat.albedo_color = Color(0.92, 0.50, 0.44)
	target_mat.roughness = 1.0
	target_mesh.material = target_mat
	var target := MeshInstance3D.new()
	target.mesh = target_mesh
	target.position = Vector3(20.0, 1.1, -6.5)
	add_child(target)


func _setup_characters() -> void:
	_morvi = MORVI_MODEL.instantiate() as CharacterModel
	_morvi.position = Vector3(0.0, 0.0, 0.0)
	_morvi.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(_morvi)

	_foxi = FOXI_MODEL.instantiate() as CharacterModel
	_foxi.position = Vector3(-1.75, 0.0, 0.0)
	_foxi.rotation_degrees = Vector3(0.0, 168.0, 0.0)
	add_child(_foxi)

	_fismo = FISMO_MODEL.instantiate() as CharacterModel
	_fismo.position = Vector3(1.85, 0.0, 0.0)
	_fismo.rotation_degrees = Vector3(0.0, -168.0, 0.0)
	add_child(_fismo)

	_windy = WINDY_MODEL.instantiate() as CharacterModel
	_windy.position = Vector3(-3.45, 0.0, 0.15)
	_windy.rotation_degrees = Vector3(0.0, 160.0, 0.0)
	add_child(_windy)

	# Weapon close-up showcase stand offset off to the side.
	_weapon_stage = Node3D.new()
	_weapon_stage.position = Vector3(-12.0, 1.15, 0.0)
	add_child(_weapon_stage)

	var dag_a := MorviWeapon.build_dagger(_dummy_mats, _dummy_meshes, 1.0)
	dag_a.position = Vector3(-0.24, -0.18, 0.0)
	dag_a.rotation_degrees = Vector3(0.0, 82.0, -12.0)
	dag_a.scale = Vector3.ONE * 1.9
	_weapon_stage.add_child(dag_a)

	var dag_b := MorviWeapon.build_dagger(_dummy_mats, _dummy_meshes, 1.0)
	dag_b.position = Vector3(0.24, -0.18, 0.0)
	dag_b.rotation_degrees = Vector3(0.0, -82.0, 12.0)
	dag_b.scale = Vector3.ONE * 1.9
	_weapon_stage.add_child(dag_b)


func _setup_cameras_and_ui() -> void:
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.current = true
	add_child(_camera)

	_vm_camera = Camera3D.new()
	_vm_camera.fov = 95.0
	_vm_camera.near = 0.015
	_vm_camera.position = Vector3(20.0, 1.6, 0.0)
	add_child(_vm_camera)

	_vm = MORVI_VM.instantiate() as ViewmodelBase
	_vm.scale = Vector3.ONE * 0.3
	_vm_camera.add_child(_vm)

	var canvas := CanvasLayer.new()
	add_child(canvas)

	_cross = Label.new()
	_cross.text = "+"
	_cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.offset_left = -20.0
	_cross.offset_top = -20.0
	_cross.offset_right = 20.0
	_cross.offset_bottom = 20.0
	_cross.add_theme_font_size_override("font_size", 28)
	_cross.add_theme_color_override("font_outline_color", Color.BLACK)
	_cross.add_theme_constant_override("outline_size", 6)
	_cross.visible = false
	canvas.add_child(_cross)

	_label = Label.new()
	_label.position = Vector2(20.0, 16.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	canvas.add_child(_label)


func _print_morvi_metrics() -> void:
	var mi_count := 0
	var tri_count := 0
	var human_min_y := 999.0
	var human_max_y := -999.0

	var stack: Array[Node] = [_morvi]
	while not stack.is_empty():
		var node := stack.pop_back() as Node
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi_count += 1
			if mi.mesh != null:
				tri_count += _mesh_triangles(mi.mesh)
				if mi.is_visible_in_tree():
					var aabb := mi.mesh.get_aabb()
					var gx := _morvi.global_transform.affine_inverse() * mi.global_transform
					for ix in 2:
						for iy in 2:
							for iz in 2:
								var pt := Vector3(
									aabb.position.x + aabb.size.x * float(ix),
									aabb.position.y + aabb.size.y * float(iy),
									aabb.position.z + aabb.size.z * float(iz)
								)
								var wy := (gx * pt).y
								human_min_y = minf(human_min_y, wy)
								human_max_y = maxf(human_max_y, wy)
		for child in node.get_children():
			stack.append(child)

	# Measure crow wingspan and height in crow mode.
	_morvi.call("set_crow", true)
	var crow_min := Vector3(999.0, 999.0, 999.0)
	var crow_max := Vector3(-999.0, -999.0, -999.0)
	var cstack: Array[Node] = [_morvi]
	while not cstack.is_empty():
		var node := cstack.pop_back() as Node
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null and mi.is_visible_in_tree():
				var aabb := mi.mesh.get_aabb()
				var gx := _morvi.global_transform.affine_inverse() * mi.global_transform
				for ix in 2:
					for iy in 2:
						for iz in 2:
							var pt := Vector3(
								aabb.position.x + aabb.size.x * float(ix),
								aabb.position.y + aabb.size.y * float(iy),
								aabb.position.z + aabb.size.z * float(iz)
							)
							var p := gx * pt
							crow_min = crow_min.min(p)
							crow_max = crow_max.max(p)
		for child in node.get_children():
			cstack.append(child)
	_morvi.call("set_crow", false)

	print("MORVI_METRICS: MeshInstance3D=%d TotalTriangles=%d HumanMinY=%.3f HumanMaxY=%.3f" % [
		mi_count, tri_count, human_min_y, human_max_y
	])
	print("MORVI_CROW_METRICS: Wingspan=%.3f MinY=%.3f MaxY=%.3f MinZ=%.3f MaxZ=%.3f" % [
		crow_max.x - crow_min.x, crow_min.y, crow_max.y, crow_min.z, crow_max.z
	])


func _mesh_triangles(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if indices != null and indices is PackedInt32Array and (indices as PackedInt32Array).size() > 0:
			total += (indices as PackedInt32Array).size() / 3
		else:
			var verts: Variant = arrays[Mesh.ARRAY_VERTEX]
			if verts != null and verts is PackedVector3Array:
				total += (verts as PackedVector3Array).size() / 3
	return total


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	if _shot_dir.is_empty():
		return
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_shot_dir.path_join(filename))
	if err != OK:
		push_error("Failed to save %s: %d" % [filename, err])


func _run_showcase() -> void:
	# 1. Third-person lineup (Windy / Foxi / Morvi / Fismo) with 1.8m post.
	_camera.current = true
	_cross.visible = false
	_camera.fov = 46.0
	_camera.look_at_from_position(Vector3(-0.35, 1.38, 6.2), Vector3(-0.35, 0.96, 0.0), Vector3.UP)
	_label.text = "Morvi - Karşılaştırma (Windy / Foxi / Morvi / Fismo)"
	await _wait_frames(6)
	await _capture("01_tp_lineup.png")

	# 2. Morvi close-up 3/4 front.
	_foxi.visible = false
	_fismo.visible = false
	_windy.visible = false
	_camera.fov = 40.0
	_camera.look_at_from_position(Vector3(1.05, 1.38, 2.25), Vector3(0.0, 1.12, 0.0), Vector3.UP)
	_label.text = "Morvi - Yakın Ön 3/4 (Gaga Maske, Kukuleta, Hançerler)"
	await _wait_frames(4)
	await _capture("02_tp_morvi_front.png")

	# 2b. Morvi side-3/4 head & beak profile close-up.
	_camera.fov = 34.0
	_camera.look_at_from_position(Vector3(1.55, 1.60, 0.65), Vector3(0.0, 1.54, 0.0), Vector3.UP)
	_label.text = "Morvi - Karga Kukuleta & Gaga Profil"
	await _wait_frames(3)
	await _capture("02b_tp_morvi_head_profile.png")

	# 3. Morvi back / side 3/4 running (folded-wing feather cloak billowing).
	_morvi.set_motion(12.0, true)
	_camera.fov = 46.0
	_camera.look_at_from_position(Vector3(-2.15, 1.38, -1.75), Vector3(0.0, 1.00, 0.0), Vector3.UP)
	_label.text = "Morvi - Arka Çapraz Koşu (Tüy Pelerin Kanatlar)"
	await _wait_frames(18)
	await _capture("03_tp_morvi_back_run.png")

	# 4. Twin curved feather daggers close-up.
	_camera.look_at_from_position(Vector3(-12.0, 1.28, 1.55), Vector3(-12.0, 1.24, 0.0), Vector3.UP)
	_label.text = "Morvi - Kıvrık Tüy Hançerler Yakın Çekim"
	await _wait_frames(3)
	await _capture("04_tp_dagger_closeup.png")

	# 5. Third-person heavy cross-rip attack impact (0.24s = frame 15).
	_morvi.set_motion(0.0, true)
	_morvi.play_attack(true)
	_camera.look_at_from_position(Vector3(0.95, 1.36, 2.75), Vector3(0.0, 1.05, 0.0), Vector3.UP)
	_label.text = "Morvi - Üçüncü Şahıs Ağır Çapraz Yırtma"
	await _wait_frames(15)
	await _capture("05_tp_heavy_rip.png")

	# 6. Third-person Crow form (hover/flapping, 1.3m wingspan, 1.0m height).
	_morvi.reset_pose()
	_morvi.call("set_crow", true)
	_morvi.set_motion(3.0, false)
	_morvi.set_look_pitch(0.0)
	_camera.look_at_from_position(Vector3(1.15, 1.48, 2.05), Vector3(0.0, 1.02, 0.0), Vector3.UP)
	_label.text = "Morvi - Karga Formu (Kanat Çırpma)"
	await _wait_frames(12)
	await _capture("06_tp_crow_flap.png")

	# 7. Third-person Crow form gliding fast with look pitch bank.
	_morvi.set_motion(13.0, false)
	_morvi.set_look_pitch(-0.35)
	_camera.look_at_from_position(Vector3(-1.35, 1.38, 1.75), Vector3(0.0, 1.00, 0.0), Vector3.UP)
	_label.text = "Morvi - Karga Formu (Hızlı Süzülme & Dalış)"
	await _wait_frames(10)
	await _capture("07_tp_crow_glide.png")

	# 8. Third-person Crow form highlight through cover wall + hit flash check.
	_morvi.set_look_pitch(0.0)
	_morvi.set_highlight(true)
	_wall_cover.visible = true
	_camera.look_at_from_position(Vector3(0.0, 1.45, 3.8), Vector3(0.0, 1.02, 0.0), Vector3.UP)
	_label.text = "Morvi - Karga Formu Duvar Arkası Vurgu"
	await _wait_frames(4)
	await _capture("08_tp_crow_highlight.png")
	_morvi.set_highlight(false)
	_wall_cover.visible = false
	_morvi.call("set_crow", false)

	# 9. 40m silhouette readability test (Foxi / Morvi / Fismo).
	_morvi.reset_pose()
	_foxi.visible = true
	_fismo.visible = true
	_windy.visible = false
	_foxi.position = Vector3(-3.2, 0.0, 0.0)
	_morvi.position = Vector3(0.0, 0.0, 0.0)
	_fismo.position = Vector3(3.2, 0.0, 0.0)
	_foxi.set_motion(11.5, true)
	_morvi.set_motion(12.5, true)
	_fismo.set_motion(10.5, true)
	_camera.fov = 95.0
	_camera.look_at_from_position(Vector3(0.0, 2.0, 40.0), Vector3(0.0, 1.1, 0.0), Vector3.UP)
	_label.text = "40m Silüet Testi (Foxi / Morvi / Fismo)"
	await _wait_frames(12)
	await _capture("09_tp_40m_silhouette.png")

	# --- FIRST-PERSON VIEWMODEL SHOTS ---
	_vm_camera.current = true
	_cross.visible = true

	# 10. Rest FOV 95 (verify crosshair free & both hands hold daggers).
	_vm_camera.fov = 95.0
	_vm_camera.rotation = Vector3.ZERO
	_vm.set_motion(0.0, true)
	_label.text = "Morvi Görüş - Duruş (FOV 95)"
	await _wait_frames(4)
	await _capture("10_vm_rest_fov95.png")

	# 11. Rest FOV 107 (verify no cut-off arm ends).
	_vm_camera.fov = 107.0
	_label.text = "Morvi Görüş - Duruş (FOV 107)"
	await _wait_frames(4)
	await _capture("11_vm_rest_fov107.png")

	# 12. Quick attack 1 impact (0.07s = frame 4-5).
	_vm_camera.fov = 95.0
	_vm.play_attack(false)
	_label.text = "Morvi - Hızlı Kesik 1 (0.07s Vuruş)"
	await _wait_frames(4)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("12_vm_quick_1_impact.png")
	await _wait_frames(20)

	# 13. Quick attack 2 alternating cut impact.
	_vm.play_attack(false)
	_label.text = "Morvi - Hızlı Kesik 2 (Alternatif El)"
	await _wait_frames(4)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("13_vm_quick_2_impact.png")
	await _wait_frames(20)

	# 14, 15, 16. Heavy cross-rip: windup cross (0.14s), impact rip (0.24s), hit bounce-back (0.33s).
	_vm.play_attack(true)
	_label.text = "Morvi - Ağır Saldırı Çapraz Hazırlık"
	await _wait_frames(9)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("14_vm_heavy_cross.png")

	await _wait_frames(6)
	_vm.play_impact(0.04)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Morvi - Ağır Saldırı Dışa Yırtma (0.24s)"
	await _capture("15_vm_heavy_rip_impact.png")

	await _wait_frames(8)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Morvi - Ağır Saldırı Vuruş Geri Sekmesi"
	await _capture("16_vm_heavy_bounce.png")
	await _wait_frames(45)

	# 17. Gesture: phase (0.4s) — cloak feathers sweeping over view from both sides.
	_vm.play_gesture(&"phase", 0.4)
	_label.text = "Morvi Yetenek - Gölge Geçişi (phase)"
	await _wait_frames(11)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("17_vm_gesture_phase.png")
	await _wait_frames(16)

	# 18. Gesture: crow (0.35s) — arms flinging down & back turning into wings.
	_vm.play_gesture(&"crow", 0.35)
	_label.text = "Morvi Yetenek - Kargaya Dönüş (crow)"
	await _wait_frames(11)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("18_vm_gesture_crow.png")
	await _wait_frames(14)

	# 19 & 20. Gesture: flurry (0.6s) — 5 fast cuts & crouched stop.
	_vm.play_gesture(&"flurry", 0.6)
	_label.text = "Morvi Yetenek - Tüy Fırtınası (flurry kesik)"
	await _wait_frames(15)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("19_vm_gesture_flurry_cut.png")

	await _wait_frames(18)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Morvi Yetenek - Tüy Fırtınası (çömelme duruşu)"
	await _capture("20_vm_gesture_flurry_crouch.png")
	await _wait_frames(8)

	# 21 & 22. Gesture: soul_crow (0.8s) — held X in front of eyes (until 0.45s) & rip apart!
	_vm.play_gesture(&"soul_crow", 0.8)
	_label.text = "Morvi Yetenek - Ruh Kargası (X Çaprazı)"
	await _wait_frames(20)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("21_vm_gesture_soul_crow_x.png")

	await _wait_frames(12)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Morvi Yetenek - Ruh Kargası (Dışa Yırtma)"
	await _capture("22_vm_gesture_soul_crow_rip.png")
	await _wait_frames(22)

	# 23. First-person Crow form (feathered wing tips at lower left/right, center free!).
	_vm_camera.rotation = Vector3.ZERO
	_vm.call("set_crow", true)
	_vm.set_motion(5.0, false)
	_label.text = "Morvi Görüş - Karga Formu (Kanat Uçları)"
	await _wait_frames(10)
	await _capture("23_vm_crow_form.png")

	# 24. First-person Faded dark violet shimmer.
	_vm.call("set_crow", false)
	_vm.call("set_faded", true)
	_label.text = "Morvi Görüş - Koyu Mor Parıltı (set_faded)"
	await _wait_frames(6)
	await _capture("24_vm_faded_shimmer.png")

	_vm.call("set_faded", false)
	await _wait_frames(3)

	if not _shot_dir.is_empty():
		get_tree().quit()
