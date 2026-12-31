extends Node3D
## The witch and the mimic: who is drawn, their bodies, the long arm, the way through the floor, the mask, the blood.

var _failed := false


func _ready() -> void:
	_test_kinds()
	await _test_bodies()
	await _test_witch_bot()
	await _test_own_witch()
	await _test_mimic()
	await _test_embrace()
	await _test_same_bearing()
	await _test_lure()
	await _test_blood()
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


func _test_kinds() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var roles := {1: HorrorRules.Role.WOLF, 2: HorrorRules.Role.WOLF, 3: HorrorRules.Role.WOLF, 4: HorrorRules.Role.SURVIVOR}
	var kinds := HorrorRules.draw_kinds(roles, random)
	_check(kinds.size() == 3 and kinds[1] != kinds[2] and kinds[2] != kinds[3] and kinds[1] != kinds[3], "three hunters are three monsters")
	kinds = HorrorRules.draw_kinds(roles, random, HorrorRules.Kind.WITCH)
	_check(kinds.values() == [1, 1, 1], "the host may choose the monster")
	var rules := HorrorRules.new(roles, 2, kinds)
	rules.rename(2, 9)
	_check(rules.kind_of(9) == HorrorRules.Kind.WITCH and rules.kind_of(4) == HorrorRules.Kind.WOLF, "a player who comes back stays the same monster")
	_check(HorrorUI.ROLE_NAMES.size() == 4 and HorrorUI.ROLE_HINTS.size() == 4 and HorrorUI.face(1, 2) == 3, "every role has a name and a hint")


func _test_bodies() -> void:
	for kind: int in [HorrorRules.Kind.WITCH, HorrorRules.Kind.MIMIC]:
		var name_: String = HorrorCreature.MODELS[kind]
		var creature := HorrorCreature.new(true, kind)
		add_child(creature)
		await _frames(3)
		var skeleton: Skeleton3D = creature.find_children("*", "Skeleton3D", true, false)[0]
		_check(skeleton.find_bone("finger5b_R") >= 0 and creature.head_point().y > 1.4, "%s stands upright and has fingers" % name_)
		creature.speed = 4.0
		creature.surface = Vector3.RIGHT
		await _frames(40)
		var hand := creature.joint("hand_L").origin.x
		_check(absf(hand) < 0.6, "%s holds on to the wall it climbs (%.2f)" % [name_, hand])
		creature.surface = Vector3.UP
		creature.speed = 0.0
		creature.swipe = 0.0
		var before := creature.joint("hand_R").origin
		var far := 0.0
		for i in 40:
			await get_tree().process_frame
			far = maxf(far, creature.joint("hand_R").origin.distance_to(before))
		_check(far > 0.4, "%s swings its claws (%.2f m)" % [name_, far])
		if kind == HorrorRules.Kind.WITCH:
			var limb := HorrorLongArm.new()
			add_child(limb)
			var goal := Vector3(0.0, 1.0, -7.0)
			limb.lay(Vector3(0.0, 1.3, 0.0), goal, 0.016)
			var farthest := 0.0
			for i in limb.joints:
				farthest = maxf(farthest, Vector2(limb._bits[i].position.x, limb._bits[i].position.y - 1.15).length())
			_check(limb.palm().distance_to(goal) < 0.12 and limb.joints >= 10 and farthest > 0.15 and farthest < 0.7,
					"the arm breaks its way seven metres out (%d joints, %.2f m aside)" % [limb.joints, farthest])
			limb.lay(Vector3(0.0, 1.3, 0.0), Vector3(0.0, 1.3, -0.2), 0.016)
			_check(not limb.visible and limb.joints == 0, "and folds away whole")
			limb.queue_free()
		creature.queue_free()


