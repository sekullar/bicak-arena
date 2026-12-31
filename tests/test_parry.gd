extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_parry.tscn
## Turning a blade away: what works, what goes through, and what a miss costs. Exit code is the failure count.

const TICK := 1.0 / 60.0

var _failures := 0
var _main: Node
var _menu: Control
var _game: Match
var _local: LocalPlayer
var _turned := 0


func _ready() -> void:
	seed(3)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_menu = _main.get_node("Menus/MainMenu")
	_game = _main.get_node("Match")
	_local = _main.get_node("LocalPlayer")
	_game.parry.turned_away.connect(func() -> void: _turned += 1)
	await _wait(3)
	_test_menu()
	await _test_window()
	await _test_directions()
	await _test_success()
	await _test_miss()
	await _test_what_forbids_it()
	await _test_what_goes_through()
	await _test_every_character()
	await _test_waiting()
	await _test_bots()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _test_menu() -> void:
	_menu._open_match(true)
	_check(not _menu.parry_on(true) and not _menu._parry_button.button_pressed, "off among friends while it is on trial")
	_menu._open_match(false)
	_check(_menu.parry_on(false) and _menu._parry_button.button_pressed, "on in practice")
	_menu._parry_button.button_pressed = false
	_check(not _menu.parry_on(false) and not _menu.parry_on(true), "the button switches it off")
	_menu._parry_button.button_pressed = true
	_check(InputMap.action_get_events("parry")[0].physical_keycode == KEY_F and InputMap.action_get_events("inspect")[0].physical_keycode == KEY_V,
			"F parries, V looks at the weapon")


## The player at +Z looks at a frozen bot, which looks back.
func _begin(character := 0, enemy := 0) -> Array[Fighter]:
	_main._on_practice_requested("Sen", character)
	await _wait(5)
	_game.bots_frozen = true
	_game.kills_to_win = 1000
	var me := _game.local_fighter()
	var bots: Array[Fighter] = []
	for fighter: Fighter in _game.fighters.values():
		if fighter.brain != null:
			bots.append(fighter)
	for i in range(1, bots.size()):
		_game.remove_fighter(bots[i].id)
	var bot := bots[0]
	if enemy != 0:
		bot.next_character = enemy
		_game._respawn(bot)
	me.teleport(Vector3(0, 0.05, 1.8))
	bot.teleport(Vector3(0, 0.05, 0))
	_local._yaw = 0.0
	_local._pitch = 0.0
	bot.look_yaw = PI
	await _wait(70)
	for fighter: Fighter in [me, bot]:
		fighter.protected_until = 0.0
		fighter.health = fighter.stats.max_health
	_turned = 0
	return [me, bot]


## The bot strikes; the player presses so many seconds before the blow lands (negative: after it).
func _duel(who: Array[Fighter], before: float, heavy := false) -> int:
	var me := who[0]
	var bot := who[1]
	me.health = me.stats.max_health
	var windup := bot.stats.weapon.windup(heavy)
	var lands := roundi(maxf(windup, before) / TICK) + 2
	var starts := lands - roundi(windup / TICK)
	var presses := lands - roundi(before / TICK)
	for tick in maxi(lands, presses) + 3:
		if tick == presses:
			_local.press_parry()
		if tick == starts:
			bot.attack_ready_at = 0.0
			_game._begin_attack(bot, heavy)
		if tick == lands:
			_game._resolve_strike(bot, bot.global_position, bot.look_yaw, 0.0, _game.clock())
		await get_tree().physics_frame
	return me.stats.max_health - me.health


func _test_window() -> void:
	for heavy: bool in [false, true]:
		for row: Array in [[0.02, true], [0.1, true], [0.18, true], [Parry.WINDOW + 0.05, false], [-0.05, false]]:
			var who := await _begin()
			var lost := await _duel(who, row[0], heavy)
			_check((lost == 0) == row[1] and (_turned == 1) == row[1], "%s, pressed %.2f s before" % ["heavy" if heavy else "quick", row[0]], "lost %d" % lost)


func _test_directions() -> void:
	for row: Array in [[0.0, true], [60.0, true], [-70.0, true], [85.0, false], [180.0, false]]:
		var who := await _begin()
		_local._yaw = deg_to_rad(row[0])
		await _wait(3)
		var lost := await _duel(who, 0.1)
		_check((lost == 0) == row[1], "looking %d degrees aside" % row[0], "lost %d" % lost)


