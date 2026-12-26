extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_flow.tscn
## Presses the real menu buttons. Exit code is the failure count.

var _failures := 0


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	if not main.has_method("_leave"):
		print("FAIL  main script does not compile")
		get_tree().quit(1)
		return
	add_child(main)
	var game: Match = main.get_node("Match")
	var menu: Control = main.get_node("Menus/MainMenu")
	var name_field: LineEdit = menu._name_input
	await _wait(5)
	_check(menu.visible and game.local_fighter() == null, "starts in the menu")

	_test_sensitivity(main)
	menu._kills_box.value = 25
	menu._minutes_box.value = 3
	await _wait(3)
	name_field.text = "Deneme"
	for round_ in 2:
		_press(menu, "Antrenman")
		_press(menu, "Antrenmana gir")
		await _wait(30)
		_check(not menu.visible and game.fighters.size() == 4, "practice starts", game.fighters.size())
		_check(game.local_fighter() != null and game.local_fighter().player_name == "Deneme", "name is used")
		_press(main.get_node("Menus/Pause"), "Menüye dön")
		await _wait(10)
		_check(menu.visible and game.fighters.is_empty(), "leaves to the menu")

	_press(menu, "Oyun Kur")
	_press(menu, "Oyunu başlat")
	await _wait(30)
	_check(multiplayer.multiplayer_peer is ENetMultiplayerPeer and game.fighters.size() == 1, "hosting starts")
	_check(game.warmup and not main.get_node("Abilities").dev_mode, "waits for friends, without dev mode")
	_check(game.kills_to_win == 25 and is_equal_approx(game.time_left, 180.0), "rules from the menu", [game.kills_to_win, game.time_left])
	var left := game.time_left
	var friend := game._admit(77, "Deneme", 1)
	_check(friend.player_name == "Deneme 2", "same name gets a number", friend.player_name)
	friend.kills = 30
	await _wait(60)
	_check(game.time_left == left and not game.over, "clock stands still")
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	await _wait(30)
	_check(not game.warmup and game.time_left < left and friend.kills == 0, "Enter starts from zero", game.time_left)
	_press(main.get_node("Menus/Pause"), "Menüye dön")
	await _wait(10)
	_check(multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "hosting stops")
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_sensitivity(main: Node) -> void:
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var pause: PauseMenu = main.get_node("Menus/Pause")
	var turned: Array[float] = []
	for value: float in [1.0, 2.0]:
		pause.sensitivity_number.value = value
		local._yaw = 0.0
		local.turn_view(Vector2(-100, 0))
		turned.append(local._yaw)
	_check(is_equal_approx(local.sensitivity, 2.0) and is_equal_approx(pause.sliders.Sensitivity.value, 2.0), "number and slider are one", local.sensitivity)
	_check(is_equal_approx(turned[0], 0.22) and is_equal_approx(turned[1], 0.44), "twice as sensitive turns twice as far", turned)
	var path := "user://test_kontrol.cfg"
	local.save_settings(path)
	local.set_sensitivity(1.0)
	local.load_settings(path)
	_check(is_equal_approx(local.sensitivity, 2.0), "is kept", local.sensitivity)
	DirAccess.remove_absolute(path)
	local.load_settings(path)
	_check(is_equal_approx(local.sensitivity, 1.0), "normal without a file", local.sensitivity)


func _press(root: Node, text: String) -> void:
	for button: Button in root.find_children("*", "Button", true, false):
		if button.text.to_lower() == text.to_lower():
			_check(not button.disabled, "button enabled: " + text)
			button.pressed.emit()
			return
	_check(false, "button exists: " + text)


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
