extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_start.tscn
## The way into the scenes and into a match: the list of scripts fits the project, nothing with a script loads beside the
## game, the bar leads from one mode to the other and back, and a match or a hunt is built behind it.

var _failures := 0


func _ready() -> void:
	_test_order()
	_test_data()
	_test_settings()
	# It has to outlive the scenes it goes to.
	get_tree().current_scene = null
	await _test_way(Passage.HORROR)
	await _test_hunt()
	await _test_guest()
	await _test_way(Passage.ARENA)
	await _test_cover()
	await _test_match()
	await _test_quality()
	await _test_hurry()
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _check(ok: bool, what: String, got: Variant = "") -> void:
	if not ok:
		_failures += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", what, "" if ok or str(got) == "" else "  ->  " + str(got)])


func _test_order() -> void:
	for scripts: Dictionary[String, int] in [LoadOrder.ARENA, LoadOrder.HORROR]:
		var gone := scripts.keys().filter(func(path: String) -> bool: return not ResourceLoader.exists(path))
		_check(gone.is_empty(), "all %d scripts of the list exist (else run tools/load_order.py)" % scripts.size(), gone)
	# The large ones would otherwise come in one piece.
	for stats: CharacterStats in Match.CHARACTERS:
		for scene: String in [stats.model_path, stats.viewmodel_path]:
			var script := scene.replace(".tscn", ".gd")
			_check(LoadOrder.ARENA.has(script), "%s is on the list (else run tools/load_order.py)" % script.get_file())
	for script: String in ["res://scripts/main.gd", "res://ui/main_menu.gd", "res://ui/hud.gd"]:
		_check(LoadOrder.ARENA.has(script), "%s is on the list" % script.get_file())
	_check(LoadOrder.HORROR.has("res://horror/horror.gd"), "the horror mode is on its list")


## A script that is compiled beside the game can lock up the engine for good.
func _test_data() -> void:
	var stocks: Dictionary[String, Stock] = {}
	for target: String in Passage.WAYS:
		stocks[target.get_file()] = Stock.new()
		stocks[target.get_file()].request_all(Passage.WAYS[target].data)
	for name_ in stocks:
		var stock := stocks[name_]
		_check(stock._waiting.size() > 20, "%s: files to load beside the game" % name_, stock._waiting.size())
		var with_script := Array(stock._waiting).filter(func(path: String) -> bool:
			return path.get_extension() in ["gd", "tscn"] or Array(ResourceLoader.get_dependencies(path)).any(
					func(needed: String) -> bool: return ".gd" in needed and not ".gdshader" in needed or ".tscn" in needed))
		_check(with_script.is_empty(), "none of them brings a script along", with_script)
		while not stock.collect():
			OS.delay_msec(5)
		_check(not stock._kept.has(null) and stock.share() == 1.0, "all of them can be loaded")
	_check(not BackgroundLoads.any_loading(), "nothing is left loading")
	_test_line()
	# Somebody leaves before everything has arrived.
	var left := Stock.new()
	left.request("res://horror/blood")
	left.clear()
	_check(left.collect() and left._kept.is_empty(), "a stock that is given up is empty")
	while BackgroundLoads.any_loading():
		OS.delay_msec(5)
	BackgroundLoads._throw_away()
	_check(BackgroundLoads._unwanted.is_empty() and BackgroundLoads._open.is_empty(), "and the engine lets go of its files")


## With a file on every worker thread the game stood still for good, see BackgroundLoads.
func _test_line() -> void:
	const THREADS := "threading/worker_pool/max_threads"
	var before: int = ProjectSettings.get_setting(THREADS, -1)
	for threads in range(2, 33):
		ProjectSettings.set_setting(THREADS, threads)
		if BackgroundLoads.most_at_once() < 1 or BackgroundLoads.most_at_once() >= threads:
			_check(false, "%d threads: room for other work" % threads, BackgroundLoads.most_at_once())
	ProjectSettings.set_setting(THREADS, 3)
	var stock := Stock.new()
	stock.request("res://horror/blood")
	stock.request("res://horror/audio")
	var twice: String = stock._waiting[-1]
	stock.request(twice)
	var most := 0
	while not stock.collect():
		var files := Array(ResourceLoader.list_directory("res://horror/audio")).map(func(file: String) -> String: return "res://horror/audio/" + file)
		most = maxi(most, files.filter(BackgroundLoads._is_in_progress).size())
		OS.delay_msec(1)
	_check(most <= 2 and stock._kept.size() > 20 and not stock._kept.has(null), "two at a time, and all of them arrive", [most, stock._kept.size()])
	_check(BackgroundLoads._line.is_empty() and BackgroundLoads._open.is_empty(), "nobody is left in line")
	var gone := Stock.new()
	gone.request("res://horror/blood")
	gone.request("res://horror/audio")
	gone.clear()
	_check(BackgroundLoads._line.is_empty(), "a stock that is given up leaves the line")
	ProjectSettings.set_setting(THREADS, before)


