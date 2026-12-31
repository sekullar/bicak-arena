extends Node
## What the picture of the horror mode costs in each quality, or (with any word after --) what sleeping stains save.
## godot --path . --gpu-index 1 res://art/preview/horror_bench.tscn -- [stains]

const VIEWS := 3
const FRAMES := 9

var game: Node3D
var _spots: Array[Array] = []


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("BENCH on ", RenderingServer.get_video_adapter_name(), " ", get_viewport().size)
	game = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._host("Test", true)
	game.forced_kind = HorrorRules.Kind.WOLF
	game.start_hunt(0)
	game.ui.hud.skip_wheel()
	game._locked = 0.0
	game._bot.frozen = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_find_spots()
	await _wait(60)
	var stains := not OS.get_cmdline_user_args().is_empty()
	for turn in 2:
		if stains:
			game.map._look_wait = INF
			for area: Node3D in game.map._areas.values():
				area.visible = true
			await _measure("all stains awake")
			game.map._look_wait = 0.0
			await _measure("far stains asleep")
			continue
		for level: int in [Graphics.HIGH, Graphics.MEDIUM, Graphics.LOW]:
			Graphics.set_level(level)
			await _wait(20)
			await _measure(["low", "medium", "high"][level])
	get_tree().quit()


func _find_spots() -> void:
	for row in range(1, HorrorMap.plan.size() - 3):
		for column in range(1, HorrorMap.plan[0].length() - 1):
			for way: Vector2i in [Vector2i.RIGHT, Vector2i.UP]:
				var open := 0
				var at := Vector2i(column, row)
				while HorrorMap.plan[at.y][at.x] != "#" and HorrorMap._room_at(at.x, at.y) < 0:
					open += 1
					at += way
				if open >= 9:
					_spots.append([Vector2i(column, row), way])
	seed(3)
	_spots.shuffle()


func _go(i: int) -> void:
	var spot: Array = _spots[i]
	var at := HorrorMap.place(spot[0].x, spot[0].y) + Vector3(0, 0.05, 0)
	game._body.teleport(at)
	game._yaw = -PI / 2 if spot[1] == Vector2i.RIGHT else 0.0
	game._pitch = 0.0


## Card, renderer and program in the middle frame, and what is drawn.
func _measure(what: String) -> void:
	var rid := get_viewport().get_viewport_rid()
	var sum := [0.0, 0.0, 0.0, 0.0]
	for i in VIEWS:
		_go(i)
		await _wait(5)
		var taken: Array[Array] = [[], [], []]
		for k in FRAMES:
			await get_tree().process_frame
			taken[0].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			taken[1].append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
			taken[2].append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		for k in 3:
			taken[k].sort()
			sum[k] += taken[k][FRAMES / 2] / VIEWS
		sum[3] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) / VIEWS
	print("BENCH %-24s card %6.2f  renderer %6.2f  program %6.2f ms  draws %5d" % ([what] + sum))


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
