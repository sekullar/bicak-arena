extends Node
## Pictures of the announcements, death card, podium and pause menu. After `--`: folder.


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var game: Match = main.get_node("Match")
	main._on_practice_requested("Ben", 6)
	await _wait(1.6)
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null
	var me := game.fighters[1]
	for id in [-1, -2, -3]:
		game.fighters[id].protected_until = 0.0
		game.hurt(game.fighters[id], me, 999, Vector3.ZERO, true, "Yıldırım")
	await _wait(0.6)
	print("sounds ", main.get_node("Announcer")._sounds.keys(), " ", main.get_node("Announcer")._player.stream.get_length())
	await _shot(folder + "/uclu.png")
	await _wait(3.0)
	me.protected_until = 0.0
	game.fighters[-2].teleport(me.global_position + Vector3(4, 0, 1))
	game.hurt(me, game.fighters[-2], 999, Vector3.ZERO, true, "Kaya")
	await _wait(1.0)
	await _shot(folder + "/olum.png")
	game._end_match()
	await _wait(1.3)
	await _shot(folder + "/podyum.png")
	game._restart_match()
	await _wait(0.5)
	main._set_paused(true)
	await _wait(0.3)
	await _shot(folder + "/menu.png")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