func _test_settings() -> void:
	for setting: String in ["boot_splash/image", "config/icon", "config/windows_native_icon", "config/macos_native_icon"]:
		var file: String = ProjectSettings.get_setting("application/" + setting, "")
		_check(FileAccess.file_exists(file), "%s exists" % setting, file)
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/start.tscn", "the game begins with the bar")


func _test_way(target: String) -> void:
	Passage.hurried = false
	var old := get_tree().current_scene
	Passage.to(target)
	# Somebody may click twice.
	Passage.to(target)
	await get_tree().process_frame
	await get_tree().process_frame
	var passages := get_tree().root.find_children("*", "Passage", false, false)
	_check(passages.size() == 1, "one way at a time", passages.size())
	var passage: Passage = passages[0]
	var page := passage._page
	var before := 0.0
	var back := false
	var pictures := 0
	while is_instance_valid(passage) and pictures < 3000:
		back = back or page.share < before
		before = page.share
		pictures += 1
		await get_tree().process_frame
	_check(not is_instance_valid(passage), "%s: the bar leaves" % target.get_file())
	_check(not back and before == 1.0 and pictures > 10, "it only grows, to the end", [back, before, pictures])
	_check(not is_instance_valid(old), "the old scene is gone")
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == target and scene.is_inside_tree(), "the new one is open", scene)
	_check(not is_instance_valid(Passage._under_way), "the next way is free")
	var busy := get_tree().get_nodes_in_group(Passage.BUSY).filter(func(node: Node) -> bool: return node.can_process())
	_check(busy.is_empty(), "nothing is still being built", busy)
	if target == Passage.ARENA:
		var menu: Control = scene.get_node("Menus/MainMenu")
		_check(menu.visible and menu._stage.model != null, "the menu stands with its figure")
		_check(menu._screen.find_children("*", "Portrait", true, false).all(func(portrait: Portrait) -> bool: return not portrait._studio.is_empty()),
				"every portrait has its figure")
		var lost := Match.CHARACTERS.filter(func(stats: CharacterStats) -> bool:
			return not ResourceLoader.has_cached(stats.viewmodel_path.replace(".tscn", ".gd")))
		_check(lost.is_empty(), "the hands of all characters stay loaded for the match", lost)


## Waits for the cover that was just asked for. Returns how many pictures it was there, -1 when there was none.
func _wait_for_cover() -> int:
	await get_tree().process_frame
	var covers := get_tree().root.find_children("*", "Passage", false, false)
	if covers.is_empty():
		return -1
	var pictures := 0
	var until := Time.get_ticks_msec() + 20000
	while is_instance_valid(covers[0]):
		pictures += 1
		await get_tree().process_frame
		if Time.get_ticks_msec() > until:
			return -2
	return pictures


func _test_cover() -> void:
	var steps: Array[String] = []
	var pictures: Array[int] = []
	var note := func(what: String) -> void:
		steps.append(what)
		pictures.append(Engine.get_process_frames())
	var needed := Stock.new()
	needed.request("res://horror/blood")
	var there := [false]
	Passage.over("BİR\nİKİ", false, [note.bind("one"), note.bind("two")], needed, func() -> bool: return there[0])
	_check(steps.is_empty(), "the picture comes before the work")
	# The host may speak while the cover is still there.
	Passage.over("ÜÇ", false, [note.bind("three")])
	_check(steps == ["three"], "a second work does not wait", steps)
	for i in 400:
		await get_tree().process_frame
		if steps.size() == 3:
			break
	_check(steps == ["three", "one", "two"] and pictures[2] > pictures[1], "the works run in turn, a picture between them", [steps, pictures])
	_check(needed.collect(), "not before the files are there")
	for i in 30:
		await get_tree().process_frame
	var cover: Passage = get_tree().root.find_children("*", "Passage", false, false)[0]
	_check(is_instance_valid(Passage._under_way) and cover._page.share < 1.0, "it stays until the match is there")
	there[0] = true
	_check(await _wait_for_cover() > 0 and not is_instance_valid(Passage._under_way), "then it leaves")


func _test_match() -> void:
	var main := get_tree().current_scene
	var menu: Control = main.get_node("Menus/MainMenu")
	menu._name_input.text = "Deneme"
	menu._open_match(false)
	menu._select_map(2)
	menu._on_start_pressed()
	_check(not main._match.active, "the match waits for the picture")
	_check(await _wait_for_cover() > 0, "a cover over the start of a match")
	_check(main._match.active and main._match.arena.map_index == 2 and not menu.visible, "the match runs on its map")
	main._leave("", false)
	# The line is gone before the work begins.
	main._connecting_left = 0.001
	main._on_connected()
	_check(await _wait_for_cover() > 0, "the cover of a guest leaves when there is no host")
	_check(menu.visible and menu._message_label.text != "", "and the menu says why")


