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
	_check(menu._page == menu.Page.HOME and not screen.visible, "starts on the first page")
	menu.open_page(menu.Page.CHARACTERS)
	await _wait(0.3)
	screen.tiles[2].pressed.emit()
	_check(menu._selected_character == 2 and screen._title.text == "FOXI" and screen.tiles[2].chosen, "a face chooses", screen._title.text)
	for index in Match.CHARACTERS.size():
		screen.pick(index)
		var icons := {}
		for slot in 4:
			screen.show_ability(slot)
			menu.play(slot)
			icons[AbilityIcons.of(index, slot).resource_path] = true
			await _wait(0.1)
			var text: Label = screen._ability_text
			_check(text.size.y <= text.custom_minimum_size.y + 1.0, "text of ability %d fits" % slot, text.size.y)
		await _wait(0.5)
		var end: float = screen._right.position.y + screen._right.get_combined_minimum_size().y
		_check(end <= screen.tiles[0].global_position.y - 4.0, "page of %s fits" % Match.CHARACTERS[index].display_name, end)
		_check(screen._right.size.x <= 413.0 and screen._left.size.x <= 341.0, "also sideways", [screen._right.size.x, screen._left.size.x])
		_check(icons.size() == 4 and screen._combos.get_child_count() == CharacterGuide.combos(index).size() and menu._stage.model != null,
				"with model, symbols and combos")
		await _shot(folder, "sayfa%d" % index)
	_press("ui_page_down", true)
	await _wait(0.1)
	_check(menu._selected_character == 0, "goes round", menu._selected_character)
	screen.step(5)
	_press("ui_cancel", true)
	await _wait(0.1)
	_check(not screen.visible and menu._page == menu.Page.HOME and menu._selected_character == 5, "Esc goes back with the choice")
	menu._name_input.text = "  "
	menu._open_match(false)
	menu._start.pressed.emit()
	_check(menu._page == menu.Page.HOME and menu._message_panel.visible and not main.get_node("Match").active, "without a name back to the name")
	menu._name_input.text = "Ben"
	for page in 4:
		menu.open_page(page)
		await _wait(0.1)
		var column: Control = menu._pages[page].get_child(0)
		var needed: float = column.offset_top + column.get_combined_minimum_size().y - column.offset_bottom
		_check(needed <= 720.0, "page %d fits the window" % page, needed)
	menu.set_busy(true)
	_check(screen.tiles[0].disabled and menu._start.disabled and menu._back.disabled, "nothing to press while connecting")
	menu.set_busy(false)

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
