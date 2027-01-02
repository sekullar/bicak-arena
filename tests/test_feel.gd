extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_feel.tscn
## Click queue, hit window, lunge, directed reactions, momentum and slide. A number from 0 to 4 after `--` runs one
## part, so that they can run side by side. Exit code is the failure count.

const PLAYER := preload("res://scenes/player.tscn")
const WINDY := preload("res://characters/windy.tres")
const BULLI := preload("res://characters/bulli.tres")
const DELTA := 1.0 / 60.0

var _failures := 0
var _main: Node
var _game: Match
var _local: LocalPlayer
var _swings := 0
var _hits := 0
var _wish := Vector2.ZERO


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	var part := int(arguments[0]) if arguments.size() > 0 else -1
	if part < 0 or part == 0:
		await _test_momentum()
	if part < 0 or part == 1:
		await _test_slide()
	if part < 0 or part >= 2:
		_main = load("res://scenes/main.tscn").instantiate()
		add_child(_main)
		_game = _main.get_node("Match")
		_local = _main.get_node("LocalPlayer")
		_game.fighter_attacked.connect(func(who: Fighter, _heavy: bool) -> void: _swings += int(who == _game.local_fighter()))
		_game.fighter_damaged.connect(func(_victim: Fighter, who: Fighter, _push: Vector3) -> void: _hits += int(who == _game.local_fighter()))
	if part < 0 or part == 2:
		await _test_clicks()
		await _test_window()
		await _test_lunge()
	if part < 0 or part == 3:
		await _test_reaction()
		await _test_seen_slide()
		await _test_sound()
		await _test_weight()
		await _test_switch()
	if part < 0 or part == 4:
		await _test_swing()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


#region The body alone, on an endless floor

func _floor_and_motor(stats: CharacterStats, feel: bool) -> PlayerMotor:
	if get_node_or_null("Ground") == null:
		var ground := StaticBody3D.new()
		ground.name = "Ground"
		var form := CollisionShape3D.new()
		form.shape = WorldBoundaryShape3D.new()
		ground.add_child(form)
		add_child(ground)
	var motor: PlayerMotor = PLAYER.instantiate()
	motor.stats = stats
	add_child(motor)
	motor.teleport(Vector3(0, 0.05, 0))
	motor.carries_speed = feel
	motor.can_slide = feel
	for i in 5:
		await _tick(motor)
	return motor


func _tick(motor: PlayerMotor, move := Vector2.ZERO, sprint := false, slide := false, jump := false, yaw := 0.0) -> void:
	await get_tree().physics_frame
	var cmd := PlayerCommand.new()
	cmd.move = move
	cmd.sprint = sprint
	cmd.slide_pressed = slide
	cmd.jump_pressed = jump
	cmd.yaw = yaw
	motor.simulate(cmd, DELTA)


func _pace(motor: PlayerMotor) -> float:
	return Vector2(motor.velocity.x, motor.velocity.z).length()


## Ticks until a body of 20 m/s is back at its top speed.
func _ticks_to_settle(stats: CharacterStats, feel: bool, prepare := Callable()) -> int:
	var motor := await _floor_and_motor(stats, feel)
	motor.velocity = Vector3(0, 0, -20)
	if prepare.is_valid():
		prepare.call(motor)
	var ticks := 0
	while _pace(motor) > stats.sprint_speed + 0.2 and ticks < 200:
		await _tick(motor, Vector2(0, 1), true)
		ticks += 1
	motor.free()
	return ticks


