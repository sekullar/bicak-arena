extends Node3D
## Catches at their edges: a lost line in the middle of one, two hunters at one prey, keys pressed at the wrong moment.

var _failed := false


func _ready() -> void:
	await _test_reconnect_mid_catch()
	await _test_two_hunters_one_prey()
	await _test_hunter_disconnect_mid_catch()
	await _test_wolf_pounce_during_catch()
	await _test_mimic_bot_unmasks_before_split()
	await _test_mimic_e_right_after_embrace()
	await _test_revive_while_grabbed()
	await _test_delayed_mimic_pin_alarm_after_free()
	await _test_clock_of_a_catch()
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failed = _failed or not ok


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _open(dev: String) -> Node3D:
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._open_test_room()
	await _frames(5)
	game._on_dev(dev)
	await _frames(10)
	return game


func _close(game: Node3D) -> void:
	game._drop("")
	game.queue_free()
	await _frames(3)


func _add_player(game: Node3D, id: int, role: int, kind: int, at: Vector3) -> void:
	game.rules.players[id] = {
		"role": role,
		"kind": kind,
		"state": HorrorRules.State.UP,
		"hits": 0,
		"left": 0.0,
		"revived": 0.0,
		"safe_until": 0.0,
		"stunned_until": 0.0,
		"prey": 0,
		"hunter": 0,
	}
	game._add_body(id, role, at, kind)


## Allows takedown scenes to activate even if Mixamo clips are absent on disk.
func _ensure_clip(body: HorrorCreature, clip: String) -> void:
	if body == null or body._clips == null or body.has_scene(clip):
		return
	var anim := Animation.new()
	anim.length = 5.0
	body._clips._animations[clip] = anim
	body._clips._turns[clip] = {}
	body._clips._places[clip] = {}


func _press(game: Node3D, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	game._unhandled_input(event)


## A hunter who comes back in the middle of a catch has a new number.
func _test_reconnect_mid_catch() -> void:
	var game := await _open("survivor")
	var bot: int = game.BOT
	game._bot.frozen = true
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._bot.place(spot + Vector3(-1.2, 0.0, 0.0))
	game._bodies[1].pos = spot
	game._bodies[1].shown = spot
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].shown = game._bot.at
	_ensure_clip(game._bodies[bot].creature, "maul")
	_ensure_clip(game.takedown._own, "mauled")
	game.rules.players[1].safe_until = 0.0
	game.rules.players[bot].stunned_until = 0.0
	await _frames(3)
	game.rules.pin(bot, 1)
	await _frames(4)
	var active: bool = game.takedown.holds(1)
	# Same rename sequence as host _take_back().
	game.rules.rename(bot, 9)
	game.powers.rename(bot, 9)
	game._renamed(bot, 9)
	var scene_wolf: int = game.takedown._scenes[1].wolf if game.takedown.holds(1) else 0
	var ok: bool = active and game._bodies.has(scene_wolf) and scene_wolf == 9
	# Clear before next _process so the stale key does not throw during teardown.
	game.takedown.clear()
	_check(ok, "reconnect mid-catch updates takedown captor id (scene.wolf=%d, in_bodies=%s)" % [scene_wolf, game._bodies.has(scene_wolf)])
	await _close(game)


## The scene belongs to the one that holds the prey, not to whoever is nearest.
func _test_two_hunters_one_prey() -> void:
	var game := await _open("survivor")
	var bot: int = game.BOT
	game._bot.frozen = true
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._bodies[1].pos = spot
	game._bodies[1].shown = spot
	# Hunter A (bot, wolf) is stunned 0.5 m away.
	game._bot.place(spot + Vector3(-0.5, 0.0, 0.0))
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].shown = game._bot.at
	game.rules.players[bot].stunned_until = game.rules.clock + 2.0
	# Hunter B (id 7, witch) is 1.3 m away and performs the actual pin.
	_add_player(game, 7, HorrorRules.Role.WOLF, HorrorRules.Kind.WITCH, spot + Vector3(1.3, 0.0, 0.0))
	_ensure_clip(game._bodies[bot].creature, "maul")
	_ensure_clip(game._bodies[7].creature, "maul")
	_ensure_clip(game.takedown._own, "mauled")
	_ensure_clip(game.takedown._own, "lifted")
	game.rules.players[1].safe_until = 0.0
	await _frames(3)
	game.rules.pin(7, 1)
	await _frames(4)
	var scene_wolf: int = game.takedown._scenes[1].wolf if game.takedown.holds(1) else 0
	var stunned_mauls: bool = game._bodies[bot].creature.mauling
	_check(scene_wolf == 7 and not stunned_mauls,
			"two hunters on one prey use real captor 7, stunned hunter 2 does not maul (scene.wolf=%d, stunned.mauling=%s)" % [scene_wolf, stunned_mauls])
	await _close(game)


