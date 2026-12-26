extends Node
## The interface in a real practice match, as pictures. Arguments: path without ending, number of the map, character.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("RüzgarGülü", int(arguments[2]), int(arguments[1]))
	var game: Match = main.get_node("Match")
	var hud: Node = main.get_node("Hud")
	var me := game.local_fighter()
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
	await _wait(150)
	hud.add_kill("RüzgarGülü", "BoğaGücü")
	hud.add_kill("ŞimşekÇocuk", "ÖfkeliBıçak")
	await _wait(30)
	await _shoot(arguments[0] + "_calm.jpg")
	main.get_node("Abilities").dev_mode = false
	me.health = 27
	me.shield = 20
	game.fighter_damaged.emit(me, game.fighters[-1], Vector3.ZERO)
	hud.show_hit_marker(true)
	main.get_node("LocalPlayer").add_shake(1.0)
	await _wait(5)
	await _shoot(arguments[0] + "_hit.jpg")
	await _wait(60)
	hud.set_scoreboard_visible(true)
	await _wait(5)
	await _shoot(arguments[0] + "_scores.jpg")
	hud.set_scoreboard_visible(false)
	main._help.open(int(arguments[2]), true)
	main.set_process(false)
	await _wait(5)
	await _shoot(arguments[0] + "_help.jpg")
	main._help.hide()
	hud.show_killer("BoğaGücü (Bulli)", "Balta  •  42 canı kaldı")
	hud.show_respawn(1.8)
	await _wait(5)
	await _shoot(arguments[0] + "_dead.jpg")
	hud.hide_respawn()
	main.set_process(true)
	for page in 3:
		main._set_paused(true)
		main.get_node("Menus/Pause").show_page(page)
		await _wait(40)
		await _shoot(arguments[0] + "_pause%d.jpg" % page)
	main._set_paused(false)
	game._end_match()
	await _wait(90)
	await _shoot(arguments[0] + "_end.jpg")
	main._leave("", false)
	await _wait(10)
	await _shoot(arguments[0] + "_menu.jpg")
	main.get_node("Menus/MainMenu")._open_guide()
	await _wait(60)
	await _shoot(arguments[0] + "_guide.jpg")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shoot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
