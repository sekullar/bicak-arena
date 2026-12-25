extends "res://art/preview/kit_preview.gd"
## The three quick cuts of Foxi in a row, at the real attack rate. After `--`: folder.

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	await _begin(2)
	await _setup(Vector3(0.6, 0, -30), 0.0)
	for cut in 3:
		_main.get_node("LocalPlayer").play_swing(false)
		await _capture("cut%d" % cut, [0.034, 0.084, 0.134, 0.234])
		await _wait(0.15 if cut < 2 else 0.12)
	await _capture("home", [0.05])
	get_tree().quit()