## A hunter whose line is gone tears nobody apart.
func _test_hunter_disconnect_mid_catch() -> void:
	var game := await _open("survivor")
	var bot: int = game.BOT
	game._bot.frozen = true
	game.rules.lone = false
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._bot.place(spot + Vector3(-1.0, 0.0, 0.0))
	game._bodies[1].pos = spot
	game._bodies[bot].pos = game._bot.at
	# Second survivor far away so downing player 1 does not end the hunt.
	_add_player(game, 7, HorrorRules.Role.SURVIVOR, 0, HorrorMap.place(1, 1) + Vector3(0.0, 0.05, 0.0))
	game._names[bot] = "Avci"
	game._keys[bot] = 222
	game.rules.players[1].safe_until = 0.0
	game.rules.players[bot].stunned_until = 0.0
	game.rules.pin(bot, 1)
	game._on_gone(bot)
	for i in 55:
		game.rules.tick(0.1)
	_check(game.rules.state_of(1) == HorrorRules.State.UP,
			"disconnected hunter releases prey instead of finishing maul (state=%d)" % game.rules.state_of(1))
	await _close(game)


## No leap out of a catch.
func _test_wolf_pounce_during_catch() -> void:
	var game := await _open("wolf")
	var bot: int = game.BOT
	game._bot.frozen = true
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._bot.place(spot + Vector3(-1.0, 0.0, 0.0))
	game._bodies[1].pos = spot
	game._bodies[bot].pos = game._bot.at
	game.rules.players[bot].safe_until = 0.0
	game.rules.players[1].stunned_until = 0.0
	game.rules.pin(1, bot)
	await _frames(4)
	game._cooldown = 0.0
	game._pounce_ready.clear()
	game._pounce()
	await _frames(2)
	_check(not game._pounces.has(1) and game._leap_in < 0.0,
			"wolf cannot pounce while pinning a prey (pounces=%s, leap_in=%.2f)" % [game._pounces.has(1), game._leap_in])
	await _close(game)


## The bot, too, stays a friend until the skin splits.
func _test_mimic_bot_unmasks_before_split() -> void:
	var game := await _open("bot_mimic")
	var bot: int = game.BOT
	game._bot.frozen = false
	game._bot.passive = true
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._bot.place(spot + Vector3(-1.0, 0.0, 0.0))
	game._bodies[1].pos = spot
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].shown = game._bot.at
	var to: Vector3 = game._bodies[1].pos - game._bodies[bot].pos
	game._bodies[bot].yaw = atan2(-to.x, -to.z)
	game._bot.disguise()
	game._bodies[bot].flags = HorrorPowers.MASKED | game.LIGHT
	game._bodies[bot].worn = true
	game.rules.players[1].safe_until = 0.0
	game.rules.players[bot].stunned_until = 0.0
	game.bot_delay = 0.0
	game.powers._ready_at.clear()
	game.powers.act(bot, "embrace")
	await _frames(3)
	var pinned: bool = game.rules.state_of(1) == HorrorRules.State.PINNED
	var still_masked: bool = (game._bodies[bot].flags & HorrorPowers.MASKED) != 0
	_check(pinned and still_masked,
			"mimic bot keeps MASKED flag during pre-split embrace (pinned=%s, flags=%d)" % [pinned, game._bodies[bot].flags])
	await _close(game)


## Right after taking hold no other key counts.
func _test_mimic_e_right_after_embrace() -> void:
	var game := await _open("mimic")
	var bot: int = game.BOT
	game._bot.frozen = true
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(spot)
	game._yaw = PI / 2.0
	game._bot.place(spot + Vector3(-1.2, 0.0, 0.0))
	game._bodies[1].pos = spot
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].shown = game._bot.at
	_ensure_clip(game.takedown._own, "maul")
	_ensure_clip(game.takedown._own_mask, "embrace")
	_ensure_clip(game._bodies[bot].creature, "embraced")
	game.rules.players[bot].safe_until = 0.0
	game.rules.players[1].stunned_until = 0.0
	game.powers.clear()
	await _frames(4)
	game._embrace()
	_press(game, KEY_E)
	await _frames(4)
	var pinned: bool = game.rules.state_of(bot) == HorrorRules.State.PINNED
	var scene_masked: bool = game.takedown.holds(bot) and game.takedown._scenes[bot].masked
	_check(pinned and game.powers.masked() and scene_masked,
			"pressing E right after embrace keeps mimic masked until split (masked=%s, scene.masked=%s)" % [game.powers.masked(), scene_masked])
	await _close(game)


