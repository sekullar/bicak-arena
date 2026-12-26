extends Node
## The donkey in a practice match and the page of the host, as pictures. Argument: path without ending.


func _ready() -> void:
	var path := OS.get_cmdline_user_args()[0]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main._on_practice_requested("Kurucu", 1, 0)
	var game: Match = main.get_node("Match")
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var me := game.local_fighter()
	for fighter: Fighter in game.fighters.values():
		fighter.brain = null if fighter == me else IdleBrain.new()
	await _wait(60)
	me.teleport(Vector3(0, 0.1, 4))
	local.face(0.0)
	var turns := [2.6, 1.57, 0.4]
	for i in 3:
		var bot: Fighter = game.fighters[-1 - i]
		bot.teleport(Vector3((i - 1) * 2.0, 0.1, 0.6))
		(bot.brain as IdleBrain).yaw = turns[i]
		game.referee.set_donkey(bot, true)
	await _wait(100)
	await _shoot(path + "_uc.jpg")
	game.referee.bray(game.fighters[-1])
	game.referee.bray(game.fighters[-2])
	await _wait(30)
	await _shoot(path + "_anir.jpg")
	game.referee.set_donkey(me, true)
	await _wait(40)
	await _shoot(path + "_goz.jpg")
	game.referee._records[-2] = {"blocked": 47, "hold": 0.0}
	game.referee.bans["192.168.1.34"] = "SkillSpamcı"
	main.get_node("Menus/Pause").show_page(PauseMenu.ADMIN)
	main._set_paused(true)
	await _wait(60)
	await _shoot(path + "_panel.jpg")
	game.add_bots(8)
	await _wait(60)
	await _shoot(path + "_dolu.jpg")
	get_tree().quit()


class IdleBrain extends BotBrain:
	var yaw := 0.0

	func think(_me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		var cmd := PlayerCommand.new()
		cmd.yaw = yaw
		return cmd


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shoot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path)
