extends Node3D
## First-person cuts of Hanz as numbered pictures, 60 for every second. After `--`: folder, folder of the clips,
## `old` or `new`, step between pictures.

const ClipSource := preload("res://art/preview/clip_source.gd")
const CUTS := [[0.5, false], [0.95, false], [1.4, false], [1.85, false], [3.1, true], [4.9, false], [5.35, false]]
const LENGTH := 6.4
## Single cuts to choose from: clip, speed before and after the hit, how much the eyes turn along, seconds until the
## blade comes back, heavy.
const SINGLE := {
	"chop": ["2H_Melee_Attack_Chop", 1.5, 1.1, 0.4, 0.40, true],
	"slice": ["2H_Melee_Attack_Slice", 1.4, 1.1, 0.5, 0.36, true],
	"stab": ["2H_Melee_Attack_Stab", 1.5, 1.1, 0.4, 0.34, true],
	"diagonal": ["1H_Melee_Attack_Slice_Diagonal", 1.5, 1.15, 0.5, 0.30, false],
	"level": ["1H_Melee_Attack_Slice_Horizontal", 1.5, 1.15, 0.5, 0.30, false],
	"axe": ["TreeChopping_Loop", 1.3, 1.0, 0.4, 0.34, true],
}


func _ready() -> void:
	Engine.max_fps = 16
	var arguments := OS.get_cmdline_user_args()
	get_window().size = Vector2i(960, 540)
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position = Vector3(0, 1.6, 12)
	add_child(camera)
	var weapon: ViewmodelBase
	if arguments[2] == "old":
		weapon = load("res://art/weapons/hanz_viewmodel.tscn").instantiate()
	elif arguments[2] == "kata":
		weapon = load("res://art/preview/clip_view_kata.gd").new()
	elif arguments[2] == "drawn":
		weapon = load("res://art/preview/clip_view_drawn.gd").new()
	else:
		weapon = load("res://art/preview/clip_view_hanz.gd").new()
		for path: String in DirAccess.get_files_at(arguments[1]):
			if path.ends_with(".glb"):
				weapon.sources.append(ClipSource.new(arguments[1] + "/" + path, self))
	weapon.scale = Vector3.ONE * 0.3
	camera.add_child(weapon)
	weapon.set_process(false)
	for i in 30:
		weapon._process(1.0 / 60.0)
	for i in 10:
		await get_tree().process_frame
	var cuts: Array = CUTS
	var length := LENGTH
	if arguments[2] == "plus":
		weapon.plus = true
	elif arguments[2] == "kata":
		cuts = [[0.4, false], [0.82, false], [1.24, false], [2.7, true], [4.3, false]]
		length = 5.7
	elif SINGLE.has(arguments[2]):
		weapon.only = SINGLE[arguments[2]]
		cuts = [[0.25, weapon.only[5]], [0.25 + (1.3 if weapon.only[5] else 1.0), weapon.only[5]]]
		length = 2.8 if weapon.only[5] else 2.2
	for frame in roundi(length * 60.0):
		for cut: Array in cuts:
			if frame == roundi(cut[0] * 60.0):
				weapon.play_attack(cut[1])
		weapon._process(1.0 / 60.0)
		camera.rotation = weapon.get_camera_motion()
		if arguments[2] in ["plus", "drawn", "kata"]:
			# The view narrows into the blow and opens again.
			var past: float = weapon._attack_time - weapon._get_impact_time(weapon._attack_heavy) if weapon._attack_active else 9.0
			camera.fov = 95.0 - (10.0 if weapon._attack_heavy else 6.0) * (exp(-pow(past / 0.05, 2.0)) if past < 0.0 else exp(-past * 8.0))
		if frame % int(arguments[3]) == 0:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [arguments[0], arguments[2], frame], 0.92)
	get_tree().quit()
