extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_rewards.tscn
## What a kill brings, hits with style, and starting the next match early. Exit code is the failure count.

var _failures := 0
var _main: Node
var _game: Match
var _local: LocalPlayer
var _styled: Array[int] = []
var _awards: Array = []


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_game = _main.get_node("Match")
	_local = _main.get_node("LocalPlayer")
	_game.rewards.styled.connect(func(styles: int) -> void: _styled.append(styles))
	_main.get_node("Story").awarded.connect(func(awards: Array) -> void: _awards = awards)
	await _test_health()
	await _test_speed()
	await _test_styles()
	await _test_next_match()
	await _test_race()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _begin(character := 0) -> Fighter:
	_main._on_practice_requested("Sen", character)
	await _wait(5)
	_game.bots_frozen = true
	_game.kills_to_win = 1000
	var me := _game.local_fighter()
	me.teleport(Vector3(0, 0.1, 6))
	var i := 0
	for bot in _bots():
		bot.teleport(Vector3(-12 + 4 * i, 0.1, 26))
		i += 1
	_local._yaw = 0.0
	_local._pitch = 0.0
	await _wait(70)
	for fighter: Fighter in _game.fighters.values():
		fighter.protected_until = 0.0
	_styled.clear()
	return me


func _bots() -> Array[Fighter]:
	var result: Array[Fighter] = []
	for fighter: Fighter in _game.fighters.values():
		if fighter.brain != null:
			result.append(fighter)
	return result


## Kills `victim` whatever protects it.
func _slay(victim: Fighter, attacker: Fighter) -> void:
	victim.protected_until = 0.0
	if not victim.alive:
		_game._respawn(victim)
		victim.protected_until = 0.0
	_game.hurt(victim, attacker, 9999, Vector3.ZERO)


func _test_health() -> void:
	var me := await _begin()
	var bots := _bots()
	me.health = 30
	_slay(bots[0], me)
	_check(me.health == 50, "a kill gives 20 health", me.health)
	me.health = me.stats.max_health - 5
	_slay(bots[1], me)
	_check(me.health == me.stats.max_health, "but never more than the character has", me.health)
	for i in 3:
		_slay(bots[2], bots[0] if bots[0].alive else bots[1])
	var killer := bots[1] if bots[1].alive else bots[0]
	for i in 3:
		_slay(bots[2], killer)
	me.health = 30
	_slay(killer, me)
	_check(me.health == 70, "whoever ends a series gets 40", me.health)
	me.health = 30
	_slay(killer, me)
	_check(me.health == 50, "only once", me.health)
	me.health = 30
	_game.hurt(me, me, 5, Vector3.ZERO)
	_check(me.health == 25 and not _game.rewards._series.has(bots[2].id), "hurting oneself brings nothing", me.health)
	# Drak heals with every hit.
	me = await _begin(5)
	me.health = 30
	_slay(_bots()[0], me)
	_check(me.health == 30 and me.has_status(&"rush"), "Drak gets the speed, but no health", me.health)


func _test_speed() -> void:
	var me := await _begin()
	_slay(_bots()[0], me)
	await _wait(3)
	_check(is_equal_approx(me.speed_scale, 1.15), "faster after a kill", me.speed_scale)
	await _wait(60)
	_slay(_bots()[1], me)
	await _wait(100)
	_check(me.has_status(&"rush"), "the next kill starts it again", me.statuses.get(&"rush", 0.0))
	await _wait(25)
	_check(not me.has_status(&"rush") and is_equal_approx(me.speed_scale, 1.0), "over after two seconds", me.speed_scale)
	me.statuses[&"rush"] = 1.0
	me.statuses[&"stun"] = 1.0
	await _wait(2)
	_check(me.speed_scale == 0.0, "nobody runs while stunned", me.speed_scale)
	me.statuses.clear()
	_slay(_bots()[2], me)
	_slay(me, _bots()[1])
	_check(not me.has_status(&"rush"), "death ends it")


## One quick hit by the local player: what the host said about it.
func _hit_once(me: Fighter, bot: Fighter, prepare: Callable) -> int:
	bot.health = 9999
	bot.protected_until = 0.0
	_styled.clear()
	prepare.call()
	_local.press_attack(false)
	var before := bot.health
	for i in 40:
		await get_tree().physics_frame
		if bot.health < before:
			break
	_check(bot.health < before, "  it was a hit")
	await _wait(30)
	return _styled[0] if _styled.size() > 0 else 0