func _test_quality() -> void:
	var main := get_tree().current_scene
	var before: int = Graphics.level
	var row: Dictionary = main._pause.find_children("*", "DisplayOptions", true, false)[0]._rows[0]
	for step: Array in [[Graphics.HIGH, true], [Graphics.MEDIUM, true], [Graphics.HIGH, false], [Graphics.LOW, true], [Graphics.MEDIUM, true]]:
		if step[0] == Graphics.MEDIUM:
			Graphics._seen.erase(step[0])
		row.buttons[step[0]].pressed.emit()
		var covered := await _wait_for_cover() > 0
		_check(covered == step[1] and Graphics.level == step[0], "quality %d %s" % [step[0], "behind a cover" if step[1] else "at once"], covered)
	Graphics.set_level(before)


func _test_hunt() -> void:
	var game := get_tree().current_scene
	game.ui.test_pressed.emit()
	_check(not game._in_hunt, "the hunt waits for the picture")
	_check(await _wait_for_cover() > 0, "a cover over the test room")
	_check(game._in_hunt and game._test and game.map.drawn == HorrorMap.TEST_PLAN, "the test room stands")
	_check(game.map._built == HorrorMap.PARTS and game.map.is_processing() and game._ground == null, "the whole of its map")
	var old: HorrorMap = game.map
	game._on_dev("witch")
	await get_tree().process_frame
	_check(await _wait_for_cover() > 0 and game._in_hunt and game._kind == HorrorRules.Kind.WITCH, "another role comes behind a cover too")
	_check(not is_instance_valid(old) and game.find_children("*", "HorrorMap", false, false).size() == 1, "and there is one map")
	game._drop("")
	game.ui.solo_pressed.emit("Deneme")
	game.ui.start_pressed.emit(0)
	_check(await _wait_for_cover() > 0 and game._in_hunt and not game._test, "a hunt begins behind a cover")
	_check(game.map.drawn == HorrorMap.HUNT_PLAN and game.map.seals.size() == game._chosen.size(), "on the great map, with its seals")
	# Built in parts it has to be the same map that everybody else has.
	var whole := HorrorMap.new()
	game.add_child(whole)
	var different := 0
	var kinds: Array[String] = ["Decal", "Label3D", "OmniLight3D"]
	for kind in kinds:
		var one := whole.find_children("*", kind, true, false).map(func(node: Node3D) -> Vector3: return node.position)
		var two: Array = game.map.find_children("*", kind, true, false).map(func(node: Node3D) -> Vector3: return node.position)
		for at: Vector3 in one.slice(0, 400):
			different += 0 if at in two else 1
	_check(different == 0, "built in parts it is the same map", different)
	whole.free()
	game._drop("")


## The host of a guest speaks over the network: the hunt is built behind the cover, whatever else arrives meanwhile.
func _test_guest() -> void:
	var game := get_tree().current_scene
	# There is no host to report to.
	game.set_physics_process(false)
	var chosen := HorrorMap.draw_seals(3, RandomNumberGenerator.new())
	var spot := HorrorMap.places("P")[0]
	game._begin(HorrorRules.Role.SURVIVOR, chosen, spot, 0)
	_check(not game._in_hunt, "a guest sees the picture first")
	_check(await _wait_for_cover() > 0 and game._in_hunt and game.map != null, "then the hunt stands")
	game._begin(HorrorRules.Role.SURVIVOR, chosen, spot, 0)
	game._event("chain", [0, 1])
	_check(game._in_hunt and game.map._built == HorrorMap.PARTS, "an event finds the hunt standing")
	_check(await _wait_for_cover() > 0 and game._in_hunt and game._ground == null, "which is not built twice")
	game._begin(HorrorRules.Role.SURVIVOR, chosen, spot, 0)
	await get_tree().process_frame
	game._lobby(["A", "B"], 1)
	_check(await _wait_for_cover() > 0 and not game._in_hunt and game._ground == null, "called off before it stood: no hunt")
	game._resume(HorrorRules.Role.SURVIVOR, chosen, spot, PackedInt32Array([2, 0, 1]), HorrorRules.Phase.HUNT, 0)
	_check(await _wait_for_cover() > 0 and game._in_hunt and game._locked == 0.0, "somebody who comes back gets their hunt")
	game._drop("")


func _test_hurry() -> void:
	Passage.hurried = true
	Passage.to(Passage.HORROR)
	for i in 4:
		await get_tree().process_frame
	_check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == Passage.HORROR, "without a screen it goes at once")
	_check(get_tree().root.find_children("*", "Passage", false, false).is_empty(), "and leaves nothing behind")
