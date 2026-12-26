extends Node
## All bodies in a match: standing, running, struck down and back again. Argument: path without ending.


func _ready() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Sen", 0, 1)
	var game: Match = main.get_node("Match")
	game.remove_bots()
	main.get_node("Hud").hide()
	main.set_process(false)
	var spot := game.arena.spawn_points[0]
	var me := game.local_fighter()
	me.teleport(spot)
	await _wait(5)
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var forward := Melee.aim_direction(local._yaw, 0.0)
	var right := forward.cross(Vector3.UP)
	for i in 9:
		var one := game._admit(-100 - i, "", i)
		one.teleport(spot + forward * 5.0 + right * (i - 4) * 1.15)
		one.look_yaw = local._yaw + 0.5
	main.get_node("Hints").hide()
	await _wait(150)
	await _shoot(path + "_stand.jpg")
	for i in 50:
		for one: Fighter in game.fighters.values():
			if one != me:
				one.global_position -= forward * 0.02
				one.velocity = -forward * 7.0
				one.look_yaw = local._yaw + PI + 0.6
		await _wait(1)
	await _shoot(path + "_run.jpg")
	for one: Fighter in game.fighters.values():
		if one != me:
			one.velocity = Vector3.ZERO
			one.protected_until = 0.0
			one.respawn_at = 1000.0
			game.hurt(one, me, 1000, Vector3.ZERO)
			one.respawn_at = 1000.0
	await _wait(35)
	await _shoot(path + "_burn.jpg")
	Graphics.set_level(Graphics.LOW)
	for one: Fighter in game.fighters.values():
		if one != me:
			game._respawned(one.id, one.character, one.life + 1, one.global_position)
	await _wait(60)
	await _shoot(path + "_low.jpg")
	Graphics.set_level(Graphics.HIGH)
	await _wait(60)
	await _shoot(path + "_again.jpg")
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shoot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
