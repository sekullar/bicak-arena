extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_bots.tscn
## Bots with levels: what the menu sets, how they fight, and that they leave for friends. Exit code is the failure count.

## Long enough that chance does not decide who strikes more often.
const PACE_SECONDS := 40.0

var _failures := 0
var _main: Node
var _menu: Control
var _game: Match
var _strikes: Dictionary[int, int] = {}


func _ready() -> void:
	seed(5)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_menu = _main.get_node("Menus/MainMenu")
	_game = _main.get_node("Match")
	_game.fighter_attacked.connect(func(fighter: Fighter, _heavy: bool) -> void:
		_strikes[fighter.id] = _strikes.get(fighter.id, 0) + 1)
	await _wait(3)
	_test_tables()
	await _test_menu()
	await _test_fill()
	await _test_crowd()
	await _test_answer()
	await _test_pace()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _bots() -> Array[Fighter]:
	var result: Array[Fighter] = []
	for fighter: Fighter in _game.fighters.values():
		if fighter.brain != null:
			result.append(fighter)
	return result


## Practice with so many bots of a level; the player stands still and cannot die.
func _begin(bots: int, level: BotBrain.Level) -> Fighter:
	_menu._hosting = false
	_menu._bots_box.value = bots
	_menu._select_bot_level(level, false)
	_main._on_practice_requested("Sen", 0)
	await _wait(5)
	_game.kills_to_win = 1000
	_game.time_left = 10000.0
	_strikes.clear()
	return _game.local_fighter()


## Every level plays at least as well as the one below it.
func _test_tables() -> void:
	var better := true
	for level in range(1, BotBrain.LEVEL_NAMES.size()):
		better = better and BotBrain.REACTION[level] < BotBrain.REACTION[level - 1] \
				and BotBrain.TURN_SPEED[level] > BotBrain.TURN_SPEED[level - 1] and BotBrain.AIM_ERROR[level] < BotBrain.AIM_ERROR[level - 1] \
				and BotBrain.SERIES[level].y >= BotBrain.SERIES[level - 1].y and BotBrain.PAUSE[level].y < BotBrain.PAUSE[level - 1].y \
				and BotBrain.ANSWERS_MISS[level] > BotBrain.ANSWERS_MISS[level - 1] \
				and BotBrain.ABILITY_WAIT[level] < BotBrain.ABILITY_WAIT[level - 1] and BotBrain.ATTACKERS[level] > BotBrain.ATTACKERS[level - 1]
	_check(better, "every level is better than the one below")


func _test_menu() -> void:
	_menu._open_match(false)
	_check(_menu.bots(_menu._hosting) == 3 and _menu.bot_level() == BotBrain.Level.NORMAL, "three normal bots, as always", [_menu.bots(_menu._hosting), _menu.bot_level()])
	_check(not _menu._fill_button.visible, "practice needs no button for them")
	await _begin(5, BotBrain.Level.HARD)
	var bots := _bots()
	_check(bots.size() == 5 and bots.all(func(bot: Fighter) -> bool: return bot.brain.level == BotBrain.Level.HARD), "number and level from the menu", bots.size())
	_main._tools.toggle_bots()
	await _wait(2)
	_check(_bots().is_empty(), "F4 takes them out")
	_main._tools.toggle_bots()
	await _wait(2)
	bots = _bots()
	_check(bots.size() == 5 and bots[0].brain.level == BotBrain.Level.HARD and bots[0].player_name == "Bot 1", "and brings the same back", bots.size())
	await _begin(0, BotBrain.Level.EASY)
	_check(_game.fighters.size() == 1, "practice alone", _game.fighters.size())


func _test_fill() -> void:
	_menu._open_match(true)
	_check(_menu._fill_button.visible and _menu.bots(_menu._hosting) == 0, "among friends there are none unless the host wants them", _menu.bots(_menu._hosting))
	_menu._bots_box.value = 3
	_menu._fill_button.button_pressed = true
	_check(_menu.bots(_menu._hosting) == 3, "the button brings them", _menu.bots(_menu._hosting))
	_menu._fill_button.button_pressed = false
	# The same steps as in a hosted game, without a port.
	await _begin(3, BotBrain.Level.NORMAL)
	_game.fill_to = 4
	_bots()[1].kills = 5
	_game._admit(77, "Arkadaş", 0)
	_game._fill_up()
	await _wait(2)
	_check(_bots().size() == 2 and _game.people() == 2, "a friend takes the place of a bot", [_bots().size(), _game.people()])
	_check(_bots().any(func(bot: Fighter) -> bool: return bot.kills == 5), "the best bot stays")
	for i in 3:
		_game._admit(80 + i, "Arkadaş", 0)
	_game._fill_up()
	await _wait(2)
	_check(_bots().is_empty() and _game.people() == 5, "enough people, no bots", _game.people())
	for i in 3:
		_game.remove_fighter(80 + i)
	_game.remove_fighter(77)
	_game._fill_up()
	await _wait(2)
	_check(_bots().size() == 3, "they come back when everybody has left", _bots().size())
	_check(_bots()[0].player_name != _bots()[1].player_name, "every bot has its own name")


