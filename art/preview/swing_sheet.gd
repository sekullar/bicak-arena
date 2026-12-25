extends Node3D
## First-person movements frame by frame. After `--`: output file, weapon name, then rows such as
## quick@0.05,0.1  quick2@..  quick3@..  quick4@..  (the nth cut of a chain), heavy@.., equip@.., idle@.., iai:0.55@..
## A "+" behind the name (quick+@..) lets the blow meet a body.

const TILE := Vector2i(480, 270)
const STEP := 1.0 / 120.0


func _ready() -> void:
	var arguments := OS.get_cmdline_user_args()
	add_child(ArenaMap.new())
	var camera := Camera3D.new()
	camera.fov = 95.0
	camera.near = 0.015
	camera.position = Vector3(0, 1.6, 12)
	add_child(camera)
	get_window().size = Vector2i(960, 540)
	var rows := arguments.slice(2)
	var widest := 1
	for row in rows:
		widest = maxi(widest, row.split("@")[1].split(",").size())
	var sheet := Image.create(TILE.x * widest, TILE.y * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size():
		var weapon: ViewmodelBase = load("res://art/weapons/%s_viewmodel.tscn" % arguments[1]).instantiate()
		weapon.scale = Vector3.ONE * 0.3
		camera.add_child(weapon)
		weapon.set_process(false)
		var name_ := rows[r].split("@")[0]
		var moments := rows[r].split("@")[1].split(",")
		var time := _begin(weapon, name_)
		var hits := name_.contains("+")
		for c in moments.size():
			while time < float(moments[c]) - STEP * 0.5:
				time += STEP
				weapon._process(STEP)
				if hits and time >= weapon._get_impact_time(weapon._attack_heavy):
					weapon.play_impact(0.05)
					hits = false
			camera.rotation = weapon.get_camera_motion()
			for i in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, TILE), Vector2i(c, r) * TILE)
		weapon.free()
	sheet.save_jpg(arguments[0], 0.92)
	get_tree().quit()


func _run(weapon: ViewmodelBase, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		weapon._process(STEP)


func _begin(weapon: ViewmodelBase, name_: String) -> float:
	var kind := name_.replace("+", "")
	if kind == "equip":
		weapon.play_equip()
		return 0.0
	_run(weapon, 1.0)
	if kind == "heavy":
		weapon.play_attack(true)
	elif kind.begins_with("quick"):
		for i in maxi(1, int(kind.substr(5))) - 1:
			weapon.play_attack(false)
			_run(weapon, 0.48 if weapon is ViewmodelBase else 0.4)
		weapon.play_attack(false)
	elif kind == "inspect":
		weapon.play_inspect()
	elif kind != "idle":
		var parts := kind.split(":")
		weapon.play_gesture(StringName(parts[0]), float(parts[1]), [], float(parts[2]) if parts.size() > 2 else -1.0)
	return 0.0
