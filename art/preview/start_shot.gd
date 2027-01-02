extends Node
## Makes the picture that the engine shows before the game can draw, so that it is the same as the first one of Passage.
## Run with a window: godot --path . res://art/preview/start_shot.tscn


func _ready() -> void:
	var room := SubViewport.new()
	# Twice the size of the page, for dense screens.
	room.size = Vector2i(2560, 1440)
	room.size_2d_override = Vector2i(1280, 720)
	room.size_2d_override_stretch = true
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var page := LoadingPage.new()
	page.title = Passage.WAYS[Passage.ARENA].title
	room.add_child(page)
	for i in 4:
		await RenderingServer.frame_post_draw
	var picture := room.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png("res://art/icon/start.png")
	get_tree().quit()
