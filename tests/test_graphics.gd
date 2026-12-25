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
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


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