func _test_momentum() -> void:
	for stats: CharacterStats in [WINDY, BULLI]:
		var who := stats.display_name
		var old := await _ticks_to_settle(stats, false)
		var expected := ceili((20.0 - stats.sprint_speed - 0.2) / stats.ground_accel * 60.0)
		_check(absi(old - expected) <= 1, who + " brakes as ever without the feel", [old, expected])
		var fresh := await _ticks_to_settle(stats, true)
		_check(fresh >= old * 1.8 and fresh <= 22, who + " keeps speed for longer, but not for ever", fresh)
		var pushed := await _ticks_to_settle(stats, true, func(motor: PlayerMotor) -> void: motor.shove())
		_check(absi(pushed - old) <= 1, who + " is not carried on by a blow", pushed)
	var motor := await _floor_and_motor(WINDY, true)
	motor.velocity = Vector3(0, 0, -20)
	for i in 24:
		await _tick(motor)
	_check(_pace(motor) < 0.1, "letting go of the keys stops", _pace(motor))
	motor.velocity = Vector3(0, 0, -20)
	for i in 6:
		await _tick(motor, Vector2(1, 1), true)
	_check(motor.velocity.x > 5.0 and _pace(motor) > 16.0, "speed turns along with the keys", motor.velocity)
	motor.velocity = Vector3(0, 0, -13)
	motor.speed_scale = 0.5
	for i in 6:
		await _tick(motor, Vector2(0, 1), true)
	_check(_pace(motor) < 7.0, "a slowed body slows down at once", _pace(motor))
	motor.free()


## Runs up, slides, and returns [seconds, metres, speed at the start, speed at the end].
func _slide(motor: PlayerMotor, sprint: bool) -> Array:
	for i in 50:
		await _tick(motor, Vector2(0, 1), sprint)
	await _tick(motor, Vector2(0, 1), sprint, true)
	var from := motor.global_position
	var first := _pace(motor)
	var ticks := 0
	var last := first
	while motor.is_sliding() and ticks < 100:
		last = _pace(motor)
		await _tick(motor, Vector2(0, 1), sprint)
		ticks += 1
	return [ticks * DELTA, motor.global_position.distance_to(from), first, last]


func _test_slide() -> void:
	for stats: CharacterStats in [WINDY, BULLI]:
		var who := stats.display_name
		var motor := await _floor_and_motor(stats, true)
		var short: Array = await _slide(motor, false)
		_check(absf(short[0] - PlayerMotor.SLIDE_SHORT) < 0.04 and absf(short[2] - stats.run_speed * PlayerMotor.SLIDE_BOOST) < 0.3, who + " slides out of a run", short)
		motor.free()
		motor = await _floor_and_motor(stats, true)
		var long: Array = await _slide(motor, true)
		_check(absf(long[0] - PlayerMotor.SLIDE_LONG) < 0.04 and absf(long[2] - stats.sprint_speed * PlayerMotor.SLIDE_BOOST) < 0.3 and long[3] > stats.sprint_speed * 0.95, who + " slides far out of a sprint", long)
		var again: Array = await _slide(motor, true)
		_check(long[1] > stats.sprint_speed * long[0] + 2.0, who + " gets well ahead of a sprint", [long[1], stats.sprint_speed * long[0]])
		_check(again[2] < stats.sprint_speed + 0.2, who + " gains nothing by sliding again at once", again)
		motor.free()

	var motor := await _floor_and_motor(WINDY, false)
	await _slide(motor, true)
	_check(_pace(motor) < WINDY.sprint_speed + 0.1 and not motor.is_sliding(), "a plain body does not slide")
	motor.free()

	motor = await _floor_and_motor(WINDY, true)
	await _tick(motor, Vector2.ZERO, false, true)
	_check(not motor.is_sliding(), "nobody slides while standing")
	motor.free()

	motor = await _floor_and_motor(WINDY, true)
	for i in 50:
		await _tick(motor, Vector2(0, 1), true)
	await _tick(motor, Vector2(0, 1), true, true)
	await _tick(motor, Vector2(0, 1), true, false, true)
	for i in 6:
		await _tick(motor, Vector2(0, 1), true)
	_check(not motor.is_sliding() and not motor.is_on_floor() and _pace(motor) > 16.5 and _pace(motor) < WINDY.sprint_speed * PlayerMotor.SLIDE_JUMP + 0.1,
			"a jump takes the speed along, within limits", _pace(motor))
	motor.free()

	motor = await _floor_and_motor(WINDY, true)
	for i in 50:
		await _tick(motor, Vector2(0, 1), true)
	motor.velocity = Vector3(0, 0, -26)
	await _tick(motor, Vector2(0, 1), true, true)
	await _tick(motor, Vector2(0, 1), true, false, true)
	_check(not motor.is_sliding() and _pace(motor) > 24.0, "the speed of an ability is not cut", _pace(motor))
	motor.free()

	motor = await _floor_and_motor(WINDY, true)
	for i in 50:
		await _tick(motor, Vector2(0, 1), true)
	await _tick(motor, Vector2(0, 1), true, false, true)
	var ticks := 0
	while not motor.is_sliding() and ticks < 90:
		await _tick(motor, Vector2(0, 1), true, not motor.is_on_floor())
		ticks += 1
	_check(motor.is_sliding() and motor.is_on_floor(), "held in the air, it slides on landing", ticks)
	motor.shove()
	_check(not motor.is_sliding(), "a blow ends the slide")
	motor.free()

	motor = await _floor_and_motor(WINDY, true)
	for i in 50:
		await _tick(motor, Vector2(0, 1), true)
	motor.jump_locked = true
	await _tick(motor, Vector2(0, 1), true, true)
	_check(not motor.is_sliding(), "no slide where jumping is locked")
	motor.free()

	# The best anybody can do: slide, jump out of it, land in the next slide.
	var ways: Array[float] = []
	for clever: int in [0, 1, 2, 3]:
		motor = await _floor_and_motor(WINDY, true)
		for i in 50:
			await _tick(motor, Vector2(0, 1), true)
		var from := motor.global_position
		for i in 600:
			# Straight away, in the middle of the slide, or never.
			var hop := motor.is_sliding() and (clever == 1 or clever == 2 and motor._slide_left < 0.5)
			await _tick(motor, Vector2(0, 1), true, clever > 0, hop)
		ways.append(motor.global_position.distance_to(from) / 10.0)
		motor.free()
	_check(ways.max() < ways[0] * 1.3, "slides and slide jumps stay within 30 % of a sprint", ways)

