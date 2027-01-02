extends Node3D
## How far capes fly, as numbers and pictures from behind. After `--`: folder, `film` or `count`, names.

## Name, pace forwards, move, seconds.
const JOBS := [["stand", 0.0, "", 1.5], ["menu", 0.0, "quick", 2.6], ["heavy", 0.0, "heavy", 1.4], ["run", 7.0, "", 1.5], ["runhit", 7.0, "quick", 1.6], ["stop", -7.0, "", 1.0],
		["jump", 5.0, "jump", 1.1], ["turn", 0.0, "turn", 1.0], ["slide", 20.0, "", 0.6]]
const STEP := 1.0 / 60.0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var film := words[1] == "film"
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	var camera := Camera3D.new()
	if film:
		var studio := MenuStage.build(load("res://art/characters/hanz_model.tscn"), Color(0.16, 0.46, 1.0))
		studio.model.free()
		add_child(studio.root)
	add_child(camera)
	camera.fov = 30.0
	camera.make_current()
	for name_ in words.slice(2):
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % name_).instantiate()
		var carrier := Node3D.new()
		add_child(carrier)
		carrier.add_child(model)
		model.set_process(false)
		while model._sculpture == null:
			model._process(0.001)
			await get_tree().process_frame
		for job in JOBS:
			var body := model._sculpture
			model.reset_pose()
			carrier.position = Vector3.ZERO
			carrier.rotation = Vector3.ZERO
			model.set_motion(0.0, true)
			for i in 60:
				model._process(STEP)
			var most := 0.0
			var total := 0.0
			var high := 0
			var steps := int(job[3] / STEP)
			var up := 0.0
			for i in steps:
				var t := i * STEP
				var pace: float = job[1]
				if pace < 0.0:
					pace = -pace if t < 0.4 else 0.0
				var ground := true
				if job[2] == "jump":
					up = 5.2 - 15.0 * t
					carrier.position.y = maxf(5.2 * t - 7.5 * t * t, 0.0)
					ground = t > 0.02 and carrier.position.y <= 0.0
				if job[2] == "turn":
					carrier.rotation.y = PI * clampf((t - 0.2) / 0.15, 0.0, 1.0)
				model.set_motion(pace, ground)
				carrier.position -= Vector3(0.0, 0.0, pace * STEP)
				if job[2] == "quick" and i % 39 == 5 or job[2] == "heavy" and i == 5:
					model.play_attack(job[2] == "heavy")
				model._process(STEP)
				var worst := 0.0
				for c in body._columns:
					var hang := body._points[c * body._rows + body._rows - 1] - body._points[c * body._rows]
					worst = maxf(worst, rad_to_deg(hang.angle_to(Vector3.DOWN)))
				most = maxf(most, worst)
				total += worst
				high += int(worst > 50.0)
				if film and i % 8 == 4:
					var eye := carrier.position * Vector3(1, 0, 1)
					camera.look_at_from_position(eye + Vector3(-2.6, 1.55, 3.0), eye + Vector3(0, 0.95, 0))
					for k in 2:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%s_%02d.png" % [words[0], name_, job[0], i / 8])
			print("CAPE %-6s %-7s most %3.0f  mean %3.0f  over 50 deg %3.0f %%" % [name_, job[0], most, total / steps, 100.0 * high / steps])
		carrier.free()
	get_tree().quit()
