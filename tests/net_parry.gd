extends "res://tests/net_drak.gd"
## A guest turns blades of the host away and the other way round. Started like net_drak:
##   godot --headless --path . res://tests/net_parry.tscn -- server
##   godot --headless --path . res://tests/net_parry.tscn -- guest
## With a delay the guest goes through tests/net_delay.py: add `port=24999` to the guest and start
##   python tests/net_delay.py 24999 24555 60 60

const ROUNDS := 8
const STEP_SECONDS := 1.6

var _turned := 0
var _swings := 0


## The host strikes ROUNDS times each: the guest parries in time, too late, looking away, and not at all while the
## rule is off. Then the guest strikes and the host parries.
func _host() -> void:
	_main._on_host_requested("Kurucu", 0)
	_match.parry.enabled = true
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(1.5)
	var me := _match.local_fighter()
	var guest := _guest_fighter()
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	print("ping %d ms" % _match.referee.ping_of(guest))
	for part: Array in [["in time", 0], ["too late", ROUNDS], ["from behind", ROUNDS]]:
		var landed := 0
		for i in ROUNDS:
			_stand(me, Vector3.ZERO, PI)
			me.protected_until = 1.0e9
			guest.protected_until = 0.0
			guest.health = guest.stats.max_health
			me.attack_ready_at = 0.0
			me.weapon_timer.reset()
			local.press_attack(true)
			await _wait(STEP_SECONDS * 0.6)
			landed += int(guest.health < guest.stats.max_health)
			await _wait(STEP_SECONDS * 0.4)
		_check(absi(landed - part[1]) <= (1 if part[1] == 0 else 0), "guest parries %s" % part[0], "%d of %d blows land" % [landed, ROUNDS])
	# Now the guest strikes. The host sees the swing begin and answers within the window.
	_match.parry.turned_away.connect(func() -> void: _turned += 1)
	me.protected_until = 0.0
	var before := me.health
	var seen := [0]
	_match.fighter_attacked.connect(func(fighter: Fighter, _heavy: bool) -> void:
		if fighter == guest:
			seen[0] += 1
			# Not at once, the window is shorter than a heavy blow with a lunge.
			get_tree().create_timer(0.08).timeout.connect(local.press_parry))
	for i in roundi(ROUNDS * STEP_SECONDS * 10.0):
		_stand(me, Vector3.ZERO, PI)
		await _wait(0.1)
	_check(seen[0] >= ROUNDS - 2 and _turned >= seen[0] - 1, "host parries the guest", "%d of %d" % [_turned, seen[0]])
	_check(me.health >= before - me.stats.weapon.damage(true), "and is hardly hurt", [before, me.health])
	await _wait(1.0)


func _stand(who: Fighter, at: Vector3, yaw: float) -> void:
	if who.global_position.distance_to(at) > 0.3:
		who.teleport(at + Vector3.UP * 0.05)
	who.velocity = Vector3.ZERO
	_main.get_node("LocalPlayer")._yaw = yaw
	_main.get_node("LocalPlayer")._pitch = 0.0


func _guest() -> void:
	await _wait(1.5)
	var port := 0
	for word in OS.get_cmdline_user_args():
		if word.begins_with("port="):
			port = int(word.trim_prefix("port="))
	if port == 0:
		_main._on_join_requested("Misafir", 0, "127.0.0.1")
	else:
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1", port)
		multiplayer.multiplayer_peer = peer
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	var me := _match.local_fighter()
	var host: Fighter = _match.fighters[1]
	var local: LocalPlayer = _main.get_node("LocalPlayer")
	_match.parry.turned_away.connect(func() -> void: _turned += 1)
	_match.fighter_attacked.connect(func(fighter: Fighter, heavy: bool) -> void:
		if fighter == host:
			_swings += 1
			_answer(host.stats.weapon.windup(heavy)))
	while _swings < ROUNDS * 3:
		# Looks at the host, and away from it in the last part.
		_stand(me, Vector3(0, 0, 1.8), PI if _swings >= ROUNDS * 2 else 0.0)
		await get_tree().physics_frame
	await _wait(STEP_SECONDS)
	_check(_match.parry.enabled, "the rule came from the host")
	_check(_turned >= ROUNDS - 1 and _turned <= ROUNDS, "own parries were heard", _turned)
	var opened := 0
	for i in ROUNDS:
		_stand(me, Vector3(0, 0, 1.8), 0.0)
		local.press_attack(true)
		for tick in 60:
			await get_tree().physics_frame
			opened = maxi(opened, int(me.weapon_timer._cooldown_left > 0.0))
		await _wait(STEP_SECONDS - 1.0)
	_check(opened == 1, "the guest struck")


## Presses in the last moments before the blow lands on the own screen, or clearly after it.
func _answer(windup: float) -> void:
	var late := _swings > ROUNDS and _swings <= ROUNDS * 2
	await _wait(windup + 0.25 if late else maxf(windup - 0.08, 0.0))
	_main.get_node("LocalPlayer").press_parry()