#endregion

#region The whole game

func _bots() -> Array:
	return _game.fighters.values().filter(func(fighter: Fighter) -> bool: return fighter.brain != null)


## A fresh practice with bots that stand far away.
func _begin(character := 0) -> Fighter:
	_main._on_practice_requested("Sen", character)
	await _wait(5)
	_game.bots_frozen = true
	var i := 0
	for bot: Fighter in _bots():
		bot.teleport(Vector3(-12 + 4 * i, 0.1, 26))
		i += 1
	var me := _game.local_fighter()
	me.teleport(Vector3(0, 0.1, 6))
	_local._yaw = 0.0
	_local._pitch = 0.0
	await _wait(90)
	for fighter: Fighter in _game.fighters.values():
		fighter.protected_until = 0.0
	_swings = 0
	_hits = 0
	return me


## Puts the first bot in front of the player, `distance` from middle to middle.
func _target(me: Fighter, distance: float) -> Fighter:
	var bot: Fighter = _bots()[0]
	me.teleport(Vector3(0, 0.05, 6))
	bot.teleport(Vector3(0, 0.05, 6 - distance))
	bot.health = 100000
	bot.protected_until = 0.0
	await _wait(20)
	_swings = 0
	_hits = 0
	return bot


func _test_clicks() -> void:
	for feel: bool in [true, false]:
		var me := await _begin()
		Feel.on = feel
		var cooldown := me.stats.weapon.cooldown(false)
		_local.press_attack(false)
		await _wait(2)
		_check(_swings == int(feel), "a click starts a swing" if feel else "the queue is off with the old feel", _swings)
		if not feel:
			break
		await _wait(roundi((cooldown - 0.12) * 60.0) - 2)
		_local.press_attack(false)
		await _wait(4)
		_check(_swings == 1, "the next click waits", _swings)
		await _wait(6)
		_check(_swings == 2, "and strikes as soon as the weapon is ready", _swings)
		await _wait(60)
		_local.press_attack(false)
		await _wait(3)
		_local.press_attack(false)
		await _wait(60)
		_check(_swings == 3, "a click long before that is forgotten", _swings)
		_local.press_attack(false)
		await _wait(roundi((cooldown - 0.12) * 60.0))
		_local.press_attack(false)
		_local.press_attack(true)
		await _wait(12)
		_check(_swings == 5 and me.swing_heavy, "the last click counts", [_swings, me.swing_heavy])
		await _wait(90)
		_local.press_attack(false)
		await _wait(roundi((cooldown - 0.12) * 60.0))
		_local.press_attack(false)
		_local.play_gesture(&"none", 0.1)
		await _wait(40)
		_check(_swings == 6, "an ability clears the queue", _swings)
	Feel.on = true


