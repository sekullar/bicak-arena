extends "res://tests/net_drak.gd"
## Zappi as a guest against a real host, started like net_drak:
##   godot --headless --path . res://tests/net_zappi.tscn -- server
##   godot --headless --path . res://tests/net_zappi.tscn -- guest


func _host() -> void:
	_main._on_host_requested("Kurucu", 1)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(0.5)
	var me := _match.local_fighter()
	var zappi := _guest_fighter()
	var seen := {}
	var rode := 0.0
	for i in 1020:
		await get_tree().physics_frame
		if not is_instance_valid(zappi):
			break
		me.protected_until = 0.0
		if i < 5:
			me.teleport(Vector3.ZERO)
			_main.get_node("LocalPlayer")._yaw = 0.0
		if i % 60 == 0:
			zappi.ultimate_charge = 350
			zappi.ability_ready_at = [0.0, 0.0, 0.0]
		for status: StringName in zappi.statuses.keys() + me.statuses.keys():
			seen[status] = true
		if zappi.has_status(&"ride") and zappi.visual != null:
			rode = maxf(rode, zappi.visual.global_position.distance_to(Vector3(0, 0, 5)))
	_check(rode > 8.0, "host saw him fly", rode)
	_check(seen.has(&"spark") and seen.has(&"bolt") and seen.has(&"slow") and seen.has(&"charged"), "host saw every ability", seen.keys())


func _guest() -> void:
	await _wait(2.0)
	_main._on_join_requested("Zappi", 6, "127.0.0.1")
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
	await _wait(1.0)
	_check(victim.health == 125 and victim.has_status(&"slow"), "C took 15 and slows", victim.health)
	_check(me.has_status(&"conductor"), "conductor is offered")
	me.teleport(Vector3(0, 0, -5))
	await _wait(0.2)
	_check(_abilities.use(me, 1), "Q starts")
	await _wait(0.6)
	_check(victim.health == 110 and me.global_position.z > 3.0, "Q went through and took 15", [victim.health, me.global_position])
	_check(me.cooldowns[1] == 0.0, "and is ready again", me.cooldowns[1])
	_check(me.has_status(&"rod"), "lightning rod is offered")
	local._yaw = 0.0
	await _wait(0.3)
	_check(_abilities.use(me, 2), "E starts")
	await _wait(0.4)
	_check(victim.health == 64, "E took 46 at once", victim.health)
	await _wait(0.4)
	var from := me.global_position
	_check(_abilities.use(me, 3), "X starts")
	await _wait(0.75)
	_check(me.is_riding() and me.global_position.distance_to(from) > 10.0, "flies himself", me.global_position)
	await _wait(2.6)
	_check(me.global_position.distance_to(from) < 0.5 and not me.is_riding(), "is back", me.global_position)
	_check(not victim.alive or me.kills == 1, "X killed on the way back", victim.health)
	print("points ", me.ultimate_charge)
	await _wait(1.0)
