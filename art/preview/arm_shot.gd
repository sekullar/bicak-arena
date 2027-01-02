extends Node
## The witch's arm breaking out, frame by frame: from the side in full light, as the prey, as the witch, and a miss.
## godot --path . --fixed-fps 30 res://art/preview/arm_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	Passage.hurried = true
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await get_tree().create_timer(0.5).timeout
	game._open_test_room()
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	var side := Camera3D.new()
	side.fov = 62.0
	add_child(side)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 16.0
	lamp.light_energy = 2.5
	add_child(lamp)
	for view: String in ["a_side", "b_miss", "c_prey", "d_own"]:
		game._on_dev("witch" if view == "d_own" else "bot_witch")
		await get_tree().create_timer(0.5).timeout
		game._bot.frozen = true
		var far := spot + Vector3(7.0, 0, 0)
		game._body.teleport(spot)
		game._yaw = -PI / 2
		game._pitch = 0.0
		game._bot.place(far)
		var it: Dictionary = game._bodies[game.BOT]
		it.pos = far
		it.shown = far
		it.yaw = PI / 2
		it.creature.heading = Vector3.LEFT
		it.creature.snap()
		if view == "b_miss":
			game._body.teleport(spot + Vector3(0, 0, 4.5))
		var outside := view < "c"
		lamp.visible = outside
		lamp.position = spot + Vector3(3.5, 2.6, 2.5)
		side.look_at_from_position(spot + Vector3(3.4, 1.7, 4.6 if view == "a_side" else 3.6), spot + Vector3(3.6, 1.0, 0))
		(side if outside else game._camera).make_current()
		await get_tree().create_timer(0.4).timeout
		it.pos = far
		for id: int in game.rules.players:
			game.rules.players[id].safe_until = 0.0
		game.powers._ready_at.clear()
		if view == "d_own":
			game.powers.press(KEY_E)
		else:
			game.powers.act(game.BOT, "reach")
		for i in 24:
			for k in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [folder, view, i])
		game._on_dev("heal")
	get_tree().quit()