## The target steps into the blow `late` ticks after the strike.
func _late_hit(me: Fighter, late: int) -> int:
	var bot := await _target(me, 9.0)
	_local._run_weapon(0.0)
	_game.start_attack(false)
	me.weapon_timer.reset()
	me.weapon_timer.try_start(me.stats.weapon, false)
	me.swing_heavy = false
	_local._viewmodel.play_attack(false)
	var windup := ceili(me.stats.weapon.windup(false) * 60.0)
	await _wait(windup + late)
	bot.teleport(Vector3(0, 0.05, 4))
	bot.clear_history()
	await _wait(20)
	return _hits


func _test_window() -> void:
	var me := await _begin()
	_check(await _late_hit(me, 2) == 1, "whoever steps into the blow is hit", _hits)
	_check(await _late_hit(me, 14) == 0, "but not long afterwards", _hits)
	Feel.on = false
	_check(await _late_hit(me, 2) == 0, "the old feel has no window", _hits)
	Feel.on = true


## Swings and tells how far the body went.
func _lunge_length(me: Fighter, heavy: bool, move := Vector2.ZERO) -> float:
	var from := me.global_position
	_local._lunge.start(me, _game, move, heavy)
	for i in 40:
		await get_tree().physics_frame
	return Vector2(me.global_position.x - from.x, me.global_position.z - from.z).length()


func _test_lunge() -> void:
	var me := await _begin()
	var reach := me.stats.weapon.reach_of(false) + Melee.BODY_RADIUS
	await _target(me, reach + 0.6)
	_local.press_attack(false)
	await _wait(30)
	_check(_hits == 1, "a blow from just outside of the reach connects", [_hits, me.global_position.z])
	Feel.on = false
	await _target(me, reach + 0.6)
	_local._run_weapon(0.0)
	me.weapon_timer.reset()
	me.weapon_timer.try_start(me.stats.weapon, false)
	_game.start_attack(false)
	await _wait(30)
	_check(_hits == 0 and absf(me.global_position.z - 6.0) < 0.05, "not with the old feel", [_hits, me.global_position.z])
	Feel.on = true
	await _target(me, reach + 0.6)
	var quick := await _lunge_length(me, false)
	_check(quick > 0.7 and quick <= 0.85, "a quick step", quick)
	await _target(me, reach + 1.0)
	var heavy := await _lunge_length(me, true)
	_check(heavy > 1.2 and heavy <= 1.45, "a heavy step", heavy)
	await _target(me, 1.6)
	_check(await _lunge_length(me, true) < 0.05, "none towards somebody close")
	await _target(me, reach + 0.6)
	_check(await _lunge_length(me, true, Vector2(0, -1)) < 0.05, "none for whoever backs off")
	await _target(me, reach + 2.0)
	_check(await _lunge_length(me, true) < 0.05, "none towards somebody far away")
	var bot := await _target(me, reach + 0.6)
	_local._yaw = 0.8
	await _wait(2)
	_check(await _lunge_length(me, true) < 0.05, "none towards somebody beside the aim")
	_local._yaw = 0.0
	bot.statuses[&"vanished"] = 5.0
	await _wait(3)
	_check(bot.model._cloaked, "hides")
	_check(await _lunge_length(me, true) < 0.05, "none towards somebody hidden")
	bot.statuses.erase(&"vanished")
	await _target(me, 9.0)
	var decoy := Decoy.new()
	decoy.owner_id = bot.id
	add_child(decoy)
	decoy.global_position = me.global_position + Vector3(0, 0, -reach - 0.6)
	_game.decoys.append(decoy)
	_local._lunge.start(me, _game, Vector2.ZERO, false)
	_check(_local._lunge._target == decoy, "a decoy draws the step like a real enemy")
	decoy.owner_id = me.id
	_local._lunge.start(me, _game, Vector2.ZERO, false)
	_check(_local._lunge._target == null, "but not the own one")
	_game.decoys.erase(decoy)
	decoy.free()
	# Both high above the ground, as beside a drop.
	me.teleport(Vector3(0, 40, 6))
	bot.teleport(Vector3(0, 40, 6 - reach - 0.6))
	await _wait(2)
	_local._lunge.start(me, _game, Vector2.ZERO, true)
	var from := me.global_position
	await _wait(3)
	_check(absf(me.global_position.z - from.z) < 0.05, "none over a drop", me.global_position.z - from.z)


