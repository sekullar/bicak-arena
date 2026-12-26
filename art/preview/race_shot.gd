extends Node
## The weapon race and the settings of the menu, as pictures. Argument: path without ending.


func _ready() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var menu: Control = main.get_node("Menus/MainMenu")
	menu._open_match(true)
	menu._select_mode(Match.Mode.RACE, false)
	await _shoot(path + "_match.jpg", 90)
	menu.open_page(menu.Page.HOME)
	menu.settings_requested.emit()
	await _shoot(path + "_settings.jpg", 40)
	main._close_pause()
	await _shoot(path + "_home.jpg", 40)
	main._on_practice_requested("Sen", 0, 0)
	var game: Match = main.get_node("Match")
	game.bots_frozen = true
	await _shoot(path + "_start.jpg", 120)
	if OS.get_cmdline_user_args().has("speed"):
		await _measure(game)
		return
	for step in 2:
		game.fighters[-1 - step].protected_until = 0.0
		game.hurt(game.fighters[-1 - step], game.local_fighter(), 1000, Vector3.ZERO)
		await _shoot(path + "_step%d.jpg" % step, 90)
	get_tree().quit()


## Longest frame around every change.
func _measure(game: Match) -> void:
	for step in 8:
		for id: int in [game.local_fighter().id, -1]:
			var fighter: Fighter = game.fighters[id]
			fighter.kills = step + 1
			fighter.next_character = game.race_character(step + 1)
			var longest := 0.0
			var before := Time.get_ticks_usec()
			for i in 40:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				longest = maxf(longest, (now - before) / 1000.0)
				before = now
			print("CHANGE %s %s %.1f ms" % ["own" if id > 0 else "other", fighter.stats.display_name, longest])
	get_tree().quit()


func _shoot(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
