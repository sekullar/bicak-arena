extends Node3D
## Time that the bodies of all characters need for one frame, in microseconds, part by part. Works headless too.

const ROUNDS := 600


func _ready() -> void:
	Graphics.set_level(Graphics.HIGH)
	print("BODY %-8s %6s %6s %6s %6s  of that the cape" % ["", "pose", "fx", "bones", "whole"])
	var sum := 0.0
	for stats: CharacterStats in Match.CHARACTERS:
		var model: CharacterModel = (load(stats.model_path) as PackedScene).instantiate()
		add_child(model)
		model.set_motion(5.0, true)
		while not model.is_dressed() or model._fx == null:
			await get_tree().process_frame
		model.set_process(false)
		var delta := 1.0 / 144.0
		var pose := _time(func() -> void: model._apply_pose(delta))
		var fx := _time(func() -> void: model._fx.advance(delta))
		var bones := _time(func() -> void: model._sculpture.follow(delta))
		var body := model._sculpture
		var columns := body._columns
		body._columns = 0
		var bare := _time(func() -> void: body.follow(delta))
		body._columns = columns
		var whole := _time(func() -> void: model._process(delta))
		sum += whole
		print("BODY %-8s %6.0f %6.0f %6.0f %6.0f  %.0f (%d x %d)" % [stats.display_name, pose, fx, bones, whole, bones - bare, columns, body._rows])
		if columns > 0:
			var still := Transform3D.IDENTITY
			print("BODY    step %.0f, bodies %.0f, frame %.0f, one pose %.1f" % [_time(func() -> void: body._swing(still, Basis.IDENTITY)),
					_time(func() -> void: body._collect_bodies(still, still, still)), _time(func() -> void: body._cloth_frame(body._rest, 0, 0)),
					_time(func() -> void: body.set_bone_pose(0, still))])
		model.queue_free()
	print("BODY all nine %.0f" % sum)
	get_tree().quit()


func _time(what: Callable) -> float:
	var start := Time.get_ticks_usec()
	for i in ROUNDS:
		what.call()
	return (Time.get_ticks_usec() - start) / float(ROUNDS)
