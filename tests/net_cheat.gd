extends "res://tests/net_drak.gd"
## A guest with a tampered game against a real host, started like net_drak:
##   godot --headless --path . res://tests/net_cheat.tscn -- server
##   godot --headless --path . res://tests/net_cheat.tscn -- guest


func _host() -> void:
	_main._on_host_requested("Kurucu", 1)
	while _guest_fighter() == null:
		await _wait(0.05)
	_match.begin()
	var referee := _match.referee
	var me := _match.local_fighter()
	var hooks := [0]
	_abilities.performed.connect(func(_who: Fighter, action: int) -> void: hooks[0] += int(action == Abilities.Action.HOOK))
	var chains := {}
	var was_donkey := false
	var spot := Vector3.INF
	for i in 400:
		await get_tree().physics_frame
		me.protected_until = _match.clock() + 1.0
		for chain: Dictionary in _abilities.foxi._chains:
			chains[chain.effect.get_instance_id()] = true
		var guest := _guest_fighter()
		if guest != null and guest.donkey:
			was_donkey = true
	var cheat := _guest_fighter()
	_check(chains.size() == 1 and hooks[0] == 1, "sixty hooks asked for, one thrown", [chains.size(), hooks[0]])
	_check(was_donkey and cheat.donkey, "became a donkey", referee.blocked(cheat))
	# Page of the host.
	_check(referee.ping_of(cheat) >= 0 and referee.address_of(cheat) == "127.0.0.1", "line is known", referee.address_of(cheat))
	referee.kick(cheat)
	_check(_match.fighters.size() == 1, "is thrown out")
	while _guest_fighter() == null:
		await _wait(0.05)
	await _wait(0.5)
	_check(_guest_fighter().donkey, "comes back as a donkey")
	_check(_guest_fighter().kills == 0, "with nothing")
	referee.ban(_guest_fighter())
	await _wait(5.0)
	_check(_match.fighters.size() == 1 and referee.bans.has("127.0.0.1"), "stays out", referee.bans)
	referee.pardon("127.0.0.1")
	var patience := 100
	while _guest_fighter() == null and patience > 0:
		patience -= 1
		await _wait(0.1)
	_check(_guest_fighter() != null, "until the host forgives")
	_check(_match.local_fighter() == me, "nobody takes the place of the host")
	await _wait(14.0)


func _guest() -> void:
	await _wait(1.0)
	var reasons := []
	_match.rejected.connect(func(reason: String) -> void: reasons.append(reason))
	await _join()
	var me := _match.local_fighter()
	await _wait(1.0)
	_check(not me.donkey and _match.referee != null, "starts as a human")
	# What a tampered game sends: everything at once, and orders that only the host may give.
	for i in 60:
		_abilities._request.rpc_id(1, Abilities.Action.HOOK, me.global_position, 0.0, 0.0, Vector3.ZERO)
		_abilities.foxi._request_hook.rpc_id(1, me.global_position, 0.0, 0.0)
	_match.referee._curse.rpc_id(1, 1, true, false)
	_match.referee.kick(_match.fighters[1])
	await _wait(1.0)
	_check(me.donkey, "is a donkey here too")
	_check(not _match.fighters[1].donkey, "cannot curse the host")
	_check(_main.get_node("LocalPlayer")._viewmodel.scene_file_path == LocalPlayer.DONKEY_VIEW, "with ears")
	_check(multiplayer.get_peers() == PackedInt32Array([1]), "only the host is on the line", multiplayer.get_peers())
	while reasons.is_empty():
		await _wait(0.05)
	_check(reasons[0].contains("attı"), "learns why", reasons[0])
	await _wait(1.5)
	await _join()
	_check(_match.fighters.has(1) and not _match.fighters[1].donkey, "may come back")
	while reasons.size() < 2:
		await _wait(0.05)
	_check(reasons[1].contains("yasakladı"), "is banned", reasons[1])
	await _wait(1.0)
	_main._on_join_requested("Hileci", 2, "127.0.0.1")
	while reasons.size() < 3:
		await _wait(0.05)
	_check(reasons[2].contains("yasakladı"), "does not get in", reasons[2])
	await _wait(5.0)
	# As nobody: the host has no token either.
	multiplayer.connected_to_server.disconnect(_main._on_connected)
	var line := ENetMultiplayerPeer.new()
	line.create_client("127.0.0.1", _main.PORT)
	multiplayer.multiplayer_peer = line
	_match._token = 0
	await _wait(1.0)
	_match.join("Hileci", 2)
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.05)
	_check(_match.fighters.has(1), "gets in again, the host is still there")
	await _wait(1.0)
	line.close()
	await _wait(0.5)
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_main._leave("", false)
	await _wait(0.5)
	line = ENetMultiplayerPeer.new()
	line.create_client("127.0.0.1", _main.PORT)
	multiplayer.multiplayer_peer = line
	await _wait(1.0)
	_check(line.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "a silent line")
	await _wait(Referee.HELLO_SECONDS)
	_check(line.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED, "is cut")
	await _wait(1.0)


func _join() -> void:
	_main._on_join_requested("Hileci", 2, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.05)
