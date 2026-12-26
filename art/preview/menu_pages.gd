extends Node
## Every page of the menu as pictures. Argument: path without ending.


func _ready() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var menu: Control = main.get_node("Menus/MainMenu")
	await _shoot(path + "_home.jpg", 150)
	menu._open_match(true)
	await _shoot(path + "_match.jpg", 60)
	menu.set_lan_games([{"name": "BoğaGücü", "map": 2, "players": 3, "max": 12, "same_version": true, "address": "10.0.0.2"},
			{"name": "Rüzgar", "map": 1, "players": 12, "max": 12, "same_version": true, "address": "10.0.0.3"}] as Array[Dictionary])
	menu.open_page(menu.Page.JOIN)
	menu.show_message("Bağlanılamadı. Aynı Wi-Fi'da mısınız?", true)
	await _shoot(path + "_join.jpg", 60)
	menu.show_message("", false)
	menu.open_page(menu.Page.CHARACTERS)
	for character in Match.CHARACTERS.size():
		menu._screen.show_character(character)
		menu._select_character(character, false)
		menu._screen.show_ability(character % 4)
		await _shoot(path + "_c%d.jpg" % character, 60)
	get_tree().quit()


func _shoot(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
