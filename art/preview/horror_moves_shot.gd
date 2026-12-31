extends Node3D
## Movements of the horror mode as still sheets: blows, falls and crawling of a survivor, claws and roar of the wolf,
## claw marks on a wall. godot --path . --fixed-fps 30 res://art/preview/horror_moves_shot.tscn -- FOLDER

var _folder := ""
var _camera := Camera3D.new()


func _ready() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.20, 0.21, 0.24)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 1.0, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(20, 20)
	add_child(floor_)
	_camera.fov = 40
	add_child(_camera)
	_camera.look_at_from_position(Vector3(4.6, 1.5, -2.2), Vector3(0, 0.95, 0))
	await _run("hit", false, func(c: HorrorCreature) -> void: c.hurt = 0.0, 24)
	await _run("gut", false, func(c: HorrorCreature) -> void: c.hurt_kind = "hit_gut"; c.hurt = 0.0, 24)
	await _run("dead", false, func(c: HorrorCreature) -> void: c.dead = true, 66)
	await _run("crawl", false, func(c: HorrorCreature) -> void: c.prone = true; c.speed = 0.8, 60)
	await _run("look", false, func(_c: HorrorCreature) -> void: pass, 150)
	await _run("swipe", true, func(c: HorrorCreature) -> void: c.swipe = 0.0, 18)
	await _run("roar", true, func(c: HorrorCreature) -> void: c.cry = 0.0, 78)
	floor_.hide()
	var map := HorrorMap.new()
	add_child(map)
	var spot := HorrorMap.places("L")[0] + Vector3.UP * 1.2
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		await get_tree().physics_frame
		await get_tree().physics_frame
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + way * 6.0, 1))
		if hit.is_empty() or hit.position.distance_to(spot) > 3.0:
			continue
		_camera.look_at_from_position(spot + way.rotated(Vector3.UP, 0.5) * -0.6, hit.position)
		map.scratch(hit.position, hit.normal, 0.5)
		for i in 9:
			await get_tree().process_frame
			if i in [1, 4, 8]:
				await _save("wall_%02d" % i)
		break
	print("lamp ", map.burst_lamp(spot + Vector3.BACK * 6.0, Vector3.FORWARD), map.burst_lamp(spot + Vector3.RIGHT * 6.0, Vector3.LEFT))
	get_tree().quit()


func _run(name_: String, wolf: bool, start: Callable, frames: int) -> void:
	var creature := HorrorCreature.new(wolf)
	add_child(creature)
	for i in 25:
		await get_tree().process_frame
	start.call(creature)
	for i in frames:
		await get_tree().process_frame
		if i % (frames / 6) == 1:
			await _save("%s_%03d" % [name_, i])
	creature.queue_free()
	await get_tree().process_frame


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name_])
