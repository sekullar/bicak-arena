extends Node
## Drak as a guest against a real host. Start both at once from the project folder:
##   godot --headless --path . res://tests/net_drak.tscn -- server
##   godot --headless --path . res://tests/net_drak.tscn -- guest
## Both print PASS or FAIL lines; the exit code is the failure count.

var _failures := 0
var _main: Node
var _match: Match
var _abilities: Abilities


func _ready() -> void:
	# Not "host" and "join", which the game itself understands.
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	if OS.get_cmdline_user_args().has("server"):
		await _host()
	else:
		await _guest()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(good: bool, what: String, detail: Variant = "") -> void:
	_failures += int(not good)
	print("%s  %s  %s" % ["PASS" if good else "FAIL", what, detail])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _guest_fighter() -> Fighter:
	for fighter: Fighter in _match.fighters.values():
		if fighter != _match.local_fighter():
			return fighter
	return null


## Stands still, keeps the guest supplied and checks what arrives.
func _host() -> void:
	_main._on_host_requested("Kurucu", 0)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(0.5)
	var me := _match.local_fighter()
	var drak := _guest_fighter()
	var seen := {}
	var lowest := me.stats.max_health
	for i in 900:
		await get_tree().physics_frame
		if not is_instance_valid(drak):
			break
		me.protected_until = 0.0
		if i < 5:
			me.teleport(Vector3.ZERO)
			_main.get_node("LocalPlayer")._yaw = 0.0
		if i % 60 == 0:
			drak.ultimate_charge = 350
			drak.ability_ready_at = [0.0, 0.0, 0.0]
		for status: StringName in drak.statuses:
			seen[status] = true
		lowest = mini(lowest, me.health)
	_check(seen.has(&"claws") and seen.has(&"pounce") and seen.has(&"bite") and seen.has(&"blood_cloud") and seen.has(&"feast"),
			"host saw every ability", seen.keys())
	_check(me.deaths == 1, "host was drunk empty from behind", [me.deaths, lowest])


func _guest() -> void:
	await _wait(2.0)
	_main._on_join_requested("Drak", 5, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	await _wait(2.0)
	var me := _match.local_fighter()
	var victim := _guest_fighter()
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	# The host looks along -Z towards nobody, so its back is at +Z.
	me.teleport(Vector3(0, 0, -9))
	local._yaw = PI
	local._pitch = 0.0
	await _wait(0.6)
	_check(_abilities.use(me, 1), "Q starts")
	await _wait(0.8)
	_check(victim.health == 80, "Q took 20", victim.health)
	_check(me.global_position.distance_to(_abilities._seen_position(victim)) < 4.0 and not me.hands_busy(), "arrived", me.global_position)
	_check(me.has_status(&"bite"), "combo is open")
	_check(_abilities.use(me, 2), "E starts")
	await _wait(0.4)
	_check(victim.health == 80 and me.health == 100, "E takes nothing", victim.health)
	_check(is_equal_approx(me.sprint_scale, 1.5), "sprint is faster")
	_check(_abilities.use(me, 0), "C starts")
	await _wait(0.7)
	_check(victim.health == 65 and me.health == 100, "C took 15, paid 10 and got 10 back", [victim.health, me.health])
	_check(not me.has_status(&"blood_cloud"), "and ended the cloud")
	me.teleport(Vector3(12, 0, -9))
	await _wait(0.5)
	me.cooldowns[1] = 0.0
	_check(_abilities.use(me, 1), "Q beside the victim")
	await _wait(0.65)
	_check(me.has_status(&"stun") and victim.health == 65, "a miss stuns", me.statuses.keys())
	await _wait(0.8)
	_check(not me.is_disabled() and not me.hands_busy(), "not for long")
	me.teleport(Vector3(0, 0, 5))
	local._yaw = 0.0
	local._pitch = -0.1
	victim = _guest_fighter()
	await _wait(1.2)
	_check(absf(wrapf(victim.look_yaw, -PI, PI)) < 1.2, "host shows its back", victim.look_yaw)
	_check(_abilities.use(me, 3), "X starts")
	await _wait(0.9)
	_check(not victim.alive and me.kills == 1, "X killed", victim.health)
	print("reveal ", me.has_status(&"reveal"), " health ", me.health)
	_check(me.has_status(&"reveal"), "everyone is revealed")
	await _wait(1.0)
