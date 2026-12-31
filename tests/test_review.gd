extends Node3D
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_review.tscn
## Faults that an outside review of reward, bots and parry found. Each check stands for one of them. Exit code is the failure count.

const C := 0
const Q := 1

var _failures := 0
var _main: Node
var _game: Match
var _local: LocalPlayer
var _abilities: Abilities


func _ready() -> void:
	seed(3)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_game = _main.get_node("Match")
	_local = _main.get_node("LocalPlayer")
	_abilities = _main.get_node("Abilities")
	await _wait(3)
	await _test_press_after_a_swing()
	await _test_no_way_out()
	await _test_stopped_blade()
	await _test_late_blow()
	await _test_thrown_or_stunned()
	await _test_bots_leave_the_keys_alone()
	await _test_waiting_bots()
	await _test_bots_that_parry()
	await _test_new_life()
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


## The player at 1.8 m in front of the first bot, further bots far away.
func _begin(character := 0, enemy := 0, bots := 1) -> Array[Fighter]:
	_main._on_practice_requested("Sen", character)
	await _wait(5)
	_game.bots_frozen = true
	_game.kills_to_win = 1000
	_abilities.dev_mode = false
	_game.remove_bots()
	_game.add_bots(bots)
	await _wait(2)
	var who: Array[Fighter] = [_game.local_fighter()]
	for fighter: Fighter in _game.fighters.values():
		if fighter.brain != null:
			who.append(fighter)
			fighter.teleport(Vector3(who.size() * 2.0 - 12.0, 0.05, 26.0))
	if enemy != who[1].character:
		who[1].next_character = enemy
		_game._respawn(who[1])
	who[0].teleport(Vector3(0, 0.05, 1.8))
	who[1].teleport(Vector3(0, 0.05, 0))
	_local._yaw = 0.0
	_local._pitch = 0.0
	who[1].look_yaw = PI
	await _wait(70)
	for fighter: Fighter in who:
		fighter.protected_until = 0.0
		fighter.health = fighter.stats.max_health
	return who


func _blow(attacker: Fighter, yaw: float, heavy := false) -> void:
	attacker.attack_ready_at = 0.0
	_game._begin_attack(attacker, heavy)
	attacker.strike_at = _game.clock()
	_game._resolve_strike(attacker, attacker.global_position, yaw, 0.0, _game.clock())


## Right after a swing into the air the host still waits for the blow. The parry has to work all the same.
func _test_press_after_a_swing() -> void:
	var who := await _begin()
	who[0].teleport(Vector3(0, 0.05, 6))
	await _wait(10)
	_local.press_attack(false)
	for i in 20:
		await _wait(1)
		if _local._window_left > 0.0:
			break
	_check(_local._window_left > 0.0, "a swing into the air is still open for a moment")
	_local.press_parry()
	_check(who[0].parry_until > _game.clock(), "a parry right after it is a real one", who[0].parry_until - _game.clock())


## Neither an ability nor an early swing gets anybody out of a parry.
func _test_no_way_out() -> void:
	var who := await _begin(HanzKit.CHARACTER)
	_local.press_parry()
	await _wait(3)
	_check(not _abilities.use(who[0], Q), "no ability while the weapon is held up")
	await _wait(13)
	_check(who[0].has_status(&"open") and not _abilities.use(who[0], Q), "none while it hangs low")
	await _wait(30)
	_check(_abilities.use(who[0], Q), "and again afterwards")
	who = await _begin()
	_game.parry._raise(who[0])
	await _wait(8)
	_game._begin_attack(who[0], false)
	_check(who[0].strike_at < 0.0 and who[0].parry_until > 0.0, "a changed game cannot strike its way out of a miss")


## A blade that was turned away does not reach the one behind.
func _test_stopped_blade() -> void:
	var who := await _begin(1, 0, 2)
	who[2].teleport(Vector3(0.4, 0.05, -0.3))
	who[2].look_yaw = PI
	await _wait(10)
	_blow(who[0], 0.0, true)
	_check(who[1].health < 100 and who[2].health < 100, "a wide blow hits both", [who[1].health, who[2].health])
	for i in [1, 2]:
		who[i].health = 100
		who[i].teleport(Vector3(0.4 * (i - 1), 0.05, -0.3 * (i - 1)))
	await _wait(10)
	_game.parry.press(who[1])
	_blow(who[0], 0.0, true)
	_check(who[1].health == 100 and who[2].health == 100, "a parry stops it for both", [who[1].health, who[2].health])


