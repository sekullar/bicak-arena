extends Node3D
## Both sides of character models on neutral ground. After `--`: output file, model names.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var map := ArenaMap.new()
	add_child(map)
	for i in arguments.size() - 1:
		for side in 2:
			var model: CharacterModel = load("res://art/characters/%s_model.tscn" % arguments[i + 1]).instantiate()
			add_child(model)
			model.position = Vector3((i * 2 + side - (arguments.size() - 2)) * 1.7, 0, 0)
			model.rotation.y = PI * 0.85 + side * PI
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 1.3, 1.6 + 1.15 * arguments.size())
	camera.fov = 55 if arguments.size() > 2 else 40
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(arguments[0])
	get_tree().quit()
