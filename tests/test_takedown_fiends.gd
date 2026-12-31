extends "res://tests/test_takedown.gd"
## The catches of the witch and the mimic: the same demands as on that of the wolf, and what is their own:
## the prey hangs in the air, the friend is one until its skin splits.

const NAMES := {HorrorRules.Kind.WITCH: "witch", HorrorRules.Kind.MIMIC: "mimic"}


func _ready() -> void:
	for kind: int in NAMES:
		if ResourceLoader.exists(HorrorCreature.TAKEDOWN % ("cadi" if kind == HorrorRules.Kind.WITCH else "taklitci")):
			await _test_caught(kind)
			await _test_catching(kind)
			await _test_room(kind)
		else:
			print("SKIP  no clips of the %s here" % NAMES[kind])
		await _test_bare(kind)
	get_tree().quit(1 if _failed else 0)


func _open_as(role: int, kind: int) -> Node3D:
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	game.forced_kind = kind
	game._open_test_room()
	await _frames(5)
	if role == HorrorRules.Role.WOLF:
		game._restart_test(1)
		await _frames(5)
	game._bot.passive = true
	game._bot.frozen = true
	return game


func _free(game: Node3D, prey: int, wolf: int) -> void:
	game.rules.lone = false
	game.rules._release(prey, wolf)
	game.rules.players[prey].state = HorrorRules.State.UP


## Through the eyes of the prey.
func _test_caught(kind: int) -> void:
	var who: String = NAMES[kind]
	var mimic := kind == HorrorRules.Kind.MIMIC
	var game := await _open_as(HorrorRules.Role.SURVIVOR, kind)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, game.BOT, 1, spot, spot + Vector3(-1.5, 0, 0))
	var scenes: HorrorTakedown = game.takedown
	var entry: Dictionary = game._bodies[game.BOT]
	_check(entry.kind == kind and scenes.holds(1) and scenes.mine() and scenes._own.visible, "%s: the prey is in the scene and has a body of its own" % who)
	if mimic:
		await _until(game, 1, 1.0)
		_check(scenes.gentle(1) and entry.creature == entry.mask and entry.mask.visible and not entry.true_form.visible,
				"mimic: for a second and a half it is still the friend")
		await _until(game, 1, 1.75)
		_check(not scenes.gentle(1) and entry.creature == entry.true_form and entry.true_form.visible and not entry.mask.visible,
				"mimic: then the skin has split")
		_check(scenes.stands(game.BOT, Vector3.ZERO).distance_to(entry.creature.joint("chest").origin * Vector3(1, 0, 1) + Vector3(0, spot.y, 0)) < 0.35,
				"mimic: and it splits where it stands")
	var worst := 0.0
	var inside := 9.0
	var high := 0.0
	while scenes.holds(1) and scenes._scenes[1].t < 4.9:
		var t: float = scenes._scenes[1].t
		var own: Vector3 = scenes._own.joint("head").origin
		if t > 0.5:
			worst = maxf(worst, game._camera.global_position.distance_to(own))
			inside = minf(inside, game._camera.global_position.distance_to(entry.creature.joint("head").origin))
		if t > 1.6 and t < 3.4:
			high = maxf(high, scenes._own.joint("foot_L").origin.y - spot.y)
		if mimic and t > 2.4 and t < 3.9:
			high = maxf(high, entry.creature.head_point().distance_to(scenes._own.joint("neck").origin))
		await get_tree().process_frame
	_check(worst < 0.6, "%s: the prey sees it from its own head (%.2f m at most)" % [who, worst])
	_check(inside > 0.22, "%s: and never out of the inside of the other head (%.2f m at least)" % [who, inside])
	if mimic:
		_check(high < 0.45, "mimic: its mouth stays at the neck (%.2f m at most)" % high)
	else:
		_check(high > 0.35, "witch: the feet of the prey are off the floor (%.2f m)" % high)
	var torch: Node = scenes._scenes[1].torch
	_free(game, 1, game.BOT)
	await _frames(30)
	_check(not scenes.mine() and not scenes._own.visible and entry.creature.scene < 0.0, "%s: freed, the scene is over" % who)
	_check(not is_instance_valid(torch), "%s: the torch on the floor is gone" % who)
	_check(game._camera.global_position.y > 1.2, "%s: and the view stands again" % who)
	# Freed in the middle: before the split, and high in the air.
	await _pin(game, game.BOT, 1, spot, spot + Vector3(-1.5, 0, 0))
	await _until(game, 1, 1.2 if mimic else 2.6)
	_free(game, 1, game.BOT)
	await _frames(40)
	_check(not scenes.mine() and entry.creature.visible and entry.creature.scene < 0.0 and game._camera.global_position.y - spot.y < 2.0
			and game._camera.global_position.y - spot.y > 1.2, "%s: freed in the middle of it, both stand on the floor" % who)
	if mimic:
		_check(entry.mask.visible != entry.true_form.visible, "mimic: in one body, not in two")
	await _close(game)


