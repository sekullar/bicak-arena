extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_dev.tscn
## Free camera, frozen and removed bots: only in dev mode, and nothing stays behind.

var _failures := 0
var _main: Node
var _game: Match
var _local: LocalPlayer


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_game = _main.get_node("Match")
	_local = _main.get_node("LocalPlayer")
	var tools: DevTools = _main._tools
	# A number from 0 to 3 after `--` runs a quarter, so that four can run side by side.
	var arguments := OS.get_cmdline_user_args()
	var part := int(arguments[0]) if arguments.size() > 0 else -1
	for character in Match.CHARACTERS.size():
		if part < 0 or character % 4 == part:
			await _test_character(character, tools)
	if part <= 0:
		await _test_tools()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_tools() -> void:
	_main._on_practice_requested("Sen", 0)
	await _wait(10)

	_press(KEY_F3)
	await _wait(60)
	var places := _bots().map(func(bot: Fighter) -> Vector3: return bot.global_position)
	await _wait(60)
	var moved := 0.0
	for i in _bots().size():
		moved = maxf(moved, places[i].distance_to(_bots()[i].global_position))
	_check(_game.bots_frozen and moved < 0.05, "frozen bots stand still", moved)
	var bot: Fighter = _bots()[0]
	bot.velocity = Vector3(0, 9, 0)
	await _wait(12)
	_check(bot.global_position.y > places[0].y + 0.5, "but can be thrown", bot.global_position.y - places[0].y)
	_press(KEY_F3)
	await _wait(90)
	_check(not _game.bots_frozen and _bots()[1].global_position.distance_to(places[1]) > 0.5, "and move again")

	_press(KEY_F4)
	await _wait(3)
	_check(_bots().is_empty() and _game.fighters.size() == 1, "bots are gone", _game.fighters.size())
	_press(KEY_F4)
	await _wait(3)
	_check(_bots().size() == 3, "bots are back", _bots().size())

	_press(KEY_F2)
	await _wait(3)
	_check(_local.free_view, "flies")
	_toggle_dev_mode()
	await _wait(3)
	_check(not _local.free_view and _main.get_node("Camera").current, "ends with dev mode")
	for key: Key in [KEY_F2, KEY_F3, KEY_F4]:
		_press(key)
	await _wait(3)
	_check(not _local.free_view and not _game.bots_frozen and _bots().size() == 3, "keys are dead without dev mode")

	_toggle_dev_mode()
	await _wait(2)
	for key: Key in [KEY_F2, KEY_F3, KEY_F4]:
		_press(key)
	await _wait(3)
	_main._leave("", false)
	await _wait(3)
	_check(not _local.free_view and _main.get_node("Camera").current and not _main.get_node("Hud").visible, "leaving ends it")
	_main._on_practice_requested("Sen", 0)
	await _wait(5)
	_check(_bots().size() == 3 and not _game.bots_frozen and _main.get_node("Hud").visible, "the next game is fresh")


## Everything of a character is used in the free camera, across entering, leaving and dying.
func _test_character(character: int, tools: DevTools) -> void:
	_main._on_practice_requested("Sen", character)
	await _wait(5)
	_press(KEY_F3)
	var me := _game.local_fighter()
	var target: Fighter = _bots()[0]
	var who := me.stats.display_name
	me.teleport(Vector3(0, 0.1, 4))
	target.teleport(Vector3(0, 0.1, -1))
	target.health = 100000
	_local._yaw = 0.0
	_local._pitch = 0.0
	await _wait(5)
	_press(KEY_F2)
	await _wait(5)
	_check(_local.free_view and me.model != null and tools._camera.current and not _local._viewmodel.visible, who + " is seen from outside")
	for slot in 4:
		_main.get_node("Abilities").use(me, slot)
		await _wait(100 if slot < 3 else 190)
	_check(_local.free_view and _game.fighters.has(1), who + " used everything in the free camera")
	_main.get_node("Abilities").use(me, 2)
	await _wait(8)
	_press(KEY_F2)
	await _wait(5)
	_check(me.visual == null and _main.get_node("Camera").current and (_local._viewmodel == null or _local._viewmodel.visible), who + " is back behind the eyes")
	await _wait(60)
	_press(KEY_F2)
	await _wait(2)
	me.next_character = (character + 1) % Match.CHARACTERS.size()
	_game._kill(me, target)
	await _wait(200)
	_check(me.alive and me.model != null and me.character != character, who + " dies and returns with a body")


func _bots() -> Array:
	return _game.fighters.values().filter(func(fighter: Fighter) -> bool: return fighter.brain != null)


## F1 needs a captured mouse, which does not exist without a window.
func _toggle_dev_mode() -> void:
	var abilities: Abilities = _main.get_node("Abilities")
	abilities.dev_mode = not abilities.dev_mode
	abilities._send_rules()


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
