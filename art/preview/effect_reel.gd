extends Node
## Every ability from outside, one after the other, for `--write-movie`. After `--`: picks
## such as 3cx 7ha: number of the character and keys; a = quick cuts, h = heavy blow. "eyes" shows it in first person.


func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var title := Label.new()
	UiStyle.style_label(title, 34, UiStyle.TEXT_WHITE, 8)
	title.position = Vector2(30, 24)
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.add_child(title)
	add_child(layer)
	var eyes := OS.get_cmdline_user_args().has("eyes")
	for pick in OS.get_cmdline_user_args():
		if pick == "eyes":
			continue
		var character := pick.left(1)
		for key in pick.substr(1):
			var slot := "cqexah".find(key)
			main._on_practice_requested("Sen", int(character))
			main.get_node("Hints").hide()
			var game: Match = main.get_node("Match")
			game.bots_frozen = true
			await _wait(0.15)
			var me := game.local_fighter()
			me.teleport(Vector3(0, 0.1, 5))
			game.fighters[-1].teleport(Vector3(0, 0.1, -1))
			game.fighters[-1].health = 9999
			game.fighters[-1].protected_until = 0.0
			me.look_yaw = 0.0
			me.look_pitch = 0.0
			main.get_node("LocalPlayer")._yaw = 0.0
			main.get_node("LocalPlayer")._pitch = 0.0
			await _wait(0.15)
			var tools: DevTools = main._tools
			if not eyes:
				tools.set_flying(true)
			tools._camera.global_position = Vector3(4.6, 2.4, 6.4)
			tools._yaw = 0.95
			tools._pitch = -0.2
			tools._camera.rotation = Vector3(tools._pitch, tools._yaw, 0.0)
			title.text = "%s  %s" % [me.stats.display_name, key.to_upper()]
			await _wait(0.3)
			if slot < 4:
				main.get_node("Abilities").use(me, slot)
				await _wait(3.4 if slot == 3 else 2.1)
			else:
				for i in 1 if slot == 5 else 4:
					var local: LocalPlayer = main.get_node("LocalPlayer")
					if eyes:
						local.play_swing(slot == 5)
					else:
						me.model.play_attack(slot == 5)
					await _wait(1.4 if slot == 5 else 0.5)
			main._leave("", false)
			await get_tree().process_frame
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
