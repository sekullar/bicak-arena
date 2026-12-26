extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_graphics.tscn
## Switching the graphics quality during a match: low must come back exactly, high must clean up after itself.

var _failures := 0


func _ready() -> void:
	Graphics.set_high(false)
	var toon: Shader = Graphics.TOON
	var before := toon.code
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var game: Match = main.get_node("Match")
	var abilities: Abilities = main.get_node("Abilities")
	for map in MapList.MAPS.size():
		main._on_practice_requested("Ben", 3, map)
		await _wait(0.3)
		var arena: ArenaMap = game.arena.map
		var look := arena._world.environment
		var sun := arena._sun.light_energy
		var outlines := _outlines(main)
		Graphics.set_high(true)
		await _wait(0.2)
		_check(arena._world.environment != look and arena._world.environment.ssao_enabled and toon.code != before,
				"map %d is dressed for high quality" % map)
		_check(_outlines(main) == 0 and outlines > 20, "drawn outlines are gone", [outlines, _outlines(main)])
		if map == 0:
			for fighter: Fighter in game.fighters.values():
				# The bots would add effects of their own.
				fighter.brain = null
			for effect: StringName in Abilities.EFFECTS:
				var node := abilities._effect(effect, Vector3(3, 0.1, 3), Vector3.FORWARD, 0.4, 2.0)
				await _wait(0.05)
				if HighFx.LOOKS.has(String(effect)):
					_check(node == null or not is_instance_valid(node) or node.has_meta("high_fx"), "%s is enhanced" % effect)
				if is_instance_valid(node):
					node.stop()
			HighFx.strike(game, Vector3.UP, Vector3.FORWARD, true, Color.RED)
			HighFx.death(game, Vector3.UP, Color.RED)
			await _wait(7.0)
			_check(HighFx._lights == 0, "no light is left over", HighFx._lights)
			_check(get_tree().root.find_children("*", "Decal", true, false).is_empty(), "no burnt spot is left over")
		main._on_practice_requested("Ben", 5, map)
		await _wait(0.3)
		_check(_outlines(main) == 0, "new fighters come without outlines", _outlines(main))
		arena = game.arena.map
		Graphics.set_high(false)
		await _wait(0.1)
		_check(toon.code == before and not arena._world.environment.ssao_enabled and is_equal_approx(arena._sun.light_energy, sun)
				and arena._sun.directional_shadow_max_distance == 90.0, "map %d is back in the old look" % map)
		_check(_outlines(main) > 20, "with outlines", _outlines(main))
	for key: String in EffectCache._materials:
		var material := EffectCache._materials[key] as ShaderMaterial
		if Graphics.VAPORS.has(key):
			_check(material.shader == toon, "%s is solid again" % key)
	_test_display()
	_test_report(game)
	await _test_leaving()
	await _test_menu(main)
	# The aim must never move, however hard the picture shakes.
	Graphics.set_high(true)
	var local: LocalPlayer = main.get_node("LocalPlayer")
	var aim := Vector2(local._yaw, local._pitch)
	local.add_shake(1.35)
	await _wait(0.1)
	_check(local.jolt() > 0.5 and aim == Vector2(local._yaw, local._pitch), "shaking leaves the aim alone", local.jolt())
	Graphics.shake = 0.0
	local._kick = Vector3.ZERO
	local._kick_speed = Vector3.ZERO
	local.add_shake(1.35)
	await _wait(0.05)
	var body := local._fighter.get_global_transform_interpolated().origin
	_check(Vector2(local.camera.global_position.x - body.x, local.camera.global_position.z - body.z).length() < 0.02, "and can be switched off")
	Graphics.shake = 1.0
	main._leave("", false)
	await _wait(0.3)
	_check(main.get_node("Menus/MainMenu").process_mode == Node.PROCESS_MODE_INHERIT, "the menu wakes up again")
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_display() -> void:
	Graphics.set_level(Graphics.MEDIUM)
	_check(Graphics.high and Graphics.level == Graphics.MEDIUM, "medium wears the high look")
	Graphics.set_level(Graphics.LOW)
	_check(not Graphics.high, "low does not")
	var display := DisplaySettings.new()
	display._scale_now = 1.0
	_check(is_equal_approx(display.next_scale(40.0, 20.0), 0.9), "a busy card gets a smaller picture")
	_check(is_equal_approx(display.next_scale(60.0, 11.0), 1.0), "a content one keeps it")
	display._scale_now = 0.5
	_check(is_equal_approx(display.next_scale(20.0, 40.0), 0.5), "never below half")
	_check(is_equal_approx(display.next_scale(60.0, 3.0), 0.6), "an idle one gets a larger picture")
	# Without a clock: try, and go back for good when it brought nothing.
	display._scale_now = 1.0
	display._scale_now = display.next_scale(30.0, 0.0)
	_check(is_equal_approx(display._scale_now, 0.9), "without a clock it tries")
	display._scale_now = display.next_scale(30.0, 0.0)
	_check(is_equal_approx(display._scale_now, 1.0) and is_equal_approx(display.next_scale(30.0, 0.0), 1.0), "and gives up when it was no use")
	_check(DisplaySettings.is_locked(30.1, 6.0, 5.0) and not DisplaySettings.is_locked(30.0, 28.0, 5.0)
			and not DisplaySettings.is_locked(60.0, 6.0, 5.0), "a locked screen is told from a slow game")
	display.scale_wanted = 0.7
	display.vsync = false
	display.limit = 120
	var settings := ConfigFile.new()
	display.write(settings)
	var again := DisplaySettings.new()
	again.read(settings)
	_check(is_equal_approx(again.scale_wanted, 0.7) and not again.vsync and again.limit == 120, "settings survive")
	display.free()
	again.free()