## How many bots strike at somebody who just stands there.
func _test_crowd() -> void:
	for level: BotBrain.Level in [BotBrain.Level.EASY, BotBrain.Level.NORMAL]:
		var me := await _begin(5, level)
		me.teleport(Vector3(0, 0.1, 0))
		for bot in _bots():
			# Nothing else to go for: the others cannot be seen.
			bot.statuses[&"vanished"] = 10000.0
		var going := 0
		var ticks := 0
		var struck := 0
		for i in 60 * 12:
			await get_tree().physics_frame
			me.health = me.stats.max_health
			me.velocity = Vector3.ZERO
			me.global_position = Vector3(0, me.global_position.y, 0)
			var near := 0
			for bot in _bots():
				bot.health = bot.stats.max_health
				if bot.brain.target == me and not bot.brain._must_wait:
					near += 1
			if i > 60:
				going += near
				ticks += 1
			struck = _strikes.size()
		# They look around four times a second, so for a moment there may be one more.
		var usual := going / float(ticks)
		_check(struck >= 1 and usual <= BotBrain.ATTACKERS[level] + 0.35, "%s: not everybody at once" % BotBrain.LEVEL_NAMES[level], "%.2f of 5 go for the player" % usual)


## A blow that goes past is answered as often as the level says.
func _test_answer() -> void:
	for level in BotBrain.LEVEL_NAMES.size():
		var me := await _begin(1, level)
		_game.bots_frozen = true
		var bot := _bots()[0]
		var brain := bot.brain
		me.teleport(Vector3(0, 0.1, 6))
		bot.teleport(Vector3(0, 0.1, 0))
		await _wait(3)
		var answers := 0
		for i in 300:
			brain._punish_left = 0.0
			brain._answer_in = -1.0
			me.strike_at = 1.0
			brain.think(bot, _game.fighters.values(), 1.0 / 60.0)
			me.strike_at = -1.0
			brain.think(bot, _game.fighters.values(), 1.0 / 60.0)
			if brain._answer_in >= 0.0:
				answers += 1
		_check(absf(answers / 300.0 - BotBrain.ANSWERS_MISS[level]) < 0.1, "%s answers a miss" % BotBrain.LEVEL_NAMES[level], "%d%%" % roundi(answers / 3.0))
		# Not when it was hit.
		answers = 0
		for i in 50:
			brain._punish_left = 0.0
			brain._answer_in = -1.0
			bot.health = 100
			brain.think(bot, _game.fighters.values(), 1.0 / 60.0)
			me.strike_at = 1.0
			brain.think(bot, _game.fighters.values(), 1.0 / 60.0)
			me.strike_at = -1.0
			bot.health = 80
			brain.think(bot, _game.fighters.values(), 1.0 / 60.0)
			if brain._answer_in >= 0.0:
				answers += 1
		_check(answers == 0, "  but not a hit", answers)


## Better bots strike more often at somebody who only stands there, and nobody strikes faster than the weapon allows.
func _test_pace() -> void:
	var counts: Array[int] = []
	for level in BotBrain.LEVEL_NAMES.size():
		var me := await _begin(1, level)
		me.teleport(Vector3(0, 0.1, 0))
		_bots()[0].teleport(Vector3(0, 0.1, 4))
		for i in int(60 * PACE_SECONDS):
			await get_tree().physics_frame
			me.health = me.stats.max_health
			me.velocity = Vector3.ZERO
			me.global_position = Vector3(0, me.global_position.y, 0)
		counts.append(_strikes.get(_bots()[0].id, 0))
	_check(counts[0] >= 3 and counts[1] > counts[0] and counts[3] > counts[1], "better bots strike more often", counts)
	_check(counts[3] <= ceili(PACE_SECONDS / _bots()[0].stats.weapon.cooldown(false)), "but not faster than the weapon")
