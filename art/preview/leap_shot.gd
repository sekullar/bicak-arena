extends Node3D
## The wolf's leap from the side, moved as the game moves it, and the other monsters close up in white light.
## godot --path . --fixed-fps 60 res://art/preview/leap_shot.tscn -- FOLDER [leap|skin]

var folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.35
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	add_child(ground)
	var camera := Camera3D.new()
	add_child(camera)
	if args.size() < 2 or args[1] == "leap":
		await _leap(camera)
	if args.size() < 2 or args[1] == "skin":
		await _skin(camera)
	if args.size() < 2 or args[1] == "skin":
		# The longest the arm gets.
		var arm := HorrorLongArm.new()
		add_child(arm)
		camera.fov = 60.0
		for i in 3:
			arm.lay(Vector3(0, 1.4, 0), Vector3(19.5, 1.3, 0), 0.02)
			await get_tree().process_frame
		for view: Array in [["arm_side", Vector3(9, 2.5, 10), Vector3(9.5, 1, 0)], ["arm_end", Vector3(21.5, 1.6, 0.8), Vector3(12, 1.2, 0)]]:
			camera.look_at_from_position(view[1], view[2])
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/skin_%s.png" % [folder, view[0]])
	get_tree().quit()


func _leap(camera: Camera3D) -> void:
	camera.fov = 40.0
	var wolf := HorrorCreature.new(true, HorrorRules.Kind.WOLF)
	add_child(wolf)
	wolf.heading = Vector3.RIGHT
	wolf.global_position = Vector3(-7, 0, 0)
	# Running in, the crouch, the flight and the landing.
	var speed: float = load("res://horror/horror.gd").POUNCE_SPEED
	var shot := 0
	var total := HorrorCreature.WINDUP + HorrorCreature.FLIGHT + HorrorCreature.LAND + 0.4
	for i in 60:
		wolf.speed = 0.0
		await get_tree().process_frame
	wolf.pounce = 0.0
	var t := 0.0
	while t < total:
		var flying := t > HorrorCreature.WINDUP and t < HorrorCreature.WINDUP + HorrorCreature.FLIGHT
		if flying:
			wolf.global_position.x += speed / 60.0
		wolf.speed = speed if flying else 0.0
		var middle := wolf.global_position.x
		camera.look_at_from_position(Vector3(middle + 0.3, 1.2, 5.2), Vector3(middle + 0.3, 0.9, 0))
		await RenderingServer.frame_post_draw
		if int(t * 60.0 + 0.01) % 3 == 0:
			get_viewport().get_texture().get_image().save_png("%s/leap_%02d.png" % [folder, shot])
			shot += 1
		t += 1.0 / 60.0
	wolf.queue_free()


func _skin(camera: Camera3D) -> void:
	camera.fov = 30.0
	# 3: a survivor.
	for kind: int in [HorrorRules.Kind.WITCH, HorrorRules.Kind.MIMIC, 3]:
		var it := HorrorCreature.new(kind < 3, kind % 3)
		add_child(it)
		it.heading = Vector3.BACK
		await get_tree().create_timer(1.0).timeout
		for view: Array in [["body", 1.0, 4.6], ["chest", 1.3, 2.0], ["face", 0.0, 1.0], ["back", 1.1, -2.6]]:
			var face: Vector3 = it.joint("head").origin + Vector3.UP * 0.08
			var at := Vector3(0, view[1], 0) if view[1] > 0.0 else face
			camera.look_at_from_position(at + Vector3(0.25, 0.05, view[2]), at)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/skin_%d_%s.png" % [folder, kind, view[0]])
		it.queue_free()
