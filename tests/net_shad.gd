extends "res://tests/net_drak.gd"
## Shad as a guest against a real host, started like net_drak:
##   godot --headless --path . res://tests/net_shad.tscn -- server
##   godot --headless --path . res://tests/net_shad.tscn -- guest


func _host() -> void:
	_main._on_host_requested("Kurucu", 1)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(0.5)
	var me := _match.local_fighter()
	var shad := _guest_fighter()
	var seen := {}
	for i in 1020:
		await get_tree().physics_frame
		if not is_instance_valid(shad):
			break
		me.protected_until = 0.0
		if me.global_position.length() > 1.0:
			me.teleport(Vector3.ZERO)
		if i % 60 == 0:
			shad.ultimate_charge = 350
			shad.ability_ready_at = [0.0, 0.0, 0.0]
		for status: StringName in shad.statuses.keys():
			seen[status] = true
		if not _abilities.shad._shades.is_empty():
			seen[&"figure"] = true
	_check(seen.has(&"whirl") and seen.has(&"chain") and seen.has(&"figure") and seen.has(&"stepped") and seen.has(&"sharp") and seen.has(&"umbra"),
			"host saw every ability", seen.keys())


func _guest() -> void:
	await _wait(2.0)
	_main._on_join_requested("Shad", 8, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	await _wait(2.0)
	var me := _match.local_fighter()
	var victim := _guest_fighter()
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	me.teleport(Vector3(0, 0, 2))
	local._yaw = 0.0
	local._pitch = 0.0
	await _wait(0.6)
	_check(_abilities.use(me, 0), "C starts")
	await _wait(0.7)
	_check(victim.health == 125 and me.cooldowns[0] == 0.0, "C took 15 and is ready again", [victim.health, me.cooldowns[0]])
	me.teleport(Vector3(0, 0, 2))
	await _wait(0.3)
	_check(_abilities.use(me, 0), "second C")
	await _wait(1.6)
	_check(victim.health == 90, "17 and by itself 18 more", victim.health)
	me.teleport(Vector3(1.5, 0, 10))
	local._pitch = -0.17
	await _wait(0.4)
	_check(_abilities.use(me, 1), "Q starts")
	await _wait(0.5)
	_check(_abilities.shad._shades.has(me.id), "shadow stands")
	var place: Vector3 = _abilities.shad._shades[me.id].at if _abilities.shad._shades.has(me.id) else Vector3.ZERO
	_check(_abilities.use(me, 1), "Q again")
	await _wait(0.5)
	_check(me.global_position.distance_to(place) < 0.6 and place != Vector3.ZERO, "jumped to it", [me.global_position, place])
	me.teleport(Vector3(0, 0, 10))
	local._pitch = 0.0
	local._yaw = 0.0
	await _wait(0.5)
	_check(_abilities.use(me, 3), "X starts")
	await _wait(1.6)
	_check(victim.health == 18, "X took 72", victim.health)
	_check(me.global_position.length() < 4.5 and not me.hands_busy(), "stands beside the victim", me.global_position)
	_check(_abilities.use(me, 2), "E starts")
	await _wait(0.6)
	_check(me.has_status(&"sharp"), "blades are sharp")
	await _wait(1.0)