func _test_success() -> void:
	var who := await _begin()
	var me := who[0]
	var bot := who[1]
	bot.health = 100
	# Right after an own swing the weapon would not be ready yet.
	me.weapon_timer.try_start(me.stats.weapon, true)
	for i in 20:
		me.weapon_timer.advance(TICK)
	_check(not me.weapon_timer.try_start(me.stats.weapon, false), "  the weapon still rests")
	await _duel(who, 0.1)
	_check(_turned == 1 and not me.has_status(&"parry") and not me.has_status(&"open"), "nothing holds the defender back")
	_check(_main._styles._word.text == "SAVUŞTURDUN", "the word on the screen", _main._styles._word.text)
	_check(_game.clock() < bot.attack_ready_at, "the attacker cannot strike", bot.attack_ready_at - _game.clock())
	var strike_before := bot.strike_at
	_game._begin_attack(bot, false)
	_check(bot.strike_at == strike_before, "  not even when it tries")
	_local.press_attack(false)
	await _wait(12)
	_check(bot.health < 100, "the defender may strike at once", bot.health)
	# Again after half a second, not before.
	who = await _begin()
	await _duel(who, 0.1)
	await _wait(6)
	_local.press_parry()
	_check(not who[0].has_status(&"parry"), "no second parry at once")
	await _wait(24)
	_local.press_parry()
	_check(who[0].has_status(&"parry"), "but after half a second")


func _test_miss() -> void:
	var who := await _begin()
	var me := who[0]
	var bot := who[1]
	bot.health = 100
	_local.press_parry()
	await _wait(3)
	_local.press_attack(false)
	await _wait(6)
	_check(bot.health == 100 and me.has_status(&"parry"), "no blow while the weapon is held up")
	await _wait(8)
	_check(me.has_status(&"open") and not me.has_status(&"parry"), "a miss leaves the defender open", me.statuses)
	_local.press_attack(false)
	await _wait(10)
	_check(bot.health == 100, "  and without a blow", bot.health)
	_check(_local._viewmodel._lowered > 0.5, "  which can be seen", _local._viewmodel._lowered)
	_local.press_parry()
	_check(not me.has_status(&"parry"), "no new parry yet")
	await _wait(15)
	_local.press_attack(false)
	await _wait(12)
	_check(bot.health < 100, "then the weapon is back", bot.health)
	await _wait(12)
	_local.press_parry()
	_check(me.has_status(&"parry"), "a new parry one second after the last")
	# The host does not believe a changed game: one message per tick for two seconds.
	who = await _begin()
	var opened := [0]
	var last := [-1.0]
	for i in 120:
		_game.parry._raise(who[0])
		if who[0].parry_until >= 0.0 and who[0].parry_until != last[0]:
			last[0] = who[0].parry_until
			opened[0] += 1
		await get_tree().physics_frame
	_check(opened[0] <= 3, "nobody parries more often than allowed", opened[0])
	who = await _begin()
	_game.parry._raise(who[0])
	await _wait(16)
	var strike_before := who[0].strike_at
	_game._begin_attack(who[0], false)
	_check(who[0].strike_at == strike_before, "nor strikes while open")


func _test_what_forbids_it() -> void:
	var who := await _begin()
	var me := who[0]
	for status: StringName in [&"stun", &"airborne", &"lift", &"guard"]:
		me.statuses[status] = 5.0
		_check(not _game.parry.press(me) and not _game.parry._raise(me), "not with " + status)
		me.statuses.erase(status)
	me.donkey = true
	_check(not _game.parry.press(me), "not as a donkey")
	me.donkey = false
	_local.press_attack(true)
	await _wait(3)
	_check(me.weapon_timer.is_winding_up() and not _game.parry.press(me), "not during the own wind-up")
	await _wait(60)
	_game.parry.enabled = false
	_check(not _game.parry.press(me), "not when the rule is off")
	_game.parry.enabled = true
	# Stunned with the weapon up: it does not help any more, and is no miss.
	who = await _begin()
	_local.press_parry()
	await _wait(2)
	_main.get_node("Abilities")._set_status.rpc(who[0].id, &"stun", 0.5)
	_check(not who[0].has_status(&"parry"), "a stun ends it")
	_game._begin_attack(who[1], false)
	await _wait(5)
	_game._resolve_strike(who[1], who[1].global_position, PI, 0.0, _game.clock())
	_check(who[0].health < who[0].stats.max_health and _turned == 0, "and the blow lands", who[0].health)


