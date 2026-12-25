extends "res://tests/net_drak.gd"
## Hanz as a guest against a real host, started like net_drak:
##   godot --headless --path . res://tests/net_hanz.tscn -- server
##   godot --headless --path . res://tests/net_hanz.tscn -- guest


func _host() -> void:
	_main._on_host_requested("Kurucu", 1)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(0.5)
	var me := _match.local_fighter()
	var hanz := _guest_fighter()
	var seen := {}
	var blocked := [0]
	_match.swing_blocked.connect(func(_attacker: Fighter, _victim: Fighter) -> void: blocked[0] += 1)
	var last := 0.0
	for i in 1020:
		await get_tree().physics_frame
		if not is_instance_valid(hanz):
			break
		me.protected_until = 0.0
		if not me.is_disabled() and me.global_position.length() > 1.0:
			me.teleport(Vector3.ZERO)
		if i % 60 == 0:
			hanz.ultimate_charge = 350
			hanz.ability_ready_at = [0.0, 0.0, 0.0]
		for status: StringName in hanz.statuses.keys() + me.statuses.keys():
			seen[status] = true
		# Strike whoever holds the guard close by.
		if hanz.has_status(&"guard") and _match.clock() > last + 1.5 and hanz.global_position.length() < 3.0:
			last = _match.clock()
			var way := hanz.global_position - me.global_position
			_match._begin_attack(me, false)
			await _wait(me.stats.weapon.windup(false))
			_match._resolve_strike(me, me.global_position, atan2(-way.x, -way.z), 0.0, _match.clock())
	_check(blocked[0] > 0, "the guard turned the axe away", blocked[0])
	_check(seen.has(&"iai") and seen.has(&"guard") and seen.has(&"twin_cut") and seen.has(&"dragon") and seen.has(&"airborne"), "host saw every ability", seen.keys())


func _guest() -> void:
	await _wait(2.0)
	_main._on_join_requested("Hanz", 7, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	await _wait(2.0)
	var me := _match.local_fighter()
	var victim := _guest_fighter()
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	me.teleport(Vector3(0, 0, -9))
	local._yaw = PI
	local._pitch = 0.0
	await _wait(0.6)
	_check(_abilities.use(me, 0), "C starts")
	await _wait(0.8)
	_check(victim.health == 115 and me.global_position.z > 4.0, "C went through and took 25", [victim.health, me.global_position])
	_check(me.has_status(&"edge"), "sharper E is offered")
	me.teleport(Vector3(0, 0, 9))
	local._yaw = 0.0
	await _wait(0.4)
	_check(_abilities.use(me, 2), "E starts")
	await _wait(1.2)
	_check(victim.health == 59, "both cuts took 28", victim.health)
	me.teleport(Vector3(0, 0, 1.8))
	await _wait(0.3)
	var health := me.health
	_check(_abilities.use(me, 1), "Q starts")
	await _wait(2.2)
	_check(me.health == health and me.has_status(&"guard"), "unhurt behind the guard", me.health)
	_check(_abilities.use(me, 1), "Q again")
	await _wait(0.4)
	_check(not me.has_status(&"guard"), "guard is down")
	me.teleport(Vector3(0, 0, 9))
	await _wait(0.5)
	_check(_abilities.use(me, 3), "X starts")
	var top := 0.0
	for i in 96:
		await get_tree().physics_frame
		top = maxf(top, me.global_position.y)
	_check(top > 1.5, "flies up himself", top)
	await _wait(0.5)
	_check(not victim.alive or me.kills == 1, "X took 25 and 45", victim.health)
	await _wait(1.0)
