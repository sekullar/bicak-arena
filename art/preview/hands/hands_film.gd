extends Node3D
## First-person cuts of a character as numbered pictures, 60 for every second. After `--`: folder, name, `old` or
## `new`, step between pictures.

const QUICK := {"bulli": 0.75, "fismo": 0.65, "foxi": 0.62}
const HEAVY_SECONDS := 1.5


func _ready() -> void:
	Engine.max_fps = 16
	var arguments := OS.get_cmdline_user_args()
	get_window().size = Vector2i(854, 480)
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position = Vector3(0, 1.6, 12)
	add_child(camera)
	var weapon: ViewmodelBase
	if arguments[2] == "old":
		weapon = load("res://art/weapons/%s_viewmodel.tscn" % arguments[1]).instantiate()
	else:
		weapon = load("res://art/preview/hands/%s.gd" % arguments[1]).new()
	weapon.scale = Vector3.ONE * 0.3
	camera.add_child(weapon)
	weapon.set_process(false)
	for i in 60:
		weapon._process(1.0 / 60.0)
	for i in 10:
		await get_tree().process_frame
	var pause: float = QUICK.get(arguments[1], 0.52)
	var cuts := {}
	for i in 3:
		cuts[roundi((0.3 + pause * i) * 60.0)] = false
	var heavy := roundi((0.3 + pause * 3.0 + 0.35) * 60.0)
	cuts[heavy] = true
	print("HEAVY ", heavy, " PAUSE ", roundi(pause * 60.0))
	for frame in heavy + roundi(HEAVY_SECONDS * 60.0):
		if cuts.has(frame):
			weapon.play_attack(cuts[frame])
		weapon._process(1.0 / 60.0)
		camera.rotation = weapon.get_camera_motion()
		if frame % int(arguments[3]) == 0:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%04d.jpg" % [arguments[0], arguments[1], arguments[2], frame], 0.92)
	get_tree().quit()