## Through the eyes of the hunter.
func _test_catching(kind: int) -> void:
	var who: String = NAMES[kind]
	var mimic := kind == HorrorRules.Kind.MIMIC
	var game := await _open_as(HorrorRules.Role.WOLF, kind)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, 1, game.BOT, spot, spot + Vector3(-1.5, 0, 0))
	var scenes: HorrorTakedown = game.takedown
	var prey: HorrorCreature = game._bodies[game.BOT].creature
	_check(scenes.holds(game.BOT) and not game._claws.visible, "%s: it has its own body instead of the claws" % who)
	await _until(game, game.BOT, 1.0)
	if mimic:
		_check(scenes._own_mask.visible and not scenes._own.visible and game.powers.masked(), "mimic: it sees the sleeves it borrowed")
		await _until(game, game.BOT, 1.8)
		_check(scenes._own.visible and not scenes._own_mask.visible and not game.powers.masked(), "mimic: and then its own arms")
	else:
		_check(scenes._own.visible, "witch: it sees its own arms")
	await _until(game, game.BOT, 2.6)
	var gap := scenes._own.joint("hand_R").origin.distance_to(prey.joint("neck").origin)
	if mimic:
		gap = scenes._own.head_point().distance_to(prey.joint("neck").origin)
	_check(gap < 0.45, "%s: it has it by the neck (%.2f m)" % [who, gap])
	_free(game, game.BOT, 1)
	await _frames(40)
	_check(not scenes.mine() and not scenes._own.visible and game._claws.visible and prey.scene < 0.0, "%s: let go, it has its claws again" % who)
	_check(prey.global_position.y < spot.y + 0.1, "%s: and the prey stands on the floor (%.2f m)" % [who, prey.global_position.y - spot.y])
	await _close(game)


## Neither the thrown nor the one behind it ends inside a wall.
func _test_room(kind: int) -> void:
	var game := await _open_as(HorrorRules.Role.SURVIVOR, kind)
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var tried := 0
	var inside := 0
	for row in HorrorMap.plan.size():
		for column in HorrorMap.plan[row].length():
			var at := HorrorMap.place(column, row)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3(0.01, 1.5, 0), 1)).is_empty() \
					or HorrorMap.plan[row][column] in ["#", " "]:
				continue
			for turn in 4:
				var lie: Vector3 = game.takedown._room_for(at, Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 4.0), HorrorTakedown.BEHIND[kind])
				var from := at + Vector3.UP * 0.45
				tried += 1
				inside += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + lie * 1.9, 1)).is_empty()
						or not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - lie * (HorrorTakedown.BEHIND[kind] - 0.1), 1)).is_empty())
	_check(tried > 40 and inside == 0, "%s: room for both at every spot of the test map (%d of %d in a wall)" % [NAMES[kind], inside, tried])
	await _close(game)


## Without the clips the catch is as it was before.
func _test_bare(kind: int) -> void:
	var game := await _open_as(HorrorRules.Role.SURVIVOR, kind)
	var entry: Dictionary = game._bodies[game.BOT]
	for body: HorrorCreature in [game.takedown._own, entry.creature, entry.get("true_form"), entry.get("mask")]:
		if body != null and body._clips != null:
			for clip: String in ["maul", "mauled", "lifted", "embraced", "embrace"]:
				body._clips._animations.erase(clip)
	var spot := HorrorMap.place(3, 5) + Vector3(0, 0.05, 0)
	await _pin(game, game.BOT, 1, spot, spot + Vector3(-1.5, 0, 0))
	await _frames(60)
	_check(game.rules.state_of(1) == HorrorRules.State.PINNED and not game.takedown.mine() and not game.takedown._own.visible,
			"%s: without the clips it is held as before" % NAMES[kind])
	await _close(game)
