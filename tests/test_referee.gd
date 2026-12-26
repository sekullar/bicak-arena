extends "res://tests/test_abilities.gd"
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_referee.tscn
## Requests of a tampered game, the donkey and the page of the host. Exit code is the failure count.

const CHEAT := 77

var _referee: Referee


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	_referee = _match.referee
	await _test_dash_and_hook()
	await _test_follow_ups()
	await _test_cooldowns()
	await _test_every_ability_once()
	await _test_caught()
	await _test_place()
	await _test_reach()
	await _test_flying()
	_test_words()
	await _test_donkey()
	await _test_own_donkey()
	await _test_page()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


## A fighter whose body belongs to another computer, as the host sees it.
func _visitor(character: int) -> Fighter:
	await _begin(0)
	_abilities.dev_mode = false
	_match.remove_bots()
	_referee.auto_donkey = false
	var cheat := _match._admit(CHEAT, "Hileci", character)
	cheat.teleport(Vector3(0, 0.1, 0))
	await _wait(0.1)
	return cheat


func _ask(cheat: Fighter, action: int) -> void:
	_abilities._accept(cheat, action, cheat.global_position, 0.0, 0.0, cheat.global_position)


func _performed(action: int) -> Array:
	var seen := []
	_abilities.performed.connect(func(_fighter: Fighter, what: int) -> void:
		if what == action:
			seen.append(what))
	return seen


func _test_dash_and_hook() -> void:
	var cheat := await _visitor(0)
	var winds := func() -> int: return _match.get_children().filter(func(n: Node) -> bool: return n.scene_file_path.ends_with("dash_burst.tscn")).size()
	for i in 10:
		_abilities._dash(cheat, Vector3.FORWARD, 1.0)
	_check(winds.call() == 0, "no dash without the ability", winds.call())
	_ask(cheat, Abilities.Action.DASH)
	for i in 10:
		_abilities._dash(cheat, Vector3.FORWARD, 1.0)
	_check(winds.call() == 1, "one dash for each ability", winds.call())
	cheat = await _visitor(2)
	_ask(cheat, Abilities.Action.HOOK)
	_check(cheat.has_status(&"aim"), "a hook is announced")
	_abilities.foxi._throw_hook(cheat, cheat.global_position, 0.0, 0.0)
	_check(not cheat.has_status(&"aim"), "and spent by its throw")


func _test_follow_ups() -> void:
	var cheat := await _visitor(1)
	var charges := _performed(Abilities.Action.CHARGE)
	_ask(cheat, Abilities.Action.CHARGE)
	_check(charges.is_empty(), "no charge without a reveal")
	_ask(cheat, Abilities.Action.REVEAL)
	for i in 5:
		_ask(cheat, Abilities.Action.CHARGE)
	_check(charges.size() == 1, "one charge for each reveal", charges.size())
	cheat = await _visitor(4)
	var landings := _performed(Abilities.Action.LAND)
	_ask(cheat, Abilities.Action.LAND)
	_ask(cheat, Abilities.Action.CROW)
	for i in 5:
		_ask(cheat, Abilities.Action.LAND)
	_check(landings.size() == 1, "one landing for each flight", landings.size())
	cheat = await _visitor(7)
	var lowered := _performed(Abilities.Action.LOWER)
	_ask(cheat, Abilities.Action.LOWER)
	_ask(cheat, Abilities.Action.GUARD)
	for i in 5:
		_ask(cheat, Abilities.Action.LOWER)
	_check(lowered.size() == 1, "a guard is lowered once", lowered.size())


func _test_cooldowns() -> void:
	var cheat := await _visitor(0)
	var storms := _performed(Abilities.Action.TORNADO)
	for i in 30:
		_ask(cheat, Abilities.Action.TORNADO)
	_check(storms.size() == 1, "a cooldown cannot be skipped", storms.size())
	_check(_referee.blocked(cheat) >= Referee.STRIKES, "and trying is counted", _referee.blocked(cheat))
	var big := _performed(Abilities.Action.BIG_TORNADO)
	await _wait(Referee.HOLD + 0.2)
	_ask(cheat, Abilities.Action.BIG_TORNADO)
	_check(big.is_empty(), "nor the price of the ultimate")
	_match.begin()
	_match._restart_match()
	await _wait(0.2)
	_ask(cheat, Abilities.Action.TORNADO)
	_check(storms.size() == 2, "a new match starts with everything ready", storms.size())


