extends Node3D
## Takes the pictures of the map cards. Run with BICAK_GRAFIK=yuksek at 1280x720. Argument: output folder.

## Per map: eye and target.
const VIEWS: Array = [
	[Vector3(-17, 6.5, 19), Vector3(3, 0.5, -4)],
	[Vector3(-15, 7.5, 21), Vector3(3, 2.5, -6)],
	[Vector3(-13, 6.0, 19), Vector3(3, 2.0, -8)],
	[Vector3(-15, 7.0, 20), Vector3(3, 2.5, -8)],
]


func _ready() -> void:
	var camera := Camera3D.new()
	camera.fov = 70.0
	add_child(camera)
	camera.make_current()
	for i in MapList.MAPS.size():
		var map: Node3D = (load(MapList.MAPS[i].scene) as PackedScene).instantiate()
		add_child(map)
		camera.look_at_from_position(VIEWS[i][0], VIEWS[i][1])
		for frame in 100:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		picture.save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], (MapList.MAPS[i].preview as String).get_base_dir().get_file()])
		map.queue_free()
		await get_tree().process_frame
	get_tree().quit()
