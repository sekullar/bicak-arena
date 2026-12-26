extends Node
func _ready() -> void:
	add_child(load("res://scenes/main.tscn").instantiate())
	if OS.get_cmdline_user_args().has("pause"):
		get_child(0)._on_practice_requested("Sen", 5, 0)
		get_child(0)._set_paused(true)
	if OS.get_cmdline_user_args().has("panel"):
		Graphics.display.measuring = true
		Graphics.display.apply()
		get_child(0).get_node("Menus/MainMenu").settings_requested.emit()
		get_child(0).get_node("Menus/Pause").show_page(1)
	for i in 90: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0])
	get_tree().quit()