## An honest player who uses each ability as soon as it is ready is never suspected.
func _test_every_ability_once() -> void:
	var refused := []
	for character in Match.CHARACTERS.size():
		var honest := await _visitor(character)
		for round_ in 2:
			for slot in 3:
				_ask(honest, Abilities.LOADOUT[character][slot])
				await _wait(0.3)
			await _wait(18.5)
		if _referee.blocked(honest) > 0:
			refused.append(Match.CHARACTERS[character].display_name)
	_check(refused.is_empty(), "honest players are left alone", refused)


func _test_caught() -> void:
	var cheat := await _visitor(0)
	var warned := [0]
	_referee.caught.connect(func(_who: Fighter) -> void: warned[0] += 1)
	_ask(cheat, Abilities.Action.TORNADO)
	_ask(cheat, Abilities.Action.TORNADO)
	_ask(cheat, Abilities.Action.TORNADO)
	_check(not _referee.is_held(cheat), "two mistakes are forgiven")
	await _wait(Referee.MEMORY + 0.5)
	cheat.ability_ready_at[0] = _match.clock() + 9.0
	_ask(cheat, Abilities.Action.TORNADO)
	_check(not _referee.is_held(cheat), "and forgotten")
	_ask(cheat, Abilities.Action.TORNADO)
	_ask(cheat, Abilities.Action.TORNADO)
	_check(_referee.is_held(cheat), "three are not")
	_match._begin_attack(cheat, false)
	_check(cheat.strike_at < 0.0, "no weapon meanwhile")
	await _wait(0.1)
	_check(warned[0] == 1, "the host is told once", warned[0])
	await _wait(Referee.HOLD)
	_referee.auto_donkey = true
	cheat.ability_ready_at[0] = _match.clock() + 9.0
	for i in 3:
		_ask(cheat, Abilities.Action.TORNADO)
	_check(cheat.donkey, "the next time as a donkey")
	_referee._sentences[_referee._key(cheat)] = 0.0
	await _wait(0.1)
	_check(not cheat.donkey, "for a while")
	_referee.auto_donkey = false


func _test_place() -> void:
	var cheat := await _visitor(0)
	var at := cheat.global_position
	var refused := 0
	# Far faster than any sprint, for two seconds.
	for i in 60:
		at += Vector3(0.7, 0, 0)
		refused += int(not _referee.allows_place(cheat, at))
		cheat.global_position = at
		await _wait(1.0 / 30.0)
	_check(refused == 0, "fast abilities are no offence", refused)
	await _wait(3.0)
	var jump := cheat.global_position + Vector3(80, 0, 0)
	_check(not _referee.allows_place(cheat, jump), "nobody jumps across the map")
	for i in 60:
		_referee.allows_place(cheat, jump)
		await _wait(1.0 / 30.0)
	_check(_referee.blocked(cheat) > 0, "and insisting is counted", _referee.blocked(cheat))


## A blade reaches from where its owner is, not from where a tampered game says.
func _test_reach() -> void:
	var cheat := await _visitor(4)
	var at := cheat.global_position
	_check(_match.claimed_place(cheat, at + Vector3(1.5, 0, 0)) == at + Vector3(1.5, 0, 0), "a small gap is the line")
	_check(_match.claimed_place(cheat, at + Vector3(4, 0, 0)) == at, "a long one is not")
	var wall := _abilities._ray(at + Vector3.UP * 0.9, at + Vector3(0, 0.9, -200))
	_check(not wall.is_empty(), "there is a wall")
	cheat.teleport(wall.position - Vector3(0, 0.9, -0.6))
	await _wait(0.1)
	_check(_match.claimed_place(cheat, cheat.global_position + Vector3(0, 0, -2.0)) == cheat.global_position, "nor is anything through a wall")
	_check(not Match.is_sane(Vector3(1e30, 0, 0)) and not Match.is_sane(Vector3(0, -2000, 0)) and not Match.is_sane(Vector3(NAN, 0, 0)) and Match.is_sane(Vector3(-50, 3, 9)), "absurd numbers are refused")


func _test_flying() -> void:
	var cheat := await _visitor(0)
	# On the very edge of a floor for a long time.
	await _wait(8.0)
	_check(_referee.blocked(cheat) == 0, "standing is allowed")
	cheat.teleport(Vector3(0, 14, 0))
	await _wait(4.0)
	_check(_referee.blocked(cheat) == 0, "a long flight as well")
	await _wait(5.0)
	_check(_referee.blocked(cheat) >= 1, "hanging in the air is not", _referee.blocked(cheat))


