extends Node3D
## Visual showcase and inspection scene for Foxi: 3rd-person model, weapon close-up,
## 40m silhouette, and 1st-person viewmodel attacks, gestures, and faded shimmer.

const FOXI_MODEL: PackedScene = preload("res://art/characters/foxi_model.tscn")
const WINDY_MODEL: PackedScene = preload("res://art/characters/windy_model.tscn")
const BULLI_MODEL: PackedScene = preload("res://art/characters/bulli_model.tscn")
const FOXI_VM: PackedScene = preload("res://art/weapons/foxi_viewmodel.tscn")

var _foxi: CharacterModel
var _windy: CharacterModel
var _bulli: CharacterModel
var _weapon_stage: Node3D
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
	_print_foxi_metrics()

	_run_showcase()


func _setup_stage() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(110.0, 0.4, 110.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.74, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_node)

	# 1.8m height reference post behind Foxi.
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

	# Arena target pillar in front of the first-person camera.
	var target_mesh := BoxMesh.new()
	target_mesh.size = Vector3(1.6, 2.2, 1.6)
	var target_mat := StandardMaterial3D.new()
	target_mat.albedo_color = Color(0.94, 0.48, 0.42)
	target_mat.roughness = 1.0
	target_mesh.material = target_mat
	var target := MeshInstance3D.new()
	target.mesh = target_mesh
	target.position = Vector3(20.0, 1.1, -6.0)
	add_child(target)


func _setup_characters() -> void:
	_foxi = FOXI_MODEL.instantiate() as CharacterModel
	_foxi.position = Vector3(0.0, 0.0, 0.0)
	_foxi.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(_foxi)

	_windy = WINDY_MODEL.instantiate() as CharacterModel
	_windy.position = Vector3(-1.85, 0.0, 0.0)
	_windy.rotation_degrees = Vector3(0.0, 165.0, 0.0)
	add_child(_windy)

	_bulli = BULLI_MODEL.instantiate() as CharacterModel
	_bulli.position = Vector3(1.95, 0.0, 0.0)
	_bulli.rotation_degrees = Vector3(0.0, -165.0, 0.0)
	add_child(_bulli)

	# Weapon close-up showcase stand offset off to the side.
	_weapon_stage = Node3D.new()
	_weapon_stage.position = Vector3(-12.0, 1.2, 0.0)
	add_child(_weapon_stage)

	var sickle := FoxiWeapon.build_sickle(_dummy_mats, _dummy_meshes, 1.0)
	sickle.position = Vector3(-0.22, 0.0, 0.0)
	sickle.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	sickle.scale = Vector3.ONE * 1.65
	_weapon_stage.add_child(sickle)

	var weight := FoxiWeapon.build_weight(_dummy_mats, _dummy_meshes, 1.0)
	weight.position = Vector3(0.42, 0.14, 0.0)
	weight.scale = Vector3.ONE * 1.9
	_weapon_stage.add_child(weight)

	var chain_mat := ToonMaterial.create_metal(Color(0.32, 0.32, 0.44), 0.009)
	var chain := FoxiWeapon.create_chain(_weapon_stage, 16, chain_mat, "ShowChain", false)
	FoxiWeapon.update_chain(chain, Vector3(-0.22, -0.35, 0.0), Vector3(0.42, 0.14, 0.0), Vector3(0.0, -0.22, 0.05), 1.35, 0.055)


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

	_vm = FOXI_VM.instantiate() as ViewmodelBase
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


func _print_foxi_metrics() -> void:
	var mi_count := 0
	var mmi_count := 0
	var tri_count := 0
	var min_y := 999.0
	var max_y := -999.0

	var stack: Array[Node] = [_foxi]
	while not stack.is_empty():
		var node := stack.pop_back() as Node
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi_count += 1
			if mi.mesh != null:
				tri_count += _mesh_triangles(mi.mesh)
				var aabb := mi.get_aabb()
				var gx := mi.global_transform
				for cx in [aabb.position.x, aabb.end.x]:
					for cy in [aabb.position.y, aabb.end.y]:
						for cz in [aabb.position.z, aabb.end.z]:
							var wy := (gx * Vector3(cx, cy, cz)).y
							min_y = minf(min_y, wy)
							max_y = maxf(max_y, wy)
		elif node is MultiMeshInstance3D:
			var mmi := node as MultiMeshInstance3D
			mmi_count += 1
			if mmi.multimesh != null and mmi.multimesh.mesh != null:
				tri_count += _mesh_triangles(mmi.multimesh.mesh) * mmi.multimesh.instance_count
		for child in node.get_children():
			stack.append(child)

	print("FOXI_METRICS: MeshInstance3D=%d MultiMeshInstance3D=%d TotalTriangles=%d MinY=%.3f MaxY=%.3f" % [
		mi_count, mmi_count, tri_count, min_y, max_y
	])


