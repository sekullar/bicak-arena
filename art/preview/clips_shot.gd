extends Node3D
## Survivors and the wolf as the game draws them, through every movement that uses a clip.
## godot --path . --fixed-fps 30 res://art/preview/clips_shot.tscn -- FOLDER

const SCENES := [
	["idle", false, 0.0, {}], ["walk", false, 1.5, {}], ["run", false, 3.2, {}], ["sprint", false, 7.0, {}],
	["crouch", false, 1.5, {"crouched": true}], ["hit", false, 0.0, {"hurt": 0.0}], ["dead", false, 0.0, {"prone": true, "dead": true}],
	["downed", false, 0.0, {"prone": true}],
	["wolf_stand", true, 0.0, {}], ["wolf_walk", true, 2.0, {}], ["wolf_run", true, 4.8, {}], ["wolf_gallop", true, 9.2, {}],
	["wolf_leap", true, 9.2, {"pounce": 0.0}], ["wolf_strike", true, 0.0, {"swipe": 0.0}],
]


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.22, 0.24, 0.27)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(20, 20)
	add_child(floor_)
	var camera := Camera3D.new()
	camera.fov = 34
	add_child(camera)
	camera.look_at_from_position(Vector3(4.6, 1.3, -0.8), Vector3(0, 0.75, 0))
	for scene: Array in SCENES:
		var creature := HorrorCreature.new(scene[1])
		add_child(creature)
		creature.speed = scene[2]
		for i in 45:
			# One-off moves start once the figure has settled.
			if i == 24:
				for key: String in scene[3]:
					creature.set(key, scene[3][key])
			creature.speed = scene[2]
			await get_tree().process_frame
			if i >= 28 and (i - 28) % 3 == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [folder, scene[0], (i - 28) / 3])
		creature.queue_free()
		await get_tree().process_frame
	get_tree().quit()
