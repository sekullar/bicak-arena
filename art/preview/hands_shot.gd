extends Node
## The hands of all characters as their players see them, in one row of pictures. Arguments: path of the picture,
## optionally "swing" for the middle of a blow or "close" for a nearer look.


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", 0, 1)
	main.get_node("Hud").hide()
	main.set_process(false)
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	game.remove_bots()
	var me := game.local_fighter()
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	for character in 9:
		me.character = character
		me.stats = Match.CHARACTERS[character]
		# Always the same light.
		me.teleport(game.arena.spawn_points[0])
		local._enter_arena()
		main.get_node("Hints").hide()
		main._pause.hide()
		await _wait(100)
		if arguments.has("swing"):
			local._viewmodel.play_attack(false)
			await _wait(9)
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		if arguments.has("close"):
			# The lower middle at double size.
			picture = picture.get_region(Rect2i(picture.get_width() / 8, picture.get_height() / 2, picture.get_width() * 3 / 4, picture.get_height() / 2))
			picture.resize(960, 360, Image.INTERPOLATE_LANCZOS)
			picture = picture.get_region(Rect2i(0 if character in [0, 5, 6] else 320, 0, 640, 360))
		picture.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(0, 0, 640, 360), Vector2i(character % 3 * 640, character / 3 * 360))
	sheet.save_jpg(arguments[0], 0.92)
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
