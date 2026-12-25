extends Node3D
## Renders each swing against a target: heavy hit, heavy miss, quick hit, quick miss.
## Pass `-- windy` for the knives. Each swing takes 90 frames at 60 fps.


func _ready() -> void:
	var windy := OS.get_cmdline_user_args().has("windy")
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position.y = 1.6
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	RenderingServer.set_default_clear_color(Color(0.55, 0.8, 0.95))
	var target: CharacterModel = load("res://art/characters/windy_model.tscn").instantiate()
	add_child(target)
	target.position = Vector3(0, 0, -2.4)
	target.rotation.y = PI
	var weapon: ViewmodelBase = load("res://art/weapons/%s_viewmodel.tscn" % ("windy" if windy else "bulli")).instantiate()
	weapon.scale = Vector3.ONE * 0.3
	camera.add_child(weapon)
	for swing: Array in [[true, true], [true, false], [false, true], [false, false]]:
		target.visible = swing[1]
		weapon.play_attack(swing[0])
		var impact := ceili(weapon._get_impact_time(swing[0]) * 60.0)
		for frame in 90:
			await get_tree().process_frame
			camera.rotation = weapon.get_camera_motion()
			if frame == impact and swing[1]:
				weapon.play_impact(0.13 if swing[0] else 0.07)
				target.play_hit(1.0 if swing[0] else 0.5)
	get_tree().quit()
