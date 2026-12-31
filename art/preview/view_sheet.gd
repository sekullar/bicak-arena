extends Node3D
## First-person blows of some characters, one row each. After `--`: folder, names.


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 80.0
	camera.position = Vector3(0, 1.6, 0)
	camera.make_current()
	for key in words.slice(1):
		var path := "res://art/weapons/%s_viewmodel.tscn" % key
		var view: Node3D = load(path).instantiate()
		camera.add_child(view)
		view.set_process(false)
		for job in [[0, false, false], [2, false, false], [4, false, false], [4, false, true], [0, true, false], [0, true, true]]:
			view.play_attack(job[1])
			view._cut = job[0]
			view._attack_hand = 1
			var impact: float = view._get_impact_time(job[1])
			var hit := false
			var time := 0.0
			for shot in 10:
				var until: float = impact * [0.0, 0.5, 1.0][shot] if shot < 3 else impact + [0.05, 0.1, 0.18, 0.27, 0.36, 0.5, 0.7][shot - 3]
				while time < until:
					view._process(1.0 / 120.0)
					time += 1.0 / 120.0
					if job[2] and not hit and time >= impact:
						hit = true
						view.play_impact(0.0)
				for i in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d%s%s_%02d.png" % [words[0], key, job[0], "h" if job[1] else "q", "x" if job[2] else "m", shot])
			for i in 60:
				view._process(1.0 / 60.0)
		view.free()
	get_tree().quit()
