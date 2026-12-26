extends Node
## The page with the performance report as a picture, and the report of a real match in the log.
## Never presses the button: it would replace what the person has copied. Argument: path of the picture.


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Gizli", 0, 1)
	main.get_node("Match").add_bots(8)
	await get_tree().create_timer(25.0).timeout
	print("REPORT\n", Graphics.performance.report(), "\nEND")
	main._leave("", false)
	main.get_node("Menus/MainMenu").settings_requested.emit()
	for button: Button in main.find_children("*", "Button", true, false):
		if button.text.strip_edges() == "Görüntü":
			button.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0])
	get_tree().quit()