func _head(model: CharacterModel) -> Vector3:
	return model.to_local(model.head_position())


func _test_reaction() -> void:
	await _begin()
	for stats: CharacterStats in Match.CHARACTERS:
		var model: CharacterModel = load(stats.model_path).instantiate()
		add_child(model)
		model.global_position = Vector3(0, 0, 0)
		model.set_process(false)
		for i in 60:
			model._process(DELTA)
		var worst := INF
		for i in 4:
			for k in 60:
				model._process(DELTA)
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0)
			var before := _head(model)
			model.play_hit(1.0, way * 13.0)
			var most := 0.0
			for k in 5:
				model._process(DELTA)
				most = maxf(most, (_head(model) - before).dot(way))
			worst = minf(worst, most)
		_check(worst > 0.22, stats.display_name + " is thrown the way of the blow", worst)
		for k in 70:
			model._process(DELTA)
		_check(model._body_root.position.length() < 0.001 and model._body_root.basis.is_equal_approx(Basis.IDENTITY), stats.display_name + " stands again")
		model.rotation.y = 1.1
		model.play_death(Vector3(13, 0, 0))
		for k in 36:
			model._process(DELTA)
		var at := model._body_root.global_position - model.global_position
		var up := model._body_root.global_basis.y
		_check(at.x > 1.8 and absf(at.z) < 0.1 and up.normalized().x > 0.8, stats.display_name + " falls that way", at)
		model.free()

	var bot := await _target(_game.local_fighter(), 2.0)
	bot.health = 5
	_game.hurt(bot, _game.local_fighter(), 50, Vector3(0, 2, -4.5))
	await _wait(3)
	_check(not bot.alive and bot.model._fall_length > 0.9 and bot.model._fall_length < 1.7, "a killing blow throws the body", bot.model._fall_length)
	_check(_local._zoom > 5.0, "and is felt by the killer", _local._zoom)


func _test_seen_slide() -> void:
	var me := await _begin()
	var bot: Fighter = await _target(me, 9.0)
	bot.can_slide = true
	bot.velocity = Vector3(12, 0, 0)
	bot._slide_left = 0.6
	await _wait(14)
	_check(bot.shows_slide() and bot.model._sliding, "others see the slide")
	_check(_main.get_node("CombatEffects")._slides.has(bot.id), "with dust")
	await _wait(60)
	_check(not bot.shows_slide() and not bot.model._sliding, "and its end")
	_check(_main.get_node("CombatEffects")._slides.is_empty(), "the dust goes out")


func _hit_sounds() -> int:
	var count := 0
	for child in _game.get_children():
		if child is AudioStreamPlayer3D and child.has_meta("counted") == false \
				and (child.stream in CombatEffects.SOUNDS[&"hit_light"] or child.stream in CombatEffects.SOUNDS[&"hit_heavy"]):
			child.set_meta("counted", true)
			count += 1
	return count


func _test_sound() -> void:
	var me := await _begin()
	await _target(me, 1.8)
	_hit_sounds()
	_local.press_attack(false)
	var heard := 0
	for i in 30:
		await get_tree().physics_frame
		heard += _hit_sounds()
	_check(_hits == 1 and heard == 1, "an own hit is heard once", [_hits, heard])
	var bot: Fighter = _bots()[0]
	_game.hurt(bot, me, 5, Vector3(0, 0, -4.5))
	_check(_hit_sounds() == 1, "hits of abilities are heard too")
	_game.hurt(me, bot, 5, Vector3(0, 0, 4.5))
	_check(_hit_sounds() == 1, "and those of others")


func _deep_sounds() -> int:
	return _game.get_children().filter(func(child: Node) -> bool:
		return child is AudioStreamPlayer3D and child.stream in CombatEffects.SOUNDS[&"hit_deep"]).size()


