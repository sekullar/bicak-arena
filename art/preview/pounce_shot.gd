extends Node
## A whole pounce through the eyes of the one it takes, at moments after it starts.
## godot --path . --fixed-fps 60 res://art/preview/pounce_shot.tscn -- FOLDER

const FRAMES := [6, 20, 30, 36, 40, 44, 48, 56, 66, 80, 110, 170]


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _frames(60)
	game._open_test_room()
	game._bot.passive = true
	await _frames(120)
	var eye := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	game._body.teleport(eye)
	game._yaw = -PI / 2
	game._pitch = 0.0
	await _frames(40)
	game._on_dev("pin_me")
	var passed := 0
	for i in FRAMES.size():
		await _frames(FRAMES[i] - passed)
		passed = FRAMES[i]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/p%02d.png" % [folder, i])
	print("PINNED ", game.rules.state_of(1) == HorrorRules.State.PINNED)
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
