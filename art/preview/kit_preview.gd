extends "res://art/preview/ability_preview.gd"
## Foxi, Fismo, Morvi, Drak and Zappi in the real game. After `--`: folder, then foxi, fismo, morvi, drak and/or zappi.


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	var arguments := OS.get_cmdline_user_args()
	if arguments.has("foxi"):
		await _foxi()
	if arguments.has("fismo"):
		await _fismo()
	if arguments.has("morvi"):
		await _morvi()
	if arguments.has("see_morvi"):
		await _see_morvi()
	if arguments.has("drak"):
		await _drak()
	if arguments.has("see_drak"):
		await _see_drak()
	if arguments.has("zappi"):
		await _zappi()
	if arguments.has("side_zappi"):
		await _side_zappi()
	if arguments.has("see_zappi"):
		await _see_zappi()
	for wanted: String in ["hanz", "see_hanz", "side_hanz", "shad", "see_shad", "side_shad"]:
		if arguments.has(wanted):
			await call("_" + wanted)
	get_tree().quit()


func _swing(shot: String, heavy: bool, times: Array) -> void:
	await _setup(Vector3(0.6, 0, -30), 0.0)
	_main.get_node("LocalPlayer").play_swing(heavy)
	await _capture(shot, times)


func _held(shot: String, slot: int, enemy_at: Vector3, times: Array, after: Array) -> void:
	await _setup(enemy_at, 0.0)
	_abilities.use(_match.fighters[1], slot, true)
	await _capture(shot, times)
	_abilities.release(_match.fighters[1])
	await _capture(shot + "_go", after)


## A bot of the given character does something 5 m in front of us.
func _watch(character: int, slot: int, shot: String, times: Array) -> void:
	for fighter: Fighter in _match.fighters.values():
		if fighter.id < -1:
			_match._remove_fighter.rpc(fighter.id)
	_match._admit(-40, "Rakip", character).brain = IdleBrain.new()
	await _wait(0.4)
	await _enemy_uses(character, slot, shot, times)


func _foxi() -> void:
	await _begin(2)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("foxi_rest", [0.1])
	await _swing("foxi_quick", false, [0.05, 0.1, 0.2])
	await _swing("foxi_heavy", true, [0.12, 0.26, 0.5])
	await _shoot("foxi_c", 0, Vector3(0.6, 0, -20), 0.0, [0.15, 0.35, 0.8])
	await _shoot("foxi_q", 1, Vector3(0.6, 0, -8), 0.0, [0.2, 0.9])
	await _held("foxi_e", 2, Vector3(0.3, 0, -14), [0.5], [0.05, 0.12, 0.2, 0.3, 0.4, 0.5, 0.6, 0.75, 0.9])
	await _shoot("foxi_x", 3, Vector3(0.6, 0, -9), 0.0, [0.2, 0.5, 0.68])
	await _begin(0)
	await _watch(2, 0, "see_foxi_c", [0.3, 0.6])
	await _watch(2, 1, "see_foxi_q", [0.1, 0.9])
	await _watch(2, 3, "see_foxi_x", [0.4])


func _fismo() -> void:
	await _begin(3)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("fismo_rest", [0.1])
	await _swing("fismo_quick", false, [0.1, 0.18, 0.35])
	await _swing("fismo_heavy", true, [0.2, 0.36, 0.6])
	await _shoot("fismo_c", 0, Vector3(0.6, 0, -4), -0.1, [0.25, 0.5, 1.5])
	await _shoot("fismo_q", 1, Vector3(0.6, 0, -8), 0.0, [0.25, 0.9])
	await _shoot("fismo_e", 2, Vector3(0.6, 0, -5), 0.0, [0.25, 0.8])
	_abilities._use_gap = 0.0
	_abilities.use(_match.fighters[1], 2)
	await _capture("fismo_slam", [0.2, 0.42, 0.8])
	await _shoot("fismo_x", 3, Vector3(0.6, 0, -12), 0.0, [0.4, 0.8, 2.5])
	await _begin(0)
	await _watch(3, 0, "see_fismo_c", [0.4])
	await _watch(3, 1, "see_fismo_q", [0.6])
	await _watch(3, 3, "see_fismo_x", [0.4, 1.2])


func _morvi() -> void:
	await _begin(4)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("morvi_rest", [0.1])
	await _swing("morvi_quick", false, [0.04, 0.08, 0.18])
	await _swing("morvi_heavy", true, [0.12, 0.25, 0.5])
	await _shoot("morvi_c", 0, Vector3(0.6, 0, -9), 0.0, [0.15, 0.7])
	await _shoot("morvi_q", 1, Vector3(0.6, 0, -9), 0.0, [0.15, 0.8, 1.2])
	await _shoot("morvi_e", 2, Vector3(0.6, 0, -8), 0.0, [0.1, 0.3, 0.55])
	await _shoot("morvi_x", 3, Vector3(0.6, 0, -13), 0.0, [0.3, 0.5, 0.7])
	await _setup(Vector3(0.6, 0, -10), 0.0)
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.health = mini(fighter.health, 20)
	_abilities.use(_match.fighters[1], 3)
	await _capture("morvi_soul", [1.6])