## Closing during a load locks the engine up, so the game waits for it.
func _test_leaving() -> void:
	var file: String = Match.CHARACTERS[8].viewmodel_path
	BackgroundLoads.request(file)
	_check(BackgroundLoads._open.has(file) and not get_tree().auto_accept_quit, "the game knows what loads")
	for i in 600:
		if not BackgroundLoads.any_loading():
			break
		await _wait(0.02)
	BackgroundLoads.collect()
	_check(BackgroundLoads._open.is_empty() and not BackgroundLoads.any_loading(), "and hands it back")
	BackgroundLoads.closed = true
	BackgroundLoads.request(file)
	_check(BackgroundLoads._open.is_empty(), "nothing new begins while closing")
	BackgroundLoads.closed = false


func _test_report(game: Match) -> void:
	var log := PerformanceLog.new()
	add_child(log)
	log.set_process(false)
	_check(log.report().contains("Maç ölçümü yok"), "without a match the report says so")
	log._map = "Harita"
	for i in 5940:
		log.add_frame(20.0)
	for i in 59:
		log.add_frame(40.0)
	log.note("Fismo: Alev")
	log.add_frame(180.0)
	var text := log.report()
	_check(log.slowest(0.01) == 40.0 and text.contains("ortalama 49") and text.contains("en yavaş %1: 25"), "rates", text)
	_check(log._hitch_count == 1 and text.contains("180 ms, 2:01, hemen önce: Fismo: Alev"), "the hitch has its cause")
	_check(log._minutes.size() == 3 and text.contains("3. dk"), "every minute counts", log._minutes)
	_check(not text.contains(game.local_fighter().player_name) and not text.contains(OS.get_environment("USERNAME"))
			and not text.contains(OS.get_environment("COMPUTERNAME")), "nothing personal inside")
	_check(PerformanceLog.verdict(40.0, 24.0, 0.0, false).begins_with("ekran kartı yetişemiyor")
			and PerformanceLog.verdict(40.0, 8.0, 0.0, false).contains("işlemci")
			and PerformanceLog.verdict(40.0, 0.0, 0.0, false).contains("belli değil")
			and PerformanceLog.verdict(60.0, 5.0, 60.0, true).contains("sınırda")
			and PerformanceLog.verdict(30.0, 6.0, 60.0, true).contains("kilitli")
			and PerformanceLog.verdict(31.0, 17.0, 60.0, true).begins_with("ekran kartı yetişemiyor"), "verdicts")
	log.free()


func _test_menu(main: Node) -> void:
	var menu: Control = main.find_children("*", "MainMenu", true, false)[0] if not main.find_children("*", "MainMenu", true, false).is_empty() else main.get_node("Menus/MainMenu")
	_check(menu.process_mode == Node.PROCESS_MODE_DISABLED, "the hidden menu rests during a match")


func _outlines(from: Node) -> int:
	return from.find_children("*", "MeshInstance3D", true, false).filter(func(part: MeshInstance3D) -> bool:
		var layer: Material = part.material_override.next_pass if part.material_override != null else null
		# Layers of fur are no outlines.
		return layer != null and not (layer is ShaderMaterial and (layer as ShaderMaterial).shader == Graphics.FUR)).size()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, label: String, detail: Variant = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1
