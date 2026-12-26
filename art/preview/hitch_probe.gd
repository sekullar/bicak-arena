extends Node
## The real game from the menu into a practice match: prints every frame that took long, and what happened just
## before. Run in a window, without --fixed-fps. Argument: number of the map.

const LIMIT := 28.0

var _last := 0
var _event := "start"
var _count := 0
var _worst := 0.0
var _begin := 0
var _pipelines := 0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var before := Time.get_ticks_usec()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	print("HITCH main scene ready after %.0f ms" % ((Time.get_ticks_usec() - before) / 1000.0))
	_last = Time.get_ticks_usec()
	_begin = _last
	await _pause("menu", 3.0)
	var arguments := OS.get_cmdline_user_args()
	_event = "match starts"
	main._on_practice_requested("Sen", 0, int(arguments[0]) if not arguments.is_empty() else 0)
	await _pause("match starts", 3.0)
	var game: Match = main.get_node("Match")
	var me := game.local_fighter()
	for character in range(1, 9):
		game.request_character(character)
		me.protected_until = 0.0
		me.health = 1
		game.hurt(me, game.fighters[-1], 999, Vector3.ZERO)
		if me.alive:
			print("HITCH could not die")
		await _pause("own death, next %s" % Match.CHARACTERS[character].display_name, Match.RESPAWN_SECONDS - 0.2)
		await _pause("comes back as %s" % Match.CHARACTERS[character].display_name, 1.8)
	print("HITCH %d long frames, worst %.0f ms" % [_count, _worst])
	get_tree().quit()


func _pause(event: String, seconds: float) -> void:
	_event = event
	await get_tree().create_timer(seconds).timeout


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if _begin > 0 and took > LIMIT:
		_count += 1
		_worst = maxf(_worst, took)
		var pipelines := 0
		for kind in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW]:
			pipelines += int(Performance.get_monitor(kind))
		print("HITCH %5.1f s  %4.0f ms  %s, program %.0f ms, physics %.0f ms, %d new pipelines" % [(now - _begin) / 1e6, took, _event,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, pipelines - _pipelines])
		_pipelines = pipelines