func _test_what_goes_through() -> void:
	var who := await _begin()
	_local.press_parry()
	await _wait(3)
	_game.hurt(who[0], who[1], 30, Vector3.ZERO, true, "Kaya")
	_check(who[0].health == who[0].stats.max_health - 30, "abilities go through", who[0].health)
	# Two attackers in one window are both turned away.
	who = await _begin()
	var second := _game._admit(-50, "Bot 9", 0)
	second.brain = BotBrain.new()
	second.teleport(Vector3(1.4, 0.05, 0.9))
	second.look_yaw = atan2(1.4, -0.9)
	second.protected_until = 0.0
	await _wait(30)
	for bot: Fighter in [who[1], second]:
		_game._begin_attack(bot, false)
	_local.press_parry()
	await _wait(5)
	for bot: Fighter in [who[1], second]:
		_game._resolve_strike(bot, bot.global_position, bot.look_yaw, 0.0, _game.clock())
	_check(_turned == 2 and who[0].health == who[0].stats.max_health, "everybody who strikes in the window", _turned)


func _test_every_character() -> void:
	for character in Match.CHARACTERS.size():
		var who := await _begin(character, (character + 1) % Match.CHARACTERS.size())
		var lost := await _duel(who, 0.1, character % 2 == 1)
		_check(lost == 0 and _turned == 1, "%s against %s" % [who[0].stats.display_name, who[1].stats.display_name], lost)
		_check(who[0].has_status(&"riposte") == (character == HanzKit.CHARACTER), "  only Hanz strikes harder after it")


## The message of somebody on another computer arrives after the blow.
func _test_waiting() -> void:
	for row: Array in [[3, true], [5, true], [8, false]]:
		var who := await _begin()
		var parry := _game.parry
		var state := {"hit": 0}
		var push := Vector3(0, 0, 1)
		parry._waiting.append({"attacker": who[1], "victim": who[0], "life": who[0].life,
				"land": func() -> void: state.hit += 1, "until": _game.clock() + Parry.LONGEST_WAIT})
		await _wait(row[0])
		parry._raise(who[0])
		await _wait(10)
		_check((state.hit == 0) == row[1] and state.hit <= 1, "a parry %d ms after the blow" % roundi(row[0] * 1000.0 / 60.0), state.hit)
		_check(Parry.is_in_front(who[0], push), "  from the front")
	# Whoever died in the meantime is not hit in the next life.
	var who := await _begin()
	var state := {"hit": 0}
	_game.parry._waiting.append({"attacker": who[1], "victim": who[0], "life": who[0].life - 1,
			"land": func() -> void: state.hit += 1, "until": _game.clock()})
	await _wait(3)
	_check(state.hit == 0 and _game.parry._waiting.is_empty(), "a new life is not hit by an old blow")


func _test_bots() -> void:
	for level in BotBrain.LEVEL_NAMES.size():
		var who := await _begin()
		var bot := who[1]
		var brain := bot.brain
		brain.level = level
		brain.target = who[0]
		var tries := 0
		for i in 300:
			brain._parry_in = -1.0
			brain._punish_left = 0.0
			brain.clock = _game.clock()
			who[0].strike_at = -1.0
			brain.think(bot, _game.fighters.values(), TICK)
			who[0].strike_at = _game.clock() + 0.2
			brain.think(bot, _game.fighters.values(), TICK)
			tries += int(brain._parry_in >= 0.0 or brain.wants_parry)
		who[0].strike_at = -1.0
		_check(absf(tries / 300.0 - BotBrain.PARRIES[level]) < 0.1, "%s parries" % BotBrain.LEVEL_NAMES[level], "%d%%" % roundi(tries / 3.0))
	# For real: a bot that wants to turns the blade of the player away.
	var who := await _begin()
	var met := 0
	for i in 12:
		who[1].brain.level = BotBrain.Level.MASTER
		who[1].health = who[1].stats.max_health
		who[1].parry_ready_at = 0.0
		_game.bots_frozen = false
		who[0].teleport(Vector3(0, 0.05, 1.8))
		who[1].teleport(Vector3(0, 0.05, 0))
		who[1].brain._yaw = PI
		who[1].brain._swing_wait = 5.0
		who[0].health = who[0].stats.max_health
		var before := who[1].health
		_local._yaw = 0.0
		_local.press_attack(true)
		for tick in 30:
			await get_tree().physics_frame
			who[1].brain._swing_wait = 5.0
			if who[1].parry_met and who[1].health == before:
				met += 1
				who[1].parry_met = false
		await _wait(40)
	_check(met >= 2, "a master turns some of twelve heavy blows away", met)
