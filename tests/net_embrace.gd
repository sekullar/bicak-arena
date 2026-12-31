extends "res://tests/net_horror.gd"
## The mimic takes hold of somebody over the network. Who is the mimic is drawn: run it until both sides had it.
## godot --headless --path . res://tests/net_embrace.tscn -- host
## godot --headless --path . res://tests/net_embrace.tscn -- join

var _game: Node3D


func _ready() -> void:
	_game = load("res://horror/horror.tscn").instantiate()
	_game.name = "Horror"
	add_child(_game)
	if "host" in OS.get_cmdline_user_args():
		_game._host("Kuran", false)
		await _until(func() -> bool: return _game._names.size() == 2)
		_game.forced_kind = HorrorRules.Kind.MIMIC
		_game.start_hunt(1)
	else:
		await _wait(1.5)
		_game._join("Arkadas", "127.0.0.1")
		await _until(func() -> bool: return _game._in_hunt)
	await _until(func() -> bool: return _game._bodies.size() == 2 and _game._locked <= 0.0 and not _game.ui.hud.spinning())
	await _wait(1.0)
	var me: int = _game.multiplayer.get_unique_id()
	var other: int = _game._bodies.keys().filter(func(id: int) -> bool: return id != me)[0]
	if _game._hosting:
		_game.rules.players[1].safe_until = 0.0
		_game.rules.players[other].safe_until = 0.0
	if _game._role == HorrorRules.Role.WOLF:
		await _as_mimic(other)
	else:
		await _as_prey(other)
	print("SIDE  ", "host" if _game._hosting else "friend", " was the ", "mimic" if _game._role == HorrorRules.Role.WOLF else "prey")
	get_tree().quit(1 if _failed else 0)


func _as_mimic(prey: int) -> void:
	_check(_game.powers.masked(), "it begins as one of them")
	_game._embrace()
	await _wait(1.0)
	_check(not _game.powers.masked() and not _game.takedown.mine(), "a miss tears its skin")
	await _wait(HorrorPowers.EMBRACE_PAUSE)
	_check(_game.powers.masked(), "it has closed again")
	var spot: Vector3 = _game._bodies[prey].pos
	var way: Vector3 = _game.takedown._room_for(spot, Vector3.FORWARD, 0.8)
	_game._body.teleport(spot + way * 1.1)
	_game._yaw = atan2(way.x, way.z)
	await _wait(0.6)
	_game._embrace()
	await _wait(0.7)
	_check(_game.takedown.mine() and _game.takedown.gentle(prey) and _game.powers.masked(), "it holds them as a friend")
	await _wait(1.6)
	_check(_game.takedown.mine() and not _game.powers.masked() and _game.takedown._own.visible, "and then as what it is")
	await _until(func() -> bool: return not _game._in_hunt)
	_check(not _game._in_hunt, "the hunt is over")


func _as_prey(mimic: int) -> void:
	var me: int = _game.multiplayer.get_unique_id()
	var entry: Dictionary = _game._bodies[mimic]
	await _until(func() -> bool: return entry.creature == entry.true_form, 4.0)
	_check(entry.creature == entry.true_form, "the miss is seen here")
	await _until(func() -> bool: return entry.creature == entry.mask, 10.0)
	_check(entry.creature == entry.mask, "and that it looks like a friend again")
	await _until(func() -> bool: return _game.takedown.mine(), 10.0)
	_check(_game.takedown.mine() and _game.takedown.gentle(me) and entry.creature == entry.mask, "a friend takes hold")
	await _until(func() -> bool: return entry.creature == entry.true_form, 3.0)
	_check(entry.creature == entry.true_form and not _game.takedown.gentle(me) and _game.takedown.mine(), "and is none")
	await _until(func() -> bool: return not _game._in_hunt)
	_check(not _game._in_hunt, "the hunt is over")