func _test_styles() -> void:
	var me := await _begin()
	var bot := _bots()[0]
	var face := func(yaw: float) -> void:
		me.teleport(Vector3(0, 0.05, 6))
		bot.teleport(Vector3(0, 0.05, 4.2))
		bot.look_yaw = yaw
	# The bot looks at the player, who stands at +Z: yaw PI. With yaw 0 both look the same way.
	face.call(PI)
	await _wait(20)
	_check(await _hit_once(me, bot, func() -> void: pass) == 0, "a plain hit has no style", _styled)
	face.call(0.0)
	await _wait(20)
	_check(await _hit_once(me, bot, func() -> void: pass) == Rewards.Style.BEHIND, "from behind", _styled)
	face.call(PI)
	await _wait(20)
	_check(await _hit_once(me, bot, func() -> void:
		me.global_position.y += 1.3
		_local._pitch = -0.6
		me.velocity.y = 2.0) == Rewards.Style.AIR, "from the air", _styled)
	face.call(0.0)
	await _wait(20)
	_check(await _hit_once(me, bot, func() -> void:
		me.global_position.y += 1.3
		_local._pitch = -0.6
		me.velocity.y = 2.0) == Rewards.Style.AIR | Rewards.Style.BEHIND, "both at once", _styled)
	_check(_main._styles._word.text == "HAVADAN  +  ARKADAN", "the word on the screen", _main._styles._word.text)
	face.call(PI)
	_local._pitch = 0.0
	await _wait(20)
	_check(await _hit_once(me, bot, func() -> void:
		me.global_position.y += 0.4
		me.velocity.y = 1.0) == 0, "a small hop is nothing special", _styled)
	# Out of a slide.
	me.teleport(Vector3(0, 0.05, 9))
	await _wait(20)
	bot.look_yaw = PI
	_styled.clear()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	me.velocity = Vector3(0, 0, -13)
	var cmd := PlayerCommand.new()
	cmd.move = Vector2(0, 1)
	cmd.sprint = true
	cmd.slide_pressed = true
	me.can_slide = true
	me.simulate(cmd, 1.0 / 60.0)
	_check(me.is_sliding(), "  it slides")
	_check(_game.rewards.judge(me, bot, me.global_position, bot.global_position, Vector3.FORWARD) == Rewards.Style.SLIDE, "out of a slide")
	_check(_game.rewards.count_of(me.id, Rewards.Style.BEHIND) == 2 and _game.rewards.count_of(me.id, Rewards.Style.AIR) == 2, "counted for the awards")


func _test_next_match() -> void:
	var me := await _begin()
	for i in 3:
		_game.rewards.praise(me, Rewards.Style.BEHIND)
	_game._end_match()
	await _wait(5)
	_check(_awards.any(func(award: Array) -> bool: return award[0] == "SİNSİ" and award[2] == "3 kez arkadan"), "award for hits from behind", _awards)
	_check(_game.over and _game.time_left > 6.0 and _game.time_left <= 7.0, "seven seconds between matches", _game.time_left)
	await _wait(60)
	_main._unhandled_input(_key())
	await _wait(3)
	_check(not _game.over and me.kills == 0 and _game.rewards.count_of(me.id, Rewards.Style.BEHIND) == 0, "alone, Enter starts the next one at once", _game.time_left)
	# With others everybody has to want it. The host counts the people.
	_game._admit(77, "Misafir", 0)
	_game._end_match()
	await _wait(5)
	_game.rewards.vote()
	await _wait(5)
	_check(_game.over and _main._hud._votes == "Hazır: 1/2", "one of two is not enough", _main._hud._votes)
	_game.rewards._votes[77] = true
	await _wait(3)
	_check(not _game.over, "both are")
	_check(_main._hud._votes.is_empty(), "the count is gone", _main._hud._votes)
	_game._end_match()
	_game.rewards.vote()
	await _wait(3)
	_game.remove_fighter(77)
	await _wait(3)
	_check(not _game.over, "nobody waits for somebody who left")


func _key() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ENTER
	event.pressed = true
	return event


func _test_race() -> void:
	_main._menu._select_mode(Match.Mode.RACE, false)
	_main._on_practice_requested("Sen", 0)
	await _wait(5)
	_game.bots_frozen = true
	var me := _game.local_fighter()
	me.health = 30
	_slay(_bots()[0], me)
	_check(me.health == 30 and me.has_status(&"rush"), "the weapon race gives health in its own way", me.health)
	_main._menu._select_mode(Match.Mode.FREE, false)