## The bot as the witch against the player.
func _test_witch_bot() -> void:
	var game := await _open("bot_witch")
	var bot: int = game.BOT
	_check(game.rules.kind_of(bot) == HorrorRules.Kind.WITCH and game._bodies[bot].creature.kind == HorrorRules.Kind.WITCH, "the panel makes the bot a witch")
	game._bot.frozen = true
	var spot := HorrorMap.place(4, 5) + Vector3(0, 0.05, 0)
	game._body.teleport(spot)
	game._yaw = -PI / 2
	await _frames(5)
	game.rules.players[1].safe_until = 0.0
	game._on_dev("bot_reach")
	_check(game.powers.busy(bot), "the witch gathers for the arm")
	var start: float = game._flat_gap(1, bot)
	var pulled := false
	for i in 200:
		await get_tree().physics_frame
		pulled = pulled or game.powers.dragged_by == bot
		if game.rules.state_of(1) == HorrorRules.State.PINNED:
			break
	_check(start > 2.5 and pulled and game.rules.state_of(1) == HorrorRules.State.PINNED, "the arm drags its prey in from %.1f m" % start)
	_check(game.powers.dragged_by == 0 and not game.powers.busy(bot), "and lets go of it there")

	# Through the floor: once dodged, once not.
	for dodge: bool in [true, false]:
		game._on_dev("heal")
		game.rules.players[bot].prey = 0
		game._body.teleport(spot)
		game._bot.place(spot + Vector3(9.0, 0, 0))
		game._bodies[bot].pos = game._bot.at
		await _frames(5)
		game.rules.players[1].safe_until = 0.0
		game.powers._ready_at.clear()
		game.powers._still[1] = {"at": game._bodies[1].pos, "seconds": 5.0}
		game.powers.act(bot, "sink")
		_check(game.powers.busy(bot), "she sinks into the floor")
		await _frames(30)
		if dodge:
			game._body.teleport(spot + Vector3(3.0, 0, 0))
		await _frames(45)
		_check((game.rules.state_of(1) == HorrorRules.State.PINNED) != dodge, "moving away saves" if dodge else "staying does not")
	await _close(game)


## The player as the witch against the bot, and a friend's knife on the arm.
func _test_own_witch() -> void:
	var game := await _open("witch")
	_check(game._kind == HorrorRules.Kind.WITCH and game._claws != null and game._knife == null, "the player is a witch")
	game._bot.frozen = true
	game._body.teleport(HorrorMap.place(4, 5) + Vector3(0, 0.05, 0))
	game._yaw = -PI / 2
	await _frames(5)
	game._on_dev("bot_here")
	game.rules.players[game.BOT].safe_until = 0.0
	await _frames(3)
	game.powers.press(KEY_E)
	await _frames(45)
	_check(game.powers._grabs.has(1), "E sends the arm out")
	# A third one cuts it.
	game.rules.players[7] = {"role": HorrorRules.Role.SURVIVOR, "kind": 0, "state": HorrorRules.State.UP, "hits": 0, "left": 0.0,
			"revived": 0.0, "safe_until": 0.0, "stunned_until": 0.0, "prey": 0, "hunter": 0}
	game._add_body(7, HorrorRules.Role.SURVIVOR, (game._bodies[1].pos + game._bodies[game.BOT].pos) / 2)
	_check(game.powers.cut(7) and game.powers._grabs.is_empty() and game.rules.players[1].stunned_until > game.rules.clock,
			"a friend's knife cuts the arm")
	_check(game.rules.state_of(game.BOT) == HorrorRules.State.UP, "and frees the prey")
	await _frames(60)
	_check(game.powers._arms.is_empty() and game._claws.reach_out == 0.0, "the arm is drawn in again")
	game.rules.players[1].stunned_until = 0.0
	game._cooldown = 0.0
	game._act("pounce", 0)
	_check(not game._is_beast() and not game._pounces.has(1), "climbing and leaping belong to the wolf")
	await _close(game)