func _see_morvi() -> void:
	await _begin(0)
	await _watch(4, 0, "see_morvi_c", [0.3, 0.8])
	await _watch(4, 1, "see_morvi_q", [0.3, 0.8])
	await _watch(4, 2, "see_morvi_e", [0.1, 0.25])
	await _watch(4, 3, "see_morvi_x", [0.3, 0.55])


func _drak() -> void:
	await _begin(5)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("drak_rest", [0.1])
	await _swing("drak_quick", false, [0.05, 0.1])
	await _swing("drak_heavy", true, [0.14, 0.27])
	await _shoot("drak_c", 0, Vector3(0.6, 0, -2.4), 0.0, [0.08, 0.2, 0.35])
	await _shoot("drak_q", 1, Vector3(0.6, 0, -13), 0.0, [0.2, 0.45, 0.6])
	await _shoot("drak_e", 2, Vector3(0.6, 0, -6), 0.0, [0.2, 1.0])
	await _shoot("drak_x", 3, Vector3(0.6, 0, -10), 0.0, [0.3, 0.55, 0.7])


func _see_drak() -> void:
	await _begin(0)
	await _watch(5, 0, "see_drak_c", [0.12, 0.3])
	await _watch(5, 1, "see_drak_q", [0.08, 0.3])
	await _watch(5, 2, "see_drak_e", [0.25, 1.2])
	await _watch(5, 3, "see_drak_x", [0.3, 0.6])


func _zappi() -> void:
	await _begin(6)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("zappi_rest", [0.1])
	await _swing("zappi_quick", false, [0.03, 0.08, 0.14])
	await _swing("zappi_back", false, [0.03, 0.08, 0.14])
	await _swing("zappi_heavy", true, [0.15, 0.24, 0.36])
	await _shoot("zappi_c", 0, Vector3(0.6, 0, -11), 0.0, [0.1, 0.2, 0.4, 0.5, 0.6])
	await _shoot("zappi_q", 1, Vector3(0.9, 0, -13), 0.0, [0.05, 0.12, 0.2])
	await _setup(Vector3(0.4, 0, -7), 0.0)
	_abilities.use(_match.fighters[1], 1)
	await _wait(0.4)
	_main.get_node("LocalPlayer")._yaw = PI
	await _capture("zappi_charged", [0.2])
	await _shoot("zappi_e", 2, Vector3(0.6, 0, -11), 0.0, [0.15, 0.3, 0.55, 0.65])
	await _shoot("zappi_x", 3, Vector3(0.6, 0, -13), 0.0, [0.2, 0.33, 0.45, 0.6, 0.9, 1.1, 1.4, 1.7, 2.0])
	_main.get_node("LocalPlayer").inspect_weapon()
	await _setup(Vector3(0.6, 0, -30), 0.0)
	_main.get_node("LocalPlayer").inspect_weapon()
	await _capture("zappi_look", [0.5, 1.1, 1.45, 1.56, 2.0])


func _see_zappi() -> void:
	await _begin(0)
	await _watch(6, 0, "see_zappi_c", [0.1, 0.2])
	await _watch(6, 1, "see_zappi_q", [0.05, 0.12])
	await _watch(6, 2, "see_zappi_e", [0.25, 0.55])
	await _watch(6, 3, "see_zappi_x", [0.3, 0.42, 0.5, 0.8, 1.2, 1.6, 2.0])
	for heavy: bool in [false, true]:
		var enemy := await _setup(Vector3(0.5, 0, -3.5), 0.05, 6)
		enemy.look_yaw = PI
		await _wait(0.2)
		_match._begin_attack(enemy, heavy)
		await _capture("see_zappi_hit_%s" % heavy, [0.06, 0.13, 0.25])


## The flight as somebody beside the course sees it.
func _side_zappi() -> void:
	await _begin(0)
	_match._admit(-40, "Rakip", 6).brain = IdleBrain.new()
	await _wait(0.4)
	var flyer := await _setup(Vector3(-12, 0, -9), 0.0, 6)
	flyer.look_yaw = -PI * 0.5
	await _wait(0.2)
	flyer.ultimate_charge = 1000
	_abilities.use(flyer, 3)
	await _capture("side_zappi", [0.45, 0.55, 0.65, 0.8, 1.0, 1.2, 1.4, 1.6, 1.8])