## A blow that waited for a parry meets the world as it is by then.
func _test_late_blow() -> void:
	var who := await _begin(5, HanzKit.CHARACTER)
	who[0].health = 50
	who[1].statuses[&"guard"] = 3.0
	_game._land(who[0], who[1], false, false, Vector3.FORWARD, Rewards.Style.BEHIND)
	_check(who[1].health == who[1].stats.max_health, "a guard raised in the meantime holds", who[1].health)
	who[1].statuses.clear()
	who[1].protected_until = _game.clock() + 1.0
	_game._land(who[0], who[1], false, false, Vector3.FORWARD, Rewards.Style.BEHIND)
	_check(who[0].health == 50 and _game.rewards.count_of(who[0].id, Rewards.Style.BEHIND) == 0, "no gain from somebody who cannot be hurt", who[0].health)


func _test_thrown_or_stunned() -> void:
	var who := await _begin()
	who[0].force_move(Vector3.UP * 4.0, 0.4, 0.0)
	_check(not _game.parry.can_press(who[0]), "no parry while thrown")
	who = await _begin()
	_game.parry.press(who[1])
	_abilities._set_status.rpc(who[1].id, &"stun", 0.15)
	_check(who[1].parry_until < 0.0 and who[1].model._ward_state == 0, "a stun ends the parry")
	await _wait(16)
	_check(not who[1].has_status(&"open"), "and it does not count as a miss")


## Only the own key press starts the short pause between two abilities.
func _test_bots_leave_the_keys_alone() -> void:
	var who := await _begin()
	_abilities._use_gap = 0.0
	who[1].cooldowns.fill(0.0)
	_check(_abilities.use(who[1], C), "a bot uses an ability")
	_check(_abilities.use(who[0], C), "the player can do the same at once")


## A bot that is not its turn does not throw abilities either.
func _test_waiting_bots() -> void:
	var who := await _begin()
	var used := [0]
	var count := func(fighter: Fighter) -> void: used[0] += int(fighter == who[1])
	_abilities.ultimate_used.connect(count)
	for waiting: bool in [true, false]:
		used[0] = 0
		who[1].brain._must_wait = waiting
		who[1].ultimate_charge = 100000
		_abilities._bot_wait[who[1].id] = 0.0
		_abilities._run_bot(who[1], 0.02)
		_check(used[0] == int(not waiting), "waits with abilities" if waiting else "uses them when it is its turn", used[0])
	_abilities.ultimate_used.disconnect(count)


## How often out of 100 a Usta bot starts to parry when the player begins a blow that lands after `left` seconds.
func _parries(who: Array[Fighter], left: float, rhythm: bool) -> int:
	var brain := who[1].brain
	brain.level = BotBrain.Level.MASTER
	brain.target = who[0]
	var tries := 0
	for i in 100:
		brain.clock = _game.clock()
		brain._parry_in = -1.0
		who[0].strike_at = -1.0
		brain.think(who[1], _game.fighters.values(), 0.02)
		brain._struck_at = brain.clock - (0.5 if rhythm else 5.0)
		who[0].strike_at = brain.clock + left
		brain.think(who[1], _game.fighters.values(), 0.02)
		tries += int(brain._parry_in >= 0.0 or brain.wants_parry)
	who[0].strike_at = -1.0
	return tries


func _test_bots_that_parry() -> void:
	var who := await _begin()
	var first := _parries(who, 0.06, false)
	var next := _parries(who, 0.06, true)
	var heavy := _parries(who, 0.3, false)
	_check(first == 0 and next > 20 and heavy > 20, "a quick blow out of nothing surprises a bot", [first, next, heavy])
	who[1].brain.parry_on = false
	_check(_parries(who, 0.3, true) == 0, "no parry when the match has none")


## Charge and slowness of the last life are gone, although it was only 2 seconds ago.
func _test_new_life() -> void:
	var who := await _begin(6)
	var zappi: ZappiKit = _abilities.zappi
	zappi._charged[Vector2i(who[0].id, who[1].id)] = _game.clock() + 3.0
	zappi._soaked[Vector2i(who[0].id, who[1].id)] = _game.clock() + 2.5
	_check(zappi.is_charged(who[0], who[1]), "charged")
	_game.hurt(who[1], who[0], 500, Vector3.ZERO)
	_check(not zappi.is_charged(who[0], who[1]) and zappi._soaked.is_empty(), "not any more after death")


## In the weapon race the reward outlives the change of the character.
func _test_race() -> void:
	_main._menu._select_mode(Match.Mode.RACE, false)
	var who := await _begin()
	var before := who[0].character
	_game.hurt(who[1], who[0], 500, Vector3.ZERO)
	await _wait(50)
	_check(who[0].character != before and who[0].has_status(&"rush"), "still fast in the new body", who[0].statuses.get(&"rush", 0.0))
	_main._menu._select_mode(Match.Mode.FREE, false)
