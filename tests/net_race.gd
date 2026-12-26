extends "res://tests/net_drak.gd"
## The weapon race reaches a guest who comes late, started like net_drak:
##   godot --headless --path . res://tests/net_race.tscn -- server
##   godot --headless --path . res://tests/net_race.tscn -- guest


func _host() -> void:
	_main.get_node("Menus/MainMenu")._select_mode(Match.Mode.RACE, false)
	_main._on_host_requested("Kurucu", 1)
	_match.begin()
	var me := _match.local_fighter()
	me.kills = 3
	me.next_character = _match.race_character(3)
	while _guest_fighter() == null:
		await _wait(0.1)
	var guest := _guest_fighter()
	await _wait(1.0)
	_check(me.character == _match.race_order[3] and guest.character == _match.race_order[0], "everyone has the character of their step")
	guest.protected_until = 0.0
	_match.hurt(guest, me, 999, Vector3.ZERO, true, "Kaya")
	await _wait(4.5)
	me.protected_until = 0.0
	_match.hurt(me, guest, 999, Vector3.ZERO, true, "Kıvılcım")
	await _wait(1.5)
	_check(guest.character == _match.race_order[1], "the guest goes on")
	await _wait(1.0)


func _guest() -> void:
	# From an earlier game: nothing of it may be left.
	_match.mode = Match.Mode.FREE
	await _wait(1.0)
	_main._on_join_requested("Misafir", 6, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	var me := _match.local_fighter()
	var host: Fighter = _match.fighters[1]
	var label: Label = _main.get_node("Hints/NextCharacter")
	_check(_match.mode == Match.Mode.RACE and _match.race_order.size() == 9, "guest knows the race", _match.race_order)
	_check(me.character == _match.race_order[0] and label.text.contains("1/9"), "guest starts with the first", label.text)
	await _wait(0.5)
	_check(host.character == _match.race_order[3], "sees where the host is")
	while host.kills < 4:
		await _wait(0.05)
	await _wait(1.0)
	_check(host.character == _match.race_order[4] and host.stats == Match.CHARACTERS[host.character], "sees the host change")
	_check(host.model != null and host.model.scene_file_path == host.stats.model_path, "into the right body")
	while me.kills < 1:
		await _wait(0.05)
	await _wait(1.0)
	_check(me.character == _match.race_order[1] and label.text.contains("2/9"), "changes too", label.text)
	_check(_main.get_node("LocalPlayer")._viewmodel.scene_file_path == me.stats.viewmodel_path, "with the right weapon")
	# The host still looks as well.
	await _wait(2.0)