func _hanz() -> void:
	await _begin(7)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("hanz_rest", [0.1])
	await _swing("hanz_quick", false, [0.04, 0.10, 0.17])
	await _swing("hanz_back", false, [0.04, 0.10, 0.17])
	await _swing("hanz_heavy", true, [0.17, 0.28, 0.38])
	await _shoot("hanz_c", 0, Vector3(0.7, 0, -12), 0.0, [0.05, 0.12, 0.2])
	await _shoot("hanz_q", 1, Vector3(0.6, 0, -6), 0.0, [0.3, 0.6])
	_abilities.hanz._parried.rpc(1, _match.fighters.keys().filter(func(id: int) -> bool: return id != 1)[0])
	await _capture("hanz_parry", [0.04, 0.1])
	await _shoot("hanz_e", 2, Vector3(0.6, 0, -13), 0.0, [0.1, 0.2, 0.3, 0.5, 0.6])
	await _shoot("hanz_x", 3, Vector3(0.6, 0, -11), 0.0, [0.3, 0.5, 0.65, 0.8, 0.9, 1.1, 1.3, 1.5, 1.65, 1.9])
	await _setup(Vector3(0.6, 0, -30), 0.0)
	_main.get_node("LocalPlayer").inspect_weapon()
	await _capture("hanz_look", [0.5, 1.1, 1.7, 2.3])


func _see_hanz() -> void:
	await _begin(0)
	await _watch(7, 0, "see_hanz_c", [0.04, 0.1])
	await _watch(7, 1, "see_hanz_q", [0.4])
	_abilities.hanz._parried.rpc(-40, 1)
	await _capture("see_hanz_parry", [0.04, 0.1])
	await _watch(7, 2, "see_hanz_e", [0.1, 0.2, 0.42, 0.52])
	await _watch(7, 3, "see_hanz_x", [0.3, 0.5, 0.65, 0.8, 0.9, 1.2, 1.5])
	for heavy: bool in [false, true]:
		var enemy := await _setup(Vector3(0.5, 0, -3.5), 0.05, 7)
		enemy.look_yaw = PI
		await _wait(0.2)
		_match._begin_attack(enemy, heavy)
		await _capture("see_hanz_hit_%s" % heavy, [0.06, 0.13, 0.27])


## Two others fight in front of us, seen from the side.
func _side(character: int, shot: String, times: Array) -> void:
	await _begin(0)
	_match._admit(-40, "Rakip", character).brain = IdleBrain.new()
	_match._admit(-41, "Av", 1).brain = IdleBrain.new()
	await _wait(0.4)
	var hunter := await _setup(Vector3(-3.5, 0, -5), 0.0, character)
	var prey: Fighter = _match.fighters[-41]
	prey.teleport(Vector3(2.5, 0, -5))
	hunter.look_yaw = -PI * 0.5
	await _wait(0.4)
	hunter.ultimate_charge = 1000
	_abilities.use(hunter, 3)
	await _capture(shot, times)


func _side_hanz() -> void:
	await _side(7, "side_hanz_x", [0.3, 0.45, 0.55, 0.65, 0.78, 0.9, 1.1, 1.3, 1.5, 1.6, 1.85, 2.1, 2.4])


func _side_shad() -> void:
	await _side(8, "side_shad_x", [0.15, 0.3, 0.42, 0.52, 0.62, 0.75, 0.95])


func _shad() -> void:
	await _begin(8)
	await _setup(Vector3(0.6, 0, -6), 0.0)
	await _capture("shad_rest", [0.1])
	await _swing("shad_quick", false, [0.04, 0.10, 0.17])
	await _swing("shad_heavy", true, [0.15, 0.26, 0.38])
	await _shoot("shad_c", 0, Vector3(0.8, 0, -2.5), 0.0, [0.1, 0.25])
	await _shoot("shad_q", 1, Vector3(3, 0, -9), 0.0, [0.1, 0.4])
	await _wait(0.3)
	_abilities.use(_match.fighters[1], 0)
	await _capture("shad_q_c", [0.1, 0.25])
	await _shoot("shad_e", 2, Vector3(0.6, 0, -6), 0.0, [0.2, 0.36, 0.8])
	await _shoot("shad_x", 3, Vector3(0.6, 0, -14), 0.0, [0.2, 0.33, 0.45, 0.58, 0.72, 0.9])


func _see_shad() -> void:
	await _begin(0)
	await _watch(8, 0, "see_shad_c", [0.1, 0.25])
	await _watch(8, 1, "see_shad_q", [0.1, 0.5])
	await _watch(8, 2, "see_shad_e", [0.3, 0.9])
	await _watch(8, 3, "see_shad_x", [0.2, 0.35, 0.5, 0.7])
	for heavy: bool in [false, true]:
		var enemy := await _setup(Vector3(0.5, 0, -3.5), 0.05, 8)
		enemy.look_yaw = PI
		await _wait(0.2)
		_match._begin_attack(enemy, heavy)
		await _capture("see_shad_hit_%s" % heavy, [0.06, 0.13, 0.27])
