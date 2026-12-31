extends Node
## Is a wolf in the torchlight as hard to see in low quality as in high? How strongly it stands out from the empty corridor
## at several distances: mean difference (0 to 255) over the part of the picture where it stands.
## godot --path . res://art/preview/horror_sight.tscn -- [FOLDER for pictures] [MOST,REACH,GREY ...]

const FAR: Array[float] = [5.0, 8.0, 11.0, 14.0, 18.0]

var game: Node3D
## Under a lamp with free sight from the left.
var _lamp := Vector3.ZERO


func _ready() -> void:
	game = load("res://horror/horror.tscn").instantiate()
	add_child(game)
	game._host("Test", true)
	game.forced_kind = HorrorRules.Kind.WOLF
	game.start_hunt(0)
	game.ui.hud.skip_wheel()
	game.ui.visible = false
	game._locked = 0.0
	game._bot.frozen = true
	var spot := _long_corridor()
	game._body.teleport(spot + Vector3(0, 0.05, 0))
	game._yaw = -PI / 2
	game._pitch = 0.0
	await _wait(40)
	game.map.set_process(false)
	for lamp: OmniLight3D in game.map._lamps:
		var under := Vector3(lamp.position.x, 0, lamp.position.z)
		var free := true
		for k in 11:
			free = free and not HorrorBot._wall_at(under + Vector3.LEFT * k) and absf(HorrorBot._cell_middle(under).z - under.z) < 0.1
		if free:
			_lamp = under
			break
	for lamp: OmniLight3D in game.map._lamps:
		lamp.light_energy = 0.45
	var tries: Array[Vector3] = [Vector3.ZERO]
	for word in OS.get_cmdline_user_args().slice(1):
		var parts := word.split_floats(",")
		tries.append(Vector3(parts[0], parts[1], parts[2]))
	for level: int in [Graphics.HIGH, Graphics.LOW]:
		Graphics.set_level(level)
		game._follow_quality()
		await _wait(20)
		for try_ in tries:
			if level == Graphics.HIGH and try_ != Vector3.ZERO:
				continue
			if try_ != Vector3.ZERO:
				# Most, reach, grey: other values for the sheet of mist.
				var sheet := game._veil.material_override as ShaderMaterial
				sheet.set_shader_parameter("most", try_.x)
				sheet.set_shader_parameter("reach", try_.y)
				sheet.set_shader_parameter("mist", Color(try_.z, try_.z * 1.03, try_.z * 0.97))
			await _row(["low", "medium", "high"][level] + ("" if try_ == Vector3.ZERO else " %.2f %.1f %.2f" % [try_.x, try_.y, try_.z]), spot)
	get_tree().quit()


func _row(what: String, spot: Vector3) -> void:
	_put(spot + Vector3(0, -30, 0))
	await _wait(5)
	var empty := await _picture()
	var middle := empty.get_pixelv(empty.get_size() / 2)
	var row: Array[String] = []
	for far in FAR:
		_put(spot + Vector3.RIGHT * far)
		await _wait(5)
		var seen := await _picture()
		row.append("%6.2f" % _difference(empty, seen, spot + Vector3.RIGHT * far))
		if not OS.get_cmdline_user_args().is_empty():
			seen.save_png("%s/%s_%02d.png" % [OS.get_cmdline_user_args()[0], what.replace(" ", "_"), far])
	# The same in the light of a lamp, own torch off.
	game._light_on = false
	game._body.teleport(_lamp + Vector3.LEFT * 8.0 + Vector3(0, 0.05, 0))
	_put(_lamp + Vector3(0, -30, 0))
	await _wait(6)
	empty = await _picture()
	_put(_lamp)
	await _wait(5)
	var lit := _difference(empty, await _picture(), _lamp)
	game._light_on = true
	game._body.teleport(spot + Vector3(0, 0.05, 0))
	await _wait(5)
	print("SIGHT %-20s torch %s   lamp %6.2f   middle %3d %3d %3d" % [what, " ".join(row), lit, middle.r8, middle.g8, middle.b8])


func _long_corridor() -> Vector3:
	var best := Vector2i.ZERO
	var longest := 0
	for row in range(1, HorrorMap.plan.size() - 1):
		for column in range(1, HorrorMap.plan[0].length() - 1):
			var open := 0
			while HorrorMap.plan[row][column + open] == ".":
				open += 1
			if open > longest:
				longest = open
				best = Vector2i(column, row)
	print("SIGHT corridor of %d cells" % longest)
	return HorrorMap.place(best.x, best.y)


func _put(at: Vector3) -> void:
	game._bot.place(at)
	game._bodies[game.BOT].pos = at
	game._bodies[game.BOT].yaw = PI / 2


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _difference(empty: Image, seen: Image, at: Vector3) -> float:
	var camera: Camera3D = game._camera
	var low := camera.unproject_position(at + Vector3(0, 0.0, -0.8))
	var high := camera.unproject_position(at + Vector3(0, 1.9, 0.8))
	var box := Rect2i(Rect2(low, Vector2.ZERO).expand(high).abs()).intersection(Rect2i(Vector2i.ZERO, empty.get_size()))
	var sum := 0.0
	var count := 0
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			sum += absf(empty.get_pixel(x, y).get_luminance() - seen.get_pixel(x, y).get_luminance()) * 255.0
			count += 1
	return sum / maxf(count, 1.0)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
