extends Node
## Blocks, signs, seals, the gate, what a survivor looks like to others, and the own death.
## godot --path . --fixed-fps 30 res://art/preview/polish_shot.tscn -- FOLDER

var game: Node3D
var folder := ""


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	game = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._host("Test", true)
	game.forced_kind = HorrorRules.Kind.WITCH
	game.start_hunt(0)
	game.ui.hud.skip_wheel()
	game._locked = 0.0
	game._bot.frozen = true
	game._light_on = true
	game._bot.place(HorrorMap.places("P")[0])
	game._bodies[game.BOT].pos = HorrorMap.places("P")[0]
	await _wait(0.5)
	await _save("0_intro")
	var shown := {}
	for words: Label3D in game.map.find_children("*", "Label3D", true, false):
		var block := HorrorMap.block_of(words.position)
		if not words.text.contains("BLO") or shown.has(block):
			continue
		shown[block] = true
		# Slantwise along the corridor.
		var out := words.global_basis.z
		var along := out.cross(Vector3.UP)
		var from := words.global_position + out * 1.6 + along * 1.6
		_stand(from, words.global_position + Vector3.DOWN * 0.3)
		await _wait(0.4)
		await _save("1_block%d" % block)
	var seal: Vector3 = game.map.seals[0].global_position
	for turn: float in [0.0, 1.57, 3.14, 4.71]:
		var from := seal + Vector3(sin(turn), 0, cos(turn)) * 2.3
		var query := PhysicsRayQueryParameters3D.create(seal + Vector3.UP * 1.9, from + Vector3.UP * 1.9, 1)
		if get_viewport().world_3d.direct_space_state.intersect_ray(query).is_empty():
			_stand(from, seal + Vector3.UP * 0.9)
			await _wait(0.4)
			await _save("2_seal")
			break
	var gate: Vector3 = HorrorMap.places("G")[0]
	_stand(gate + Vector3(0.4, 0, -4.2), gate + Vector3.UP * 1.5)
	await _wait(0.4)
	await _save("3_gate")
	# A friend, seen by a friend.
	var friend := HorrorCreature.new()
	game.map.add_child(friend)
	var torch := SpotLight3D.new()
	torch.spot_range = 9.0
	torch.spot_angle = 24.0
	torch.position = Vector3(-0.2, 1.2, -0.55)
	torch.shadow_enabled = true
	friend.carry(torch)
	# In the middle of a room, where there is space to look at it.
	var hall: Vector3 = HorrorMap.places("W")[0]
	var at := hall
	for i in 16:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
		var query := PhysicsRayQueryParameters3D.create(hall + Vector3.UP, hall + Vector3.UP + way * 3.2, 1)
		if get_viewport().world_3d.direct_space_state.intersect_ray(query).is_empty():
			_stand(hall + way * 2.6, hall + Vector3.UP * 0.9)
			break
	await _wait(0.2)
	var before: Vector3 = (game._body.global_position - at) * Vector3(1, 0, 1)
	before = before.normalized()
	friend.global_position = at
	for view: Array in [["side", before.cross(Vector3.UP)], ["front", before.rotated(Vector3.UP, 0.7)]]:
		friend.heading = view[1]
		friend.lit = true
		friend.prone = false
		await _wait(0.6)
		await _save("4_friend_" + view[0])
	friend.heading = before.cross(Vector3.UP)
	friend.speed = 3.2
	await _wait(0.6)
	await _save("4_friend_walk")
	friend.speed = 0.0
	await _wait(0.4)
	friend.slash = 0.0
	for i in 3:
		await _wait(0.1)
		await _save("5_slash%d" % i)
	friend.lit = false
	torch.visible = false
	friend.prone = true
	friend.speed = 0.5
	await _wait(1.0)
	await _save("6_crawl")
	friend.queue_free()
	game.ui.hud.helps[77] = {"at": gate, "left": 30.0, "down": true}
	game._pause(true)
	await _save("7_pause")
	game._pause(false)
	# The own end.
	game._bodies[game.BOT].pos = hall + before * 0.9
	game._bodies[game.BOT].yaw = atan2(-before.x, -before.z)
	await _wait(0.4)
	game.rules.players[1].safe_until = 0.0
	game.rules.players[1].hits = 3
	game.rules.claw(game.BOT, 1)
	for i in 4:
		await _wait(0.45 if i > 0 else 0.15)
		await _save("8_death%d" % i)
	await _wait(2.4)
	await _save("9_result")
	get_tree().quit()


func _stand(at: Vector3, look: Vector3) -> void:
	game._body.teleport(Vector3(at.x, 0.05, at.z))
	var way := look - (Vector3(at.x, 1.67, at.z))
	game._yaw = atan2(-way.x, -way.z)
	game._pitch = atan2(way.y, Vector2(way.x, way.z).length())


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, name_])
