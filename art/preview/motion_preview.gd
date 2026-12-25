extends "res://art/preview/kit_preview.gd"
## Rest, sprint, turning, landing, cuts and inspection of a weapon. After `--`: folder, character numbers.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	for argument in OS.get_cmdline_user_args().slice(1):
		await _show(int(argument))
	get_tree().quit()


func _show(character: int) -> void:
	await _begin(character)
	await _setup(Vector3(0.6, 0, -30), 0.0)
	var local := _main.get_node("LocalPlayer") as LocalPlayer
	var tag := "%d_" % character
	await _capture(tag + "a_rest", [0.1])
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _capture(tag + "b_sprint", [0.7, 0.85, 1.0])
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _setup(Vector3(0.6, 0, -30), 0.0)
	await _wait(0.5)
	for cut in 3:
		local.play_swing(false)
		await _capture(tag + "c_cut%d" % cut, [0.02, 0.1, 0.18] if character in [0, 4, 5, 6] else [0.06, 0.12, 0.16, 0.2, 0.25, 0.32, 0.45, 0.58])
		await _wait(0.45)
	await _wait(0.6)
	if character == 1:
		var weapon: ViewmodelBase = local._viewmodel
		local.play_swing(true)
		await _capture(tag + "ca_heavy", [0.12, 0.26, 0.34, 0.39, 0.43, 0.48, 0.58, 0.72, 0.88, 1.05, 1.2])
		await _wait(0.6)
		for heavy: bool in [false, true]:
			local.play_swing(heavy)
			await _wait(weapon._get_impact_time(heavy))
			weapon.play_impact(0.07)
			await _capture(tag + "cb_hit_%s" % heavy, [0.02, 0.10, 0.18, 0.28, 0.42])
			await _wait(1.2)
	local.inspect_weapon()
	var times: Array = []
	for i in 20:
		times.append(0.15 + i * 0.165)
	await _capture(tag + "d_look", times)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
