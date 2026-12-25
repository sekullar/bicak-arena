extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_guide.tscn
## Character page of the menu and the help during a match. After `--` a folder: saves pictures (needs a window).

var _failures := 0


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	_test_texts()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var menu: Control = main.get_node("Menus/MainMenu")
	var screen: CharacterScreen = menu._screen
	await _wait(0.3)
	await _shot(folder, "menu")
	menu._char_cards[2].pressed.emit()
	_check(menu._selected_character == 2 and not screen.visible, "one press only selects")
	menu._char_cards[2].pressed.emit()
	_check(screen.visible and not menu._content.visible and screen._title.text == "FOXI", "the second opens the page", screen._title.text)
	for index in Match.CHARACTERS.size():
		screen._show(index)
		for slot in 4:
			screen.play(slot)
			await _wait(0.1)
		await _wait(0.6)
		var needed: Vector2 = screen.get_child(0).get_child(0).get_combined_minimum_size()
		_check(needed.x <= 1210.0 and needed.y <= 690.0, "page of %s fits" % Match.CHARACTERS[index].display_name, needed)
		_check(screen._sheet.get_child_count() == (8 if index >= 7 else 9) and screen._studio.model != null, "with model, abilities and combos")
		await _shot(folder, "sayfa%d" % index)
	_press("ui_page_down", true)
	await _wait(0.1)
	_check(screen._character == 0, "goes round", screen._character)
	_press("ui_cancel", true)
	await _wait(0.1)
	_check(not screen.visible and menu._content.visible and menu._selected_character == 2, "Esc goes back and changes nothing")
	menu._guide_btn.pressed.emit()
	screen._step(3)
	screen._choose.pressed.emit()
	_check(not screen.visible and menu._selected_character == 5, "chosen on the page", menu._selected_character)

	main._on_practice_requested("Ben", 5)
	await _wait(0.5)
	var help: HelpPanel = main._help
	_check(not help.visible, "nothing on the screen by itself")
	for index in Match.CHARACTERS.size():
		main.get_node("Match").local_fighter().character = index
		_press("show_help", true)
		await _wait(0.2)
		var height: float = help.get_child(0).size.y
		_check(help.visible and help._sheet.character == index and height < 590.0, "help while H is held", height)
		if index in [1, 2, 5]:
			await _shot(folder, "yardim%d" % index)
		_press("show_help", false)
		await _wait(0.1)
		_check(not help.visible, "gone afterwards")
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_texts() -> void:
	var bad := []
	for index in Match.CHARACTERS.size():
		var rows := CharacterGuide.abilities(index) + CharacterGuide.combos(index)
		if rows.size() != (6 if index >= 7 else 7):
			bad.append(index)
		for row: Array in rows:
			# A forgotten value would leave its placeholder behind.
			if row[0].is_empty() or row[1].length() < 15 or row[1].contains("%d") or row[1].contains("%s") or row[1].contains("%%"):
				bad.append(row)
		for slot in 4:
			print(index, " ", CharacterGuide.cost(index, slot), "  ", rows[slot])
		for i in range(4, rows.size()):
			print("    + ", rows[i])
	_check(bad.is_empty(), "every character is explained", bad)
	_check(CharacterGuide.num(7.5) == "7,5" and CharacterGuide.num(10.0) == "10" and CharacterGuide.percent(0.8) == 20, "numbers")


func _press(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(folder: String, picture: String) -> void:
	if folder.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, picture])


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