## Whoever is dragged away helps nobody up.
func _test_revive_while_grabbed() -> void:
	var game := await _open("bot_witch")
	var bot: int = game.BOT
	game._bot.frozen = true
	# Keep player 1 out of the witch's line of fire.
	var away := HorrorMap.place(1, 1) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(away)
	game._bodies[1].pos = away
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	_add_player(game, 8, HorrorRules.Role.SURVIVOR, 0, spot)
	_add_player(game, 7, HorrorRules.Role.SURVIVOR, 0, spot + Vector3(0.0, 0.0, 0.5))
	game.rules.players[7].state = HorrorRules.State.DOWNED
	game.rules.players[7].left = 40.0
	game.rules.players[7].revived = 4.8
	game._holding[8] = true
	game._bot.place(spot + Vector3(4.0, 0.0, 0.0))
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].yaw = PI / 2.0
	game.rules.players[bot].stunned_until = 0.0
	await _frames(2)
	game.powers._shoot(bot)
	var grabbed: bool = game.powers.grabbed(8)
	await _frames(20)
	_check(grabbed and game.rules.state_of(7) == HorrorRules.State.DOWNED,
			"survivor grabbed by witch arm stops reviving downed friend (grabbed=%s, friend_state=%d)" % [grabbed, game.rules.state_of(7)])
	await _close(game)


## No alarm for a catch that is over before anybody could know of it.
func _test_delayed_mimic_pin_alarm_after_free() -> void:
	var game := await _open("bot_mimic")
	var bot: int = game.BOT
	game._bot.frozen = true
	var away := HorrorMap.place(1, 1) + Vector3(0.0, 0.05, 0.0)
	game._body.teleport(away)
	game._bodies[1].pos = away
	var spot := HorrorMap.place(3, 5) + Vector3(0.0, 0.05, 0.0)
	_add_player(game, 7, HorrorRules.Role.SURVIVOR, 0, spot)
	game._bot.place(spot + Vector3(-1.0, 0.0, 0.0))
	game._bodies[bot].pos = game._bot.at
	game._bodies[bot].shown = game._bot.at
	game._bodies[bot].worn = true
	_ensure_clip(game._bodies[bot].mask, "mauled")
	_ensure_clip(game._bodies[bot].mask, "embrace")
	_ensure_clip(game._bodies[bot].true_form, "maul")
	_ensure_clip(game._bodies[7].creature, "embraced")
	game.rules.players[bot].stunned_until = 0.0
	await _frames(2)
	var quiet: float = game.takedown.quiet_for(bot)
	game.rules.pin(bot, 7)
	await _frames(4)
	# Free survivor 7 well before SPLIT (1.55 s).
	game.rules.strike_wolf(1, bot)
	await _frames(4)
	game.ui.hud._red = 0.0
	await get_tree().create_timer(HorrorTakedown.SPLIT + 0.1).timeout
	_check(quiet > 0.0 and game.ui.hud._red <= 0.001,
			"delayed mimic pin alarm does not fire after early release (quiet=%.2f, hud._red=%.2f)" % [quiet, game.ui.hud._red])
	await _close(game)


## Over the network the word of a catch may come before the state; who had lost the line joins in the middle.
func _test_clock_of_a_catch() -> void:
	var game := await _open("survivor")
	game._bot.frozen = true
	game._solo = false
	var entry := {"left": HorrorRules.PIN_SECONDS - 0.03}
	_check(absf(game._since_caught(entry, -1.0, 0.016) - 0.016) < 0.001, "a catch begins at once, whichever word comes first")
	entry.left = HorrorRules.PIN_SECONDS - 3.0
	_check(absf(game._since_caught(entry, -1.0, 0.016) - 3.0) < 0.001, "whoever comes back joins it where it is")
	entry.left = HorrorRules.PIN_SECONDS - 3.0
	_check(absf(game._since_caught(entry, 2.9, 0.016) - 2.916) < 0.001, "a late packet does not make it jump")
	game._solo = true
	await _close(game)
