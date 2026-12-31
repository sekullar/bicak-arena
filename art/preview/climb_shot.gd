extends Node
## The wolf's own eyes on a wall: walking in, climbing, running along, the ceiling, dropping off.
## godot --path . --fixed-fps 60 res://art/preview/climb_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	await _frames(60)
	game._open_test_room()
	game._restart_test(HorrorRules.Role.WOLF)
	game._bot.frozen = true
	await _frames(100)
	game._dev.on["bright"] = true
	var start := HorrorMap.place(3, 5) + Vector3(-1.0, 0.05, 0.0)
	# Along the corridor, the wall on the right.
	game._body.teleport(start + Vector3(0, 0, -0.9))
	# Facing this way the wall is on the right.
	game._yaw = PI / 2
	game._pitch = 0.0
	await _frames(20)
	await _save("1_floor")
	game._cling = HorrorWolfMove.find_wall(game._body, 0.0)
	_report("on right wall")
	await _frames(40)
	await _save("2_right_wall")
	_hold(true)
	await _frames(5)
	await _save("3_running")
	_hold(false)
	game._turn_on_surface(Vector2(0, -0.5))
	await _frames(20)
	await _save("4_look_up_the_wall_normal")
	game._turn_on_surface(Vector2(0, 0.5))
	# Turn to face up the wall and climb onto the ceiling.
	game._turn_on_surface(Vector2(PI / 2, 0))
	await _frames(10)
	_hold(true)
	for i in 120:
		await get_tree().process_frame
		if game._cling == Vector3.DOWN:
			break
	await _frames(30)
	_hold(false)
	await _save("5_ceiling")
	_report("on ceiling")
	get_tree().quit()


func _hold(down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = down
	Input.parse_input_event(key)


func _report(what: String) -> void:
	print(what, " cling ", game._cling, " at ", game._body.global_position, " look ", game._aim)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	print(name_, " cling ", game._cling, " cam up ", game._camera.global_basis.y.snapped(Vector3.ONE * 0.01), " fwd ", (-game._camera.global_basis.z).snapped(Vector3.ONE * 0.01))
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
