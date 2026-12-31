extends Node
## Pictures of the match page in practice and among friends. After `--`: folder.

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var menu: Control = main.get_node("Menus/MainMenu")
	for hosting: bool in [false, true]:
		menu._open_match(hosting)
		for i in 60:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/menu_%d.png" % [OS.get_cmdline_user_args()[0], int(hosting)])
	get_tree().quit()
