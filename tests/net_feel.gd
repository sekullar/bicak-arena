extends "res://tests/net_drak.gd"
## Slides are seen by the others, and a guest hears an own hit before the host confirms it, once. Started like net_drak:
##   godot --headless --path . res://tests/net_feel.tscn -- server
##   godot --headless --path . res://tests/net_feel.tscn -- guest


func _slide(me: Fighter) -> void:
	me.teleport(Vector3(-8, 0.05, 10))
	await _wait(0.3)
	for i in 3:
		me.velocity = Vector3(0, 0, -15)
		me._slide_left = 0.7
		await _wait(0.8)


## Whether the other fighter is seen sliding within the time, and stops again.
func _sees_slide(other: Fighter, seconds: float) -> bool:
	var seen := false
	for i in roundi(seconds * 20.0):
		seen = seen or other.shows_slide() and other.model._sliding
		await _wait(0.05)
	return seen


func _host() -> void:
	_main._on_host_requested("Kurucu", 0)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(1.0)
	var me := _match.local_fighter()
	var guest := _guest_fighter()
	_check(await _sees_slide(guest, 5.0), "the host sees the guest slide")
	_slide(me)
	await _wait(4.0)
	_check(not guest.shows_slide(), "and stop")
	me.teleport(Vector3(0, 0.05, 0))
	var before := me.health
	for i in 100:
		me.protected_until = 0.0
		await _wait(0.05)
	_check(me.health < before, "the guest hits", me.health)


func _guest() -> void:
	await _wait(1.0)
	_main._on_join_requested("Misafir", 0, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	await _wait(2.0)
	var me := _match.local_fighter()
	var host: Fighter = _match.fighters[1]
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	var effects: CombatEffects = _main.get_node("CombatEffects")
	await _slide(me)
	_check(await _sees_slide(host, 5.0), "the guest sees the host slide")
	await _wait(1.5)
	me.teleport(Vector3(0, 0.05, 1.9))
	local._yaw = 0.0
	local._pitch = 0.0
	await _wait(0.6)
	var order: Array[String] = []
	local.struck.connect(func(_victims: Array[Fighter], _push: float) -> void: order.append("heard"))
	_match.fighter_damaged.connect(func(_victim: Fighter, who: Fighter, _push: Vector3) -> void:
		if who == me:
			order.append("confirmed"))
	local.press_attack(false)
	await _wait(0.6)
	_check(order == ["heard", "confirmed"], "an own hit is heard first and then confirmed", order)
	_check(effects._heard.is_empty(), "and not heard again")
	await _wait(0.5)
