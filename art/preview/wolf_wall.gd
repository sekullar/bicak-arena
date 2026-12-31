## The wolf held to a wall and to a ceiling, with the surface drawn:
## godot --path . res://art/preview/wolf_wall.tscn -- FOLDER
extends Node3D


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.35, 0.38, 0.42)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.8
	add_child(world)
	var camera := Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	# name, up of the surface, heading, where the camera stands
	for shot: Array in [["wall_run", Vector3.BACK, Vector3.LEFT, Vector3(0.3, 2.2, 4.5)],
			["wall_side", Vector3.BACK, Vector3.LEFT, Vector3(-5.0, 0.3, 0.6)],
			["wall_up", Vector3.BACK, Vector3.UP, Vector3(3.0, 1.0, 3.5)],
			["ceiling_side", Vector3.DOWN, Vector3.LEFT, Vector3(0.3, -0.6, 5.0)]]:
		var creature := HorrorCreature.new(true)
		add_child(creature)
		creature.surface = shot[1]
		creature.heading = shot[2]
		creature.snap()
		var sheet := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(4.0, 0.04, 4.0)
		sheet.mesh = slab
		var up: Vector3 = shot[1]
		sheet.position = -up * 0.03
		sheet.quaternion = Quaternion(Vector3.UP, up) if up != Vector3.DOWN else Quaternion(Vector3.RIGHT, PI)
		add_child(sheet)
		for i in 40:
			creature.speed = 8.0 if shot[0] == "wall_run" else 1.5
			await get_tree().process_frame
		camera.position = shot[3]
		camera.look_at(up * 0.6)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, shot[0]])
		creature.queue_free()
		sheet.queue_free()
	get_tree().quit()