func _mesh_triangles(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices != null and indices is PackedInt32Array and (indices as PackedInt32Array).size() > 0:
			total += (indices as PackedInt32Array).size() / 3
		else:
			var verts = arrays[Mesh.ARRAY_VERTEX]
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
	# 1. Third-person lineup (Windy, Foxi, Bulli) with 1.8m post.
	_camera.current = true
	_cross.visible = false
	_camera.fov = 46.0
	_camera.look_at_from_position(Vector3(0.0, 1.35, 5.6), Vector3(0.0, 0.96, 0.0), Vector3.UP)
	_label.text = "Foxi - Karşılaştırma (Windy / Foxi / Bulli)"
	await _wait_frames(6)
	await _capture("01_tp_lineup.png")

	# 2. Foxi close-up 3/4 front.
	_windy.visible = false
	_bulli.visible = false
	_camera.look_at_from_position(Vector3(1.15, 1.32, 2.45), Vector3(0.0, 1.05, 0.0), Vector3.UP)
	_label.text = "Foxi - Yakın Ön 3/4"
	await _wait_frames(4)
	await _capture("02_tp_foxi_front.png")

	# 3. Foxi side / back 3/4 running (huge fluffy tail + short violet cape with dark lining).
	_foxi.set_motion(11.5, true)
	_camera.look_at_from_position(Vector3(-2.35, 1.35, -1.65), Vector3(0.0, 1.00, -0.15), Vector3.UP)
	_label.text = "Foxi - Arka / Yan Koşu (Kuyruk & Pelerin)"
	await _wait_frames(18)
	await _capture("03_tp_foxi_back_run.png")

	# 4. Kusarigama weapon close-up.
	_camera.look_at_from_position(Vector3(-11.8, 1.38, 1.48), Vector3(-11.95, 1.24, 0.0), Vector3.UP)
	_label.text = "Foxi - Kusarigama Yakın Çekim"
	await _wait_frames(3)
	await _capture("04_tp_weapon_closeup.png")

	# 5. Third-person heavy attack fling (5.5m chain reach at impact 0.26s).
	_foxi.set_motion(0.0, true)
	_foxi.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_foxi.play_attack(true)
	_camera.look_at_from_position(Vector3(-2.6, 1.75, 5.2), Vector3(-2.6, 1.05, 0.0), Vector3.UP)
	_label.text = "Foxi - Ağır Saldırı (5.5m Zincir Fırlatma)"
	await _wait_frames(16)
	await _capture("05_tp_heavy_fling.png")

	# 6. 40m silhouette readability test.
	_foxi.reset_pose()
	_foxi.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_windy.visible = true
	_bulli.visible = true
	_windy.position = Vector3(-3.2, 0.0, 0.0)
	_foxi.position = Vector3(0.0, 0.0, 0.0)
	_bulli.position = Vector3(3.2, 0.0, 0.0)
	_windy.set_motion(11.0, true)
	_foxi.set_motion(11.5, true)
	_bulli.set_motion(9.0, true)
	_camera.fov = 95.0
	_camera.look_at_from_position(Vector3(0.0, 2.0, 40.0), Vector3(0.0, 1.1, 0.0), Vector3.UP)
	_label.text = "40m Siluet Testi (Windy / Foxi / Bulli)"
	await _wait_frames(12)
	await _capture("06_tp_40m_silhouette.png")

	# --- FIRST-PERSON VIEWMODEL SHOTS ---
	_vm_camera.current = true
	_cross.visible = true

	# 7. Rest FOV 95.
	_vm_camera.fov = 95.0
	_vm_camera.rotation = Vector3.ZERO
	_vm.set_motion(0.0, true)
	_label.text = "Foxi Görüş - Duruş (FOV 95)"
	await _wait_frames(4)
	await _capture("07_vm_rest_fov95.png")

	# 8. Rest FOV 107 (check arm ends!).
	_vm_camera.fov = 107.0
	_label.text = "Foxi Görüş - Duruş (FOV 107)"
	await _wait_frames(4)
	await _capture("08_vm_rest_fov107.png")

	# 9. Quick attack 1 impact (0.08s = frame 5).
	_vm_camera.fov = 95.0
	_vm.play_attack(false)
	_label.text = "Foxi - Hızlı Saldırı 1 (Vuruş Anı)"
	await _wait_frames(5)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("09_vm_quick_1_impact.png")
	await _wait_frames(22)

	# 10. Quick attack 2 (alternating reverse cut) impact.
	_vm.play_attack(false)
	_label.text = "Foxi - Hızlı Saldırı 2 (Ters Kesik)"
	await _wait_frames(5)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("10_vm_quick_2_impact.png")
	await _wait_frames(22)

	# 11 & 12 & 13. Heavy attack windup (0.13s), fling impact (0.26s), and connected recoil yank (0.45s).
	_vm.play_attack(true)
	_label.text = "Foxi - Ağır Saldırı Hazırlık"
	await _wait_frames(8)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("11_vm_heavy_windup.png")

	await _wait_frames(8)
	_vm.play_impact(0.06)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Foxi - Ağır Saldırı Vuruş (0.26s)"
	await _capture("12_vm_heavy_impact.png")

	await _wait_frames(12)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Foxi - Ağır Saldırı Geri Çekme"
	await _capture("13_vm_heavy_yank.png")
	await _wait_frames(46)

	# 14 & 15. Gesture: decoy (hand seal -> forward push).
	_vm.play_gesture(&"decoy", 0.5)
	_label.text = "Foxi Yetenek - Kopya (El Mührü)"
	await _wait_frames(10)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("14_vm_decoy_seal.png")

	await _wait_frames(9)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Foxi Yetenek - Kopya (İtiş)"
	await _capture("15_vm_decoy_push.png")
	await _wait_frames(18)

	# 16. Gesture: vanish (mask sweep across face).
	_vm.play_gesture(&"vanish", 0.45)
	_label.text = "Foxi Yetenek - Kayboluş (Maske)"
	await _wait_frames(11)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("16_vm_vanish_mask.png")
	await _wait_frames(20)

	# 17, 18, 19. Gesture: hook (hold at 0.2s -> verify continuous whirl -> release fling).
	_vm.play_gesture(&"hook", 0.6, [], 0.2)
	_label.text = "Foxi Yetenek - Kanca (Çevirme A)"
	await _wait_frames(16)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("17_vm_hook_whirl_a.png")

	await _wait_frames(10)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Foxi Yetenek - Kanca (Çevirme B)"
	await _capture("18_vm_hook_whirl_b.png")

	_vm.release_gesture()
	_label.text = "Foxi Yetenek - Kanca (Fırlatma)"
	await _wait_frames(8)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("19_vm_hook_fling.png")
	await _wait_frames(24)

	# 20 & 21. Gesture: shadow (cross arms -> rip apart).
	_vm.play_gesture(&"shadow", 0.8)
	_label.text = "Foxi Yetenek - Gölge (Çapraz)"
	await _wait_frames(16)
	_vm_camera.rotation = _vm.get_camera_motion()
	await _capture("20_vm_shadow_cross.png")

	await _wait_frames(10)
	_vm_camera.rotation = _vm.get_camera_motion()
	_label.text = "Foxi Yetenek - Gölge (Yırtma)"
	await _capture("21_vm_shadow_rip.png")
	await _wait_frames(28)

	# 22. Faded violet shimmer shader check.
	_vm_camera.rotation = Vector3.ZERO
	_vm.call("set_faded", true)
	_label.text = "Foxi Görüş - Soluk Mor Parıltı"
	await _wait_frames(6)
	await _capture("22_vm_faded_shimmer.png")

	_vm.call("set_faded", false)
	await _wait_frames(3)

	if not _shot_dir.is_empty():
		get_tree().quit()
