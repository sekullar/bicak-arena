extends "res://art/preview/swing_sheet.gd"
## One first-person movement as numbered pictures, 60 for every second. After `--`: folder, weapon name,
## movement as in swing_sheet.gd or `chain`, seconds.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position = Vector3(0, 1.6, 12)
	add_child(camera)
	get_window().size = Vector2i(960, 540)
	var weapon: ViewmodelBase = load("res://art/weapons/%s_viewmodel.tscn" % arguments[1]).instantiate()
	weapon.scale = Vector3.ONE * 0.3
	camera.add_child(weapon)
	weapon.set_process(false)
	_begin(weapon, "idle" if arguments[2] == "chain" else arguments[2])
	for i in roundi(float(arguments[3]) * 60.0):
		# A chain of cuts, as fast as they follow each other.
		if arguments[2] == "chain" and i % 26 == 0 and i < 26 * 6:
			weapon.play_attack(false)
		_run(weapon, 1.0 / 60.0)
		camera.rotation = weapon.get_camera_motion()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [arguments[0], i], 0.92)
	get_tree().quit()
