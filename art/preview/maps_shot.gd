extends Node
## Every map from two places in the current quality, as one picture. Argument: path of the picture.


func _ready() -> void:
	var sheet := Image.create(1280, 1440, false, Image.FORMAT_RGB8)
	for map in 4:
		var main: Node = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		main._on_practice_requested("Sen", 0, map)
		main.get_node("Hud").hide()
		main.set_process(false)
		main.get_node("Hints").hide()
		var game: Match = main.get_node("Match")
		game.remove_bots()
		for place in 2:
			game.local_fighter().teleport(game.arena.spawn_points[place * game.arena.spawn_points.size() / 2])
			main.get_node("LocalPlayer")._enter_arena()
			for i in 80:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(picture, Rect2i(0, 0, 640, 360), Vector2i(place * 640, map * 360))
		main.queue_free()
		await get_tree().process_frame
	sheet.save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	get_tree().quit()
