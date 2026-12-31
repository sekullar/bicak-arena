extends Node3D
## The wolf in full light from the side and front: at rest and in its hardest poses.
## godot --path . res://art/preview/wolf_pose.tscn -- FOLDER


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.35, 0.38, 0.42)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.position = Vector3(5.2, 1.2, 0)
	await get_tree().process_frame
	for pose: String in ["rest", "run", "windup", "flight", "maul", "roar"]:
		var creature := HorrorCreature.new(true)
		add_child(creature)
		creature.mauling = pose == "maul"
		creature.roaring = pose == "roar"
		for i in 40:
			creature.speed = 8.0 if pose == "run" else 0.0
			if pose == "windup":
				creature.pounce = 0.25
			elif pose == "flight":
				creature.pounce = 0.57
			await get_tree().process_frame
		for view: Array in [["side", Vector3(5.2, 1.2, 0)], ["front", Vector3(1.6, 1.4, -3.6)]]:
			camera.position = view[1]
			camera.look_at(Vector3(0, 0.95, 0))
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [folder, pose, view[0]])
		creature.queue_free()
	get_tree().quit()