func _test_mimic() -> void:
	var before := AudioServer.get_bus_effect_count(0)
	var game := await _open("bot_mimic")
	_check(AudioServer.get_bus_effect_count(0) == before + 2, "what reaches the ears is held back in this mode")
	var entry: Dictionary = game._bodies[game.BOT]
	_check(entry.creature == entry.mask and not entry.creature.wolf, "the mimic looks like one of them")
	game._bot.passive = true
	await _frames(90)
	_check(entry.flags & HorrorPowers.MASKED != 0 and entry.quiet, "and gives no sign of a hunter")
	game._bot.passive = false
	game._bot._lure = 0.0
	game._body.teleport(HorrorMap.place(4, 5) + Vector3(0, 0.05, 0))
	game._bot.place(HorrorMap.place(5, 5))
	entry.pos = game._bot.at
	game.rules.players[1].safe_until = 0.0
	var shown := false
	for i in 60 * 12:
		await get_tree().physics_frame
		shown = shown or entry.creature == entry.true_form
		if game.rules.players[1].hits > 0 or game.rules.state_of(1) != HorrorRules.State.UP:
			break
	_check(shown and (game.rules.players[1].hits > 0 or game.rules.state_of(1) != HorrorRules.State.UP), "close by it splits open and strikes")
	await _close(game)
	_check(AudioServer.get_bus_effect_count(0) == before, "and the arena sounds as before")

	game = await _open("mimic")
	_check(game.powers.masked() and game._knife != null and game._claws != null and game._torch != null, "the player begins in disguise")
	game._bot.frozen = true
	game._body.teleport(HorrorMap.place(1, 1) + Vector3(0, 0.05, 0))
	await _frames(3)
	game._click()
	_check(game.powers.masked(), "a swing at nothing is only a knife")
	game.powers.press(KEY_E)
	_check(not game.powers.masked(), "E tears the skin")
	await _frames(int(HorrorPowers.BARE_SECONDS * 60) + 10)
	_check(game.powers.masked(), "it closes again after a while")
	_check(not game._is_beast(), "and the mimic does not climb or leap")
	await _close(game)


## The bot stands `far` metres in front of the player, or behind.
func _before(game: Node3D, far: float) -> void:
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	game._body.teleport(spot)
	game._yaw = PI / 2
	game._bot.place(spot + Vector3(-far, 0, 0))
	for key: String in ["pos", "shown"]:
		game._bodies[game.BOT][key] = game._bot.at
	game.rules.players[game.BOT].safe_until = 0.0
	game.rules.players[1].stunned_until = 0.0
	await _frames(4)


