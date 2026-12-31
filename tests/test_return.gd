extends Node3D
## After a blow nobody snaps back into the stance: the hands never move faster on the way back than in a calm
## movement, standing or running, and end up where they were.

const STEP := 1.0 / 60.0
## Metres per second of a hand against the body, once the strike itself is over.
const CALM := 9.0
const AFTER := 0.22

var _failed := false


func _ready() -> void:
	while not ClipPlayer.ensure_loaded():
		await get_tree().process_frame
	for key: String in ClipPlayer.CAST:
		var wanted: Array = [ClipPlayer.CAST[key].stance, "Jog_Fwd_Loop", "Sprint_Loop"]
		for blow: Array in ClipPlayer.CAST[key].blows:
			wanted.append(blow[0])
		for clip: String in wanted:
			if ClipPlayer.source_for(clip) == null:
				_failed = true
				print("FAIL %s has no recording %s" % [key, clip])
	for stats: CharacterStats in Match.CHARACTERS:
		var key := stats.display_name.to_lower()
		var model: ActingModel = load("res://art/characters/%s_model.tscn" % key).instantiate()
		add_child(model)
		model.set_process(false)
		for running: bool in [false, true]:
			var line := ""
			for blow in 3:
				line += _follow(model, key, blow, running)
			print("%s %s:%s" % [key, "runs" if running else "stands", line])
		model.free()
	print("return tests %s" % ("FAILED" if _failed else "passed"))
	get_tree().quit(1 if _failed else 0)


func _follow(model: ActingModel, key: String, blow: int, running: bool) -> String:
	model.reset_pose()
	model.set_motion(8.0 if running else 0.0, true)
	for i in 90:
		model._process(STEP)
	# The arms swing in a run too, those of the big ones fast.
	var own := 0.0
	var last := _hands(model)
	for i in 90:
		model._process(STEP)
		var here := _hands(model)
		own = maxf(own, maxf(here[0].distance_to(last[0]), here[1].distance_to(last[1])) / STEP)
		last = here
	var most := maxf(CALM, own * 1.15)
	model.play_attack(blow == 2)
	model.set("_clip_blow", blow if blow < 2 else 0)
	var impact := model._get_attack_impact(blow == 2)
	var before := _hands(model)
	var fastest := 0.0
	var moment := 0.0
	var time := 0.0
	for i in 120:
		model._process(STEP)
		time += STEP
		var now := _hands(model)
		for side in 2:
			var pace := now[side].distance_to(before[side]) / STEP
			if time > impact + AFTER and pace > fastest:
				fastest = pace
				moment = time - impact
		before = now
	if fastest > most:
		_failed = true
	return "  %s%.1f m/s at %.2f" % ["FAIL " if fastest > most else "", fastest, moment]


## Both hands in the frame of the hips.
func _hands(model: ActingModel) -> PackedVector3Array:
	var found := PackedVector3Array()
	for side in 2:
		var arm := model._right_arm if side == 1 else model._left_arm
		var forearm := model._right_forearm if side == 1 else model._left_forearm
		found.append(model._torso.transform * arm.transform * forearm.transform * Vector3(0.0, -model._lower, 0.0))
	return found
