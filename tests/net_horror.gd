extends Node
## Horror mode over the network, two copies of the game:
## godot --headless --path . res://tests/net_horror.tscn -- host
## godot --headless --path . res://tests/net_horror.tscn -- join

var _failed := false


func _ready() -> void:
	var hosting := "host" in OS.get_cmdline_user_args()
	var game: Node3D = load("res://horror/horror.tscn").instantiate()
	game.name = "Horror"
	add_child(game)
	if hosting:
		game._host("Kuran", false)
		await _until(func() -> bool: return game._names.size() == 2)
		_check(game._names.size() == 2, "the friend is in the lobby")
		game.forced_kind = HorrorRules.Kind.WITCH
		game.ui._seals.selected = 5
		game.start_hunt(1)
		var first: int = game._names.keys().filter(func(id: int) -> bool: return id != 1)[0]
		_check(game.rules.players.size() == 2, "two play")
		await _wait(12.0)
		var others: Array = game._names.keys().filter(func(id: int) -> bool: return id != 1)
		_check(others.size() == 1 and others[0] != first and game.rules.players.size() == 2, "a lost friend gets their place back")
		_check(game.rules.players[others[0]].safe_until <= game.rules.clock + 4.0, "and is not left untouchable")
		var friend: int = others[0]
		_check(game._bodies[friend].pos.distance_to(game._bodies[1].pos) > 0.5, "the friend's place arrives")
		# Put the wolf on the prey and let the rules run over the network.
		var wolf: int = 1 if game.rules.is_wolf(1) else friend
		var prey: int = friend if wolf == 1 else 1
		game.rules.players[prey].safe_until = 0.0
		# Her arm pulls them along, whoever's computer they sit at.
		var stood: Vector3 = game._bodies[prey].pos
		game.powers._grabs[wolf] = {"prey": prey, "from": game.rules.clock, "until": game.rules.clock + 1.2}
		game._event.rpc("grab", [wolf, prey])
		await _wait(1.0)
		_check(game._bodies[prey].pos.distance_to(stood) > 0.5, "the arm drags %s over the network (%.1f m)" % [
				"the host" if prey == 1 else "the friend", game._bodies[prey].pos.distance_to(stood)])
		await _wait(0.8)
		_check(game.powers._grabs.is_empty(), "and lets go in time")
		game.rules.players[wolf].stunned_until = 0.0
		game.rules.players[prey].safe_until = 0.0
		game.rules.pin(wolf, prey)
		await _wait(HorrorRules.PIN_SECONDS + 1.5)
		_check(game.rules.phase == HorrorRules.Phase.OVER, "the only survivor down ends the hunt")
		await _wait(2.0)
	else:
		# The host must be listening first.
		await _wait(1.5)
		game._join("Arkadas", "127.0.0.1")
		await _until(func() -> bool: return game._in_hunt)
		_check(game._in_hunt and game.map != null and game.map.seals.size() == 5 and game._seals_left == 5, "the hunt and the seals the host chose arrive")
		await _wait(3.0)
		_check(game._bodies.size() == 2, "both bodies are known")
		_check(game._bodies.values().any(func(body: Dictionary) -> bool:
			return body.role == HorrorRules.Role.WOLF and body.kind == HorrorRules.Kind.WITCH), "the kind of monster arrives")
		# The line drops in the middle of the hunt.
		# Without a word to the host, as when the Wi-Fi goes: it still believes in the old line.
		game.multiplayer.multiplayer_peer.get_peer(1).reset()
		game._on_host_lost()
		await _until(func() -> bool: return game._in_hunt)
		_check(game._in_hunt and game.map != null, "the game finds its way back into the hunt")
		await _until(func() -> bool: return not game._in_hunt)
		_check(not game._in_hunt and game.ui._result.visible, "the result arrives")
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failed = _failed or not ok


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable, seconds := 30.0) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await _wait(0.1)
		left -= 0.1