## One quick hit at a target that is pushed away: [ticks it stood still, metres from its true place at the end,
## deep sounds, seconds of the flash, lean].
func _weigh_hit(me: Fighter) -> Array:
	var bot := await _target(me, 1.9)
	for child in _game.get_children():
		if child is AudioStreamPlayer3D:
			child.free()
	_local.press_attack(false)
	while _hits == 0:
		await get_tree().physics_frame
	var flash: float = bot.model._flash_length
	var lean: float = bot.model._recoil
	var deep := _deep_sounds()
	var from := bot.visual.global_position
	bot.velocity = Vector3(0, 0, -12)
	var still := 0
	while bot.visual.global_position.distance_to(from) < 0.01 and still < 60:
		await get_tree().physics_frame
		still += 1
	await _wait(60)
	return [still, bot.visual.global_position.distance_to(bot.global_position), deep, flash, lean]


func _test_weight() -> void:
	var me := await _begin()
	Feel.weighty = true
	var heavy := await _weigh_hit(me)
	Feel.weighty = false
	var plain := await _weigh_hit(me)
	Feel.weighty = true
	# Everybody is shown a little in the past, so a push is always seen some ticks late.
	_check(heavy[0] >= plain[0] - 2 and heavy[0] < 20 and heavy[1] < 0.05 and plain[1] < 0.05, "a struck body ends up in its true place", [heavy[0], plain[0], heavy[1]])
	_check(heavy[2] == 1 and plain[2] == 0, "a light hit has a deep sound too", [heavy[2], plain[2]])
	_check(heavy[3] < 0.06 and plain[3] > 0.14, "the flash is short", [heavy[3], plain[3]])
	_check(heavy[4] > plain[4] * 1.9, "a light hit bends the body twice as far", [heavy[4], plain[4]])

	# Somebody who runs past stops with the blade and catches up.
	var bot := await _target(me, 1.9)
	bot.carries_speed = false
	bot.velocity = Vector3(9, 0, 0)
	for i in 8:
		bot.velocity.x = 9.0
		await get_tree().physics_frame
	var health := bot.health
	var from := bot.visual.global_position
	bot.show_blow(Vector3(0, 0, -1.5), Feel.stop_seconds(1.5))
	var most := 0.0
	for i in 3:
		bot.velocity.x = 9.0
		await get_tree().physics_frame
		most = maxf(most, bot.visual.global_position.distance_to(from))
	_check(most < 0.01 and bot.model._held_left > 0.0, "whoever is struck while running stops for the blade", most)
	for i in 20:
		bot.velocity.x = 9.0
		await get_tree().physics_frame
	_check(bot.visual.global_position.x - from.x > 1.5 and bot.model._held_left <= 0.0, "and goes on", bot.visual.global_position.x - from.x)
	_check(bot.health == health, "a shown blow does no harm by itself")
	await _wait(60)
	bot = await _target(me, 1.9)
	bot.health = 1
	_local.press_attack(false)
	while bot.alive:
		await get_tree().physics_frame
	_check(bot.model._dead and bot.model._death_timer < -0.03, "a killed body falls when the blade lets go", bot.model._death_timer)
	await _wait(40)
	_check(bot.model._death_timer > 0.3 and bot.model._body_root.position.length() > 0.5, "and flies", bot.model._body_root.position)


## One swing from where the player stands: [farthest turn of the view in degrees, view at that moment, the way of
## the body, deep swing sounds, seconds for which the blade stuck].
func _swing_once(heavy: bool) -> Array:
	for child in _game.get_children():
		if child is AudioStreamPlayer3D:
			child.free()
	# Without the trembling, which is random.
	_local._shake = 0.0
	_local.press_attack(heavy)
	var most := 0.0
	var view := Vector3.ZERO
	var way := Vector3.ZERO
	var stuck := 0.0
	var deep := {}
	for i in 45:
		await get_tree().process_frame
		var turn: Vector3 = _local._kick
		if _local._viewmodel._attack_active and way == Vector3.ZERO:
			way = _local._viewmodel.body_way()
		if turn.length() > most:
			most = turn.length()
			view = turn
		stuck = maxf(stuck, _local._viewmodel._freeze_left)
		for child in _game.get_children():
			if child is AudioStreamPlayer3D and child.stream in CombatEffects.SOUNDS[&"swing_deep"]:
				deep[child.get_instance_id()] = true
	await _wait(75)
	return [rad_to_deg(most), view, way, deep.size(), stuck]


