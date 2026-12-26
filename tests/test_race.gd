extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_race.tscn
## The weapon race in the whole game: order, change in place, end and restart. Exit code is the failure count.

var _failures := 0
var _main: Node
var _match: Match


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	var menu: Control = _main.get_node("Menus/MainMenu")
	await _wait(5)
	await _test_settings(menu)
	menu._select_mode(Match.Mode.RACE, true)
	_check(not menu._kills_rule.visible, "no number of kills to choose")
	menu.practice_requested.emit("Ben", 4, 0)
	await _wait(5)
	_match.bots_frozen = true
	_main.get_node("Abilities").dev_mode = false
	await _test_start()
	await _test_change()
	await _test_all_changes()
	await _test_end()
	await _test_bots()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_settings(menu: Control) -> void:
	var pause: PauseMenu = _main.get_node("Menus/Pause")
	menu.settings_requested.emit()
	_check(pause.visible and not pause._leave.visible and not menu._pages[0].visible, "settings open over the menu")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await _wait(3)
	_check(not pause.visible and menu._pages[0].visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "and close again")


func _test_start() -> void:
	var sorted := Array(_match.race_order)
	sorted.sort()
	_check(sorted == range(Match.CHARACTERS.size()), "every character once", _match.race_order)
	_check(_match.kills_to_win == Match.CHARACTERS.size(), "goal is all of them", _match.kills_to_win)
	_check(_match.fighters.values().all(func(f: Fighter) -> bool: return f.character == _match.race_order[0]), "all start alike")
	_match.request_character((_match.race_order[0] + 1) % 9)
	_check(_me().next_character == _match.race_order[0], "nobody picks a character")


func _test_change() -> void:
	var me := _me()
	var bot: Fighter = _match.fighters[-1]
	var life := me.life
	me.health = 10
	var share := 10.0 / me.stats.max_health
	_kill(bot, me)
	me.strike_at = _match.clock() + 1.2
	await _wait(60)
	_check(me.character == _match.race_order[0], "waits for the end of the swing")
	me.strike_at = -1.0
	var at := me.global_position
	await _wait(3)
	_check(me.character == _match.race_order[1] and me.stats == Match.CHARACTERS[me.character], "next character")
	_check(me.life == life and me.global_position.distance_to(at) < 1.0, "in the same place, still alive")
	_check(me.health == roundi(me.stats.max_health * (share + Match.CHANGE_HEALTH)), "health comes back in part", me.health)
	_check(_main.get_node("LocalPlayer")._viewmodel.scene_file_path == me.stats.viewmodel_path, "new weapon in the hands")
	_check((_main.get_node("Hints/NextCharacter") as Label).text.contains("2/9"), "own step is shown")


## Every ability is started right before a change, so that nothing goes on without its character.
func _test_all_changes() -> void:
	var me := _me()
	var abilities: Abilities = _main.get_node("Abilities")
	for step in range(2, Match.CHARACTERS.size()):
		var bot: Fighter = _match.fighters[-1 - step % 3]
		while not bot.alive:
			await _wait(10)
		me.cooldowns = [0.0, 0.0, 0.0]
		me.ability_ready_at = [0.0, 0.0, 0.0]
		abilities._use_gap = 0.0
		me.teleport(bot.global_position + Vector3(0.0, 0.2, 2.5))
		abilities.use(me, step % 3)
		_kill(bot, me)
		for i in 60:
			await _wait(10)
			if me.character == _match.race_order[step]:
				break
			if not me.alive:
				me.respawn_at = 0.0
		_check(me.character == _match.race_order[step], "step %d" % (step + 1), me.stats.display_name)
		me.protected_until = _match.clock() + 1.0


func _test_end() -> void:
	var me := _me()
	var bot: Fighter = _match.fighters[-1]
	while not bot.alive or not me.alive:
		await _wait(10)
	_check(not _match.over, "eight are not enough", me.kills)
	_kill(bot, me)
	_check(_match.over and _match.winner_name == "Ben", "the ninth wins", _match.winner_name)
	var podium: Control = _main.get_node("Hud").podium
	await _wait(5)
	_check(Engine.time_scale < 0.5 and not podium.visible, "the last blow is seen slowly", Engine.time_scale)
	await _wait(110)
	_check(Engine.time_scale == 1.0 and podium.visible, "then the podium comes")
	_match.time_left = 0.0
	await _wait(5)
	_check(not podium.visible, "and goes")
	_check(not _match.over and me.kills == 0 and me.character == _match.race_order[0], "next race starts at the beginning")


## Bots go through the race on their own for a while.
func _test_bots() -> void:
	_match.bots_frozen = false
	_match.add_bots(4)
	_main.get_node("LocalPlayer").autopilot = BotBrain.new()
	var wrong := 0
	var most := 0
	for i in 60 * 60:
		await get_tree().physics_frame
		for fighter: Fighter in _match.fighters.values():
			most = maxi(most, fighter.kills)
			if fighter.stats != Match.CHARACTERS[fighter.character] or fighter.health > fighter.stats.max_health:
				wrong += 1
	_check(wrong == 0 and most >= 2, "bots race", most)


func _me() -> Fighter:
	return _match.local_fighter()


func _kill(victim: Fighter, attacker: Fighter) -> void:
	victim.protected_until = 0.0
	victim.statuses.clear()
	_match.hurt(victim, attacker, 1000, Vector3.ZERO)


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