func _test_words() -> void:
	_check(Match.clean_name("  A\u200bl\u202ei\n ") == "Ali", "invisible letters are dropped", Match.clean_name("  A\u200bl\u202ei\n "))
	_check(Match.clean_name("Şükrü Çığ") == "Şükrü Çığ", "real ones stay")
	_check(Match.clean_name("x".repeat(100000)).length() == Match.MAX_NAME_LENGTH, "long names are cut")


func _test_donkey() -> void:
	var cheat := await _visitor(1)
	var usual: String = cheat.model.scene_file_path
	_ask(cheat, Abilities.Action.RAGE)
	_referee.set_donkey(cheat, true)
	_check(cheat.donkey and cheat.model is DonkeyModel and cheat.statuses.is_empty(), "a donkey, and nothing else goes on")
	_check(cheat.tag.text == "Eşek Hileci", "everyone can read it", cheat.tag.text)
	var rocks := _performed(Abilities.Action.ROCK)
	_ask(cheat, Abilities.Action.ROCK)
	_check(rocks.is_empty() and _referee.blocked(cheat) == 0, "without abilities")
	_match._begin_attack(cheat, true)
	_check(cheat.strike_at < 0.0 and cheat.model._attack_active, "it only brays")
	await _wait(0.5)
	var me := _match.local_fighter()
	cheat.protected_until = 0.0
	_match.hurt(cheat, me, 999, Vector3.ZERO)
	await _wait(4.0)
	_check(cheat.alive and cheat.donkey and cheat.model is DonkeyModel and cheat.visual.visible, "still one after its death")
	_match.hurt(cheat, me, 0, Vector3.ZERO)
	cheat.protected_until = 0.0
	_match.hurt(cheat, me, 999, Vector3.ZERO)
	_referee.set_donkey(cheat, false)
	_check(not cheat.visual.visible, "a dead body stays hidden")
	await _wait(4.0)
	_check(not cheat.donkey and cheat.model.scene_file_path == usual and cheat.visual.visible, "forgiven")
	_check(cheat.tag.text == "Hileci", "with the own name", cheat.tag.text)
	_match._transformed(cheat.id, 3, 100)
	_check(cheat.character == 3, "the weapon race still works")


func _test_own_donkey() -> void:
	await _begin(6)
	var me := _match.local_fighter()
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	_referee.set_donkey(me, true)
	await _wait(0.1)
	_check(local._viewmodel.scene_file_path == LocalPlayer.DONKEY_VIEW, "sees the own ears")
	_check(not _abilities.use(me, 0), "cannot use anything")
	_check(_main._notice.visible, "is told", _main._notice._label.text)
	for fighter: Fighter in _match.fighters.values():
		if fighter != me:
			_referee.set_donkey(fighter, true)
			fighter.brain = BotBrain.new()
	await _wait(6.0)
	_check(me.health == me.stats.max_health, "donkeys hurt nobody", me.health)
	_referee.set_donkey(me, false)
	await _wait(0.1)
	_check(local._viewmodel.scene_file_path == me.stats.viewmodel_path and _abilities.use(me, 0), "back again")


func _test_page() -> void:
	await _begin(0)
	var pause: PauseMenu = _main.get_node("Menus/Pause")
	var key := InputEventAction.new()
	key.action = "admin_page"
	key.pressed = true
	_main._unhandled_input(key)
	pause.admin.refresh()
	await _wait(0.1)
	_check(pause.visible and pause.admin.visible, "F5 opens the page")
	_press(pause.admin, "Eşek yap", 1)
	await _wait(0.1)
	var bot := _match.fighters.values()[1] as Fighter
	_check(bot.donkey, "the button makes a donkey", bot.player_name)
	_press(pause.admin, "İnsan yap", 0)
	await _wait(0.1)
	_check(not bot.donkey, "and a human")
	var count := _match.fighters.size()
	_press(pause.admin, "At", 0)
	await _wait(0.1)
	_check(_match.fighters.size() == count - 1, "throws out")
	_main._unhandled_input(key)
	_check(not pause.visible, "F5 closes it")
	_main._leave("", false)
	pause.open(false)
	_check(not pause._page_buttons[PauseMenu.ADMIN].visible and not pause.admin.visible, "not in the menu")
	pause.hide()


func _press(page: Control, text: String, which: int) -> void:
	var found := page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text)
	_check(found.size() > which, "button %s" % text)
	if found.size() > which:
		found[which].pressed.emit()