func _press(game: Node3D, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	game._unhandled_input(event)


## As the mouse does it; without a window it cannot be captured, then what it would call.
func _right_click(game: Node3D) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		game._unhandled_input(event)
	else:
		print("NOTE  no captured mouse here")
		game._embrace()


func _renew(game: Node3D) -> void:
	game.powers.clear()
	game.rules.players[1].stunned_until = 0.0
	await _frames(4)


func _test_embrace() -> void:
	var game := await _open("mimic")
	var state: Dictionary = game.rules.players[game.BOT]
	# As the last one standing it would end the hunt when it falls.
	game._bot.frozen = true
	await _before(game, 2.3)
	_check(game.powers.masked() and "Sağ tık" in game.powers.told(), "the mimic is told how to take hold")
	game._embrace()
	await _frames(4)
	_check(state.state == HorrorRules.State.UP and not game.powers.masked(), "out of reach it grabs at nothing and its skin splits")
	_check(game.rules.players[1].stunned_until > game.rules.clock, "and it stands there for a moment")
	game.powers.press(KEY_E)
	_check(not game.powers.masked(), "E does not close it before its time")
	await _frames(int(HorrorPowers.BARE_SECONDS * 60) + 10)
	_check(game.powers.masked(), "then it closes again")
	await _before(game, 1.2)
	game._embrace()
	await _frames(4)
	_check(state.state == HorrorRules.State.UP and game.powers.masked(), "so soon after a try nothing happens")
	await _renew(game)
	await _before(game, -1.2)
	game._embrace()
	await _frames(4)
	_check(state.state == HorrorRules.State.UP and not game.powers.masked(), "nobody is caught behind its back")
	await _before(game, 1.2)
	game.powers.embrace_wait = 0.0
	game.powers._ready_at.clear()
	game._embrace()
	await _frames(4)
	_check(state.state == HorrorRules.State.UP, "torn open it cannot play the friend")
	await _renew(game)
	await _before(game, 1.3)
	_check("TUT" in game.powers.told(), "it is told when somebody is near enough")
	_right_click(game)
	await _frames(4)
	_check(state.state == HorrorRules.State.PINNED and game.rules.players[1].prey == game.BOT, "face to face it takes hold")
	_check(game.powers.masked(), "still a friend")
	game._click()
	_press(game, KEY_E)
	_right_click(game)
	await _frames(20)
	_check(game.powers.masked() and game.takedown.mine(), "no key spoils it")
	await _frames(100)
	_check(not game.powers.masked() and state.state == HorrorRules.State.PINNED, "until the skin splits over its prey")
	await _close(game)

	# A survivor of the machine trusts whoever looks like one of them.
	game = await _open("mimic")
	await _before(game, 5.0)
	await _frames(30)
	_check(game._bot.mood != "kaçıyor", "the bot does not run from a friend")
	game.powers.bare()
	await _frames(30)
	_check(game._bot.mood == "kaçıyor", "but from what comes out of it (%s)" % game._bot.mood)
	await _close(game)


## The mimic of the machine comes up to the player as a friend.
func _test_lure() -> void:
	var game := await _open("bot_mimic")
	var entry: Dictionary = game._bodies[game.BOT]
	game._body.teleport(HorrorMap.place(4, 5) + Vector3(0, 0.05, 0))
	game._bot.place(HorrorMap.place(5, 5))
	entry.pos = game._bot.at
	game._bot._lure = 6.0
	game.rules.players[1].safe_until = 0.0
	var honest := true
	for i in 60 * 10:
		await get_tree().physics_frame
		if game.rules.state_of(1) != HorrorRules.State.UP:
			break
		honest = honest and entry.creature == entry.mask
	_check(honest and game.rules.state_of(1) == HorrorRules.State.PINNED and game.rules.players[1].hits == 0,
			"the bot walks up as a friend and takes hold")
	await _close(game)


func _test_blood() -> void:
	var game := await _open("survivor")
	game._bot.frozen = true
	var at := HorrorMap.place(4, 5) + Vector3(0, 1.1, 0)
	for i in 30:
		game.blood.hit(at, Vector3(0, 0, -1), 1.0)
		await get_tree().physics_frame
	await _frames(120)
	var stains: int = game.blood.find_children("*", "Decal", true, false).size()
	_check(game.blood._stains.size() > 20 and stains <= HorrorBlood.MOST_STAINS + 4, "stains stay within bounds (%d)" % stains)
	_check(game.blood.get_child_count() <= stains + 2, "nothing else is left behind (%d)" % game.blood.get_child_count())
	game._event("hurt", [1, game.BOT, 2])
	await _frames(5)
	_check(game.ui.hud._lens.visible and game._punch.length() > 0.0, "a blow splashes the eye and throws the view")
	await _close(game)


## Standing before somebody the disguised mimic holds itself like any survivor.
func _test_same_bearing() -> void:
	var game := await _open("bot_mimic")
	game._bot.frozen = true
	game._bot.disguise()
	var spot: Vector3 = game._body.global_position
	game._bot.place(spot + Vector3(0.0, 0.0, -2.0))
	var bot: Dictionary = game._bodies[game.BOT]
	bot.pos = game._bot.at
	bot.yaw = PI
	var friend := HorrorCreature.new(false)
	game.add_child(friend)
	friend.global_position = spot + Vector3(1.0, 0.0, -2.0)
	friend.heading = Vector3.BACK
	var leans := [0.0, 0.0]
	for i in 60 * 5:
		await get_tree().process_frame
		if i > 60:
			leans[0] = maxf(leans[0], _head_lean(bot.creature))
			leans[1] = maxf(leans[1], _head_lean(friend))
	_check(bot.creature == bot.mask, "it is disguised")
	_check(absf(leans[0] - leans[1]) < 3.0, "its head is no more tilted than a survivor's (%.0f and %.0f degrees)" % leans)
	await _close(game)


## Degrees by which the head lies over to a side.
func _head_lean(body: HorrorCreature) -> float:
	var skeleton: Skeleton3D = body._skeleton
	var head := skeleton.find_bone("head")
	var turned := skeleton.global_basis * (skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse())
	return rad_to_deg(absf(asin(clampf(turned.orthonormalized().y.dot(body.global_basis.x.normalized()), -1.0, 1.0))))
