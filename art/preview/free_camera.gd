extends Node
## Pictures of the free camera in the real game. After `--`: folder, then character:slot:seconds...


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in range(1, arguments.size()):
		var parts := arguments[i].split(":")
		main._on_practice_requested("Sen", int(parts[0]))
		var game: Match = main.get_node("Match")
		game.bots_frozen = true
		await get_tree().create_timer(0.3).timeout
		var me := game.local_fighter()
		me.teleport(Vector3(0, 0.1, 5))
		game.fighters[-1].teleport(Vector3(0, 0.1, -1))
		main.get_node("LocalPlayer")._yaw = 0.0
		await get_tree().create_timer(0.3).timeout
		var tools: DevTools = main._tools
		tools.set_flying(true)
		tools._camera.global_position = Vector3(5.5, 3.0, 6.5)
		tools._yaw = 0.95
		tools._pitch = -0.25
		tools._camera.rotation = Vector3(tools._pitch, tools._yaw, 0.0)
		main.get_node("Abilities").use(me, int(parts[1]))
		await get_tree().create_timer(float(parts[2])).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [arguments[0], i])
		main._leave("", false)
		await get_tree().process_frame
	get_tree().quit()
