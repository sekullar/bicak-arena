extends "res://tests/net_drak.gd"
## Causes of death, series and awards reach a guest, started like net_drak:
##   godot --headless --path . res://tests/net_story.tscn -- server
##   godot --headless --path . res://tests/net_story.tscn -- guest


func _host() -> void:
	_main._on_host_requested("Kurucu", 1)
	while _guest_fighter() == null:
		await _wait(0.1)
	_match.begin()
	await _wait(2.0)
	var me := _match.local_fighter()
	var guest := _guest_fighter()
	guest.protected_until = 0.0
	_match.hurt(guest, me, 999, Vector3.ZERO, true, "Kaya")
	await _wait(4.5)
	me.protected_until = 0.0
	_match.hurt(me, guest, 999, Vector3.ZERO, true, "Kıvılcım")
	await _wait(1.0)
	_match._end_match()
	await _wait(1.5)
	_check(_main.get_node("Hud").podium.visible, "podium on the host")
	await _wait(2.0)


func _guest() -> void:
	var told: Array = []
	var awards: Array = []
	_main.get_node("Story").told.connect(func(kind: StringName, _title: String, _note: String, mine: bool) -> void: told.append([kind, mine]))
	_main.get_node("Story").awarded.connect(func(list: Array) -> void: awards.append_array(list))
	await _wait(2.0)
	_main._on_join_requested("Misafir", 6, "127.0.0.1")
	while _match.local_fighter() == null or _guest_fighter() == null:
		await _wait(0.1)
	var hud: CanvasLayer = _main.get_node("Hud")
	while _match.local_fighter().deaths == 0:
		await _wait(0.05)
	await _wait(0.1)
	_check(hud._killer_label.text == "Kurucu (Bulli)" and hud._cause_label.text.begins_with("Kaya"), "guest reads who and how", [hud._killer_label.text, hud._cause_label.text])
	_check(told == [[&"ilk_kan", false]], "guest hears of first blood", told)
	while not _match.over:
		await _wait(0.05)
	_check(told.back() == [&"intikam", true], "guest has his revenge", told)
	await _wait(0.8)
	_check(hud.podium.visible and hud.podium._models.size() == 2, "podium of two")
	_check(not awards.is_empty(), "awards arrive", awards)