func _test_swing() -> void:
	for character in Match.CHARACTERS.size():
		var me := await _begin(character)
		Feel.weighty = true
		me.teleport(Vector3(0, 0.1, 6))
		_local._pitch = 0.1
		await _wait(20)
		var who: String = me.stats.display_name
		for heavy: bool in [false, true]:
			var hits := _hits
			var new := await _swing_once(heavy)
			Feel.weighty = false
			var old := await _swing_once(heavy)
			Feel.weighty = true
			var label := "%s %s" % [who, "heavy" if heavy else "quick"]
			_check(old[0] < 0.01 and old[3] == 0, label + ": nothing new in the feel before", [old[0], old[3]])
			_check(new[0] > 1.0 and new[0] < 5.0, label + ": a swing through the air pulls the view", new[0])
			var way: Vector3 = new[2]
			var view: Vector3 = new[1]
			_check(view.normalized().dot(way) > 0.95, label + ": along with the body", [view, way])
			var windup := me.stats.weapon.windup(heavy)
			_check(new[3] == int(windup > 0.1), label + ": deep air only for slow weapons", [windup, new[3]])
			_check(_hits == hits and is_equal_approx(_local._yaw, 0.0), label + ": the aim stays", _local._yaw)

	# Swinging on and on does not add up.
	await _begin(0)
	Feel.weighty = true
	_local._pitch = 0.1
	var single: float = (await _swing_once(false))[0]
	var most := 0.0
	for i in 8:
		_local.press_attack(false)
		for tick in 20:
			await get_tree().process_frame
			most = maxf(most, rad_to_deg(_local._kick.length()))
	_check(most < single * 1.5, "swinging on and on does not add up", [most, single])
	await _wait(60)

	# A wall: the blade sticks longer and is thrown back.
	var me := await _begin(0)
	Feel.weighty = true
	var post := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3, 4, 0.4)
	post.add_child(shape)
	add_child(post)
	post.global_position = me.global_position + Vector3(0, 1.5, -1.3)
	await _wait(10)
	_check(_game.predict_contact(me) == Match.Contact.WALL, "there is a wall")
	var new_wall := await _swing_once(false)
	Feel.weighty = false
	var old_wall := await _swing_once(false)
	Feel.weighty = true
	_check(new_wall[4] > 0.05 and old_wall[4] <= 0.041, "the blade sticks to a wall for longer", [new_wall[4], old_wall[4]])
	_check(new_wall[0] > old_wall[0], "and the view is thrown back", [new_wall[0], old_wall[0]])
	var shake: float = Graphics.shake
	Graphics.shake = 0.0
	post.free()
	await _wait(5)
	var calm := await _swing_once(false)
	Graphics.shake = shake
	_check(calm[0] < 0.01, "without shaking in the settings the view is not pulled", calm[0])


func _key(key: Key, ctrl := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	event.ctrl_pressed = ctrl
	return event


func _test_switch() -> void:
	_check(_key(KEY_CTRL, true).is_action_pressed("slide") and _key(KEY_SPACE, true).is_action_pressed("jump")
			and _key(KEY_Q, true).is_action_pressed("ability_q"), "other keys work while Ctrl is held")
	await _begin()
	_check(Feel.on and not Feel.weighty, "a match starts with the new feel, without the weight", Feel.label())
	Input.parse_input_event(_key(KEY_F6))
	await _wait(3)
	_check(not Feel.on and not Feel.has_weight(), "F6 brings back the old feel", Feel.label())
	Input.parse_input_event(_key(KEY_F6))
	await _wait(3)
	_check(Feel.has_weight(), "then adds the weight", Feel.label())
	Input.parse_input_event(_key(KEY_F6))
	await _wait(3)
	_check(Feel.on and not Feel.weighty, "and goes round", Feel.label())
	Input.parse_input_event(_key(KEY_F6))
	await _wait(3)
	_main._leave("", false)
	await _wait(3)
	_check(Feel.on and not Feel.weighty, "which ends with the practice", Feel.label())

#endregion
