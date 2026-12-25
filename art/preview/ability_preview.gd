extends Node
## Saves what the player sees during every ability to the folder given after `--`.
## Run in a window with --fixed-fps 60.

class IdleBrain extends BotBrain:
	func think(me: Fighter, _fighters: Array, _delta: float) -> PlayerCommand:
		var cmd := PlayerCommand.new()
		cmd.yaw = me.look_yaw
		return cmd

var _main: Node
var _match: Match
var _abilities: Abilities
var _folder := OS.get_cmdline_user_args()[0]


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_match = _main.get_node("Match")
	_abilities = _main.get_node("Abilities")
	await _begin(0)
	await _shoot("windy_c", 0, Vector3(1, 0, -6), -0.02, [0.1, 0.3, 0.8])
	await _shoot("windy_e", 2, Vector3(1, 0, -9), 0.0, [0.1, 0.2, 0.4])
	await _shoot("windy_q", 1, Vector3(1, 0, -9), 0.0, [0.1, 0.3], Vector3(0, 0, 31.0))
	await _setup(Vector3(1, 0, -9), 0.0)
	_abilities.use(_match.fighters[1], 2, true)
	await _capture("hold_dash", [0.6])
	_abilities.release(_match.fighters[1])
	await _capture("hold_dash_go", [0.1])
	await _shoot("windy_x", 3, Vector3(2, 0, -12), 0.1, [0.3, 0.5, 2.0])
	await _begin(1)
	await _shoot("bulli_c", 0, Vector3(1, 0, -9), 0.0, [0.5])
	await _shoot("bulli_q", 1, Vector3(1, 0, -5), 0.0, [0.4])
	await _shoot("bulli_e", 2, Vector3(1, 0, -10), 0.0, [0.1, 0.2, 0.4, 0.6, 0.8])
	await _setup(Vector3(6, 0, -16), 0.0)
	_abilities.use(_match.fighters[1], 2, true)
	await _capture("hold_rock_floor", [1.2])
	_main.get_node("LocalPlayer")._yaw = -0.36
	await _capture("hold_rock_enemy", [0.2])
	_main.get_node("LocalPlayer")._pitch = 0.35
	await _capture("hold_rock_up", [0.2])
	_abilities.release(_match.fighters[1])
	await _capture("hold_rock_thrown", [0.1])
	await _shoot("bulli_x", 3, Vector3(1, 0, -10), -0.12, [0.4, 0.7, 1.0, 3.5])
	# The victim's side.
	await _enemy_uses(0, 3, "seen_big_tornado", [2.0, 5.3])
	await _enemy_uses(1, 1, "seen_rage", [0.4])
	await _enemy_uses(1, 2, "seen_rock", [0.2, 0.6])
	await _enemy_uses(0, 2, "seen_dash", [0.2])
	await _enemy_uses(0, 0, "seen_small_tornado", [0.5])
	get_tree().quit()


func _begin(character: int) -> void:
	_main._on_practice_requested("Sen", character)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for fighter: Fighter in _match.fighters.values():
		if fighter.id != 1:
			fighter.brain = IdleBrain.new()
	await _wait(3.2)


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await get_tree().physics_frame


func _setup(enemy_at: Vector3, pitch: float, enemy_character := -1) -> Fighter:
	_abilities._clear()
	_abilities._use_gap = 0.0
	var enemy: Fighter = null
	var spare := 0
	for fighter: Fighter in _match.fighters.values():
		fighter.health = fighter.stats.max_health
		fighter.protected_until = 0.0
		_abilities._bot_wait[fighter.id] = 1000.0
		if fighter.id == 1:
			fighter.teleport(Vector3.ZERO)
		elif enemy == null and (enemy_character < 0 or fighter.character == enemy_character):
			enemy = fighter
			fighter.teleport(enemy_at)
		else:
			fighter.teleport(Vector3(-20 + spare * 5, 0, -25))
			spare += 1
	_main.get_node("LocalPlayer")._yaw = 0.0
	_main.get_node("LocalPlayer")._pitch = pitch
	await _wait(0.3)
	return enemy


func _capture(shot: String, times: Array) -> void:
	var passed := 0.0
	for time: float in times:
		await _wait(time - passed)
		passed = time
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%.2f.jpg" % [_folder, shot, time])


func _shoot(shot: String, slot: int, enemy_at: Vector3, pitch: float, times: Array, at := Vector3.ZERO) -> void:
	await _setup(enemy_at, pitch)
	if at != Vector3.ZERO:
		_match.fighters[1].teleport(at)
		_main.get_node("LocalPlayer")._yaw = 0.0
		await _wait(0.1)
	if not _abilities.use(_match.fighters[1], slot):
		push_error("%s refused" % shot)
	await _capture(shot, times)


func _enemy_uses(character: int, slot: int, shot: String, times: Array) -> void:
	var enemy := await _setup(Vector3(0.5, 0, -5), 0.05, character)
	enemy.look_yaw = PI + (0.25 if character != 5 and not (character > 6 and slot == 3) else 0.0)
	await _wait(0.2)
	enemy.ultimate_charge = 1000
	if not _abilities.use(enemy, slot):
		push_error("%s refused" % shot)
	await _capture(shot, times)
