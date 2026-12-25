extends Node3D
## Visual verification showcase for all 10 ability effects across deterministic camera shots.

const WINDY_MODEL: PackedScene = preload("res://art/characters/windy_model.tscn")
const BULLI_MODEL: PackedScene = preload("res://art/characters/bulli_model.tscn")

const SMALL_TORNADO: PackedScene = preload("res://art/effects/small_tornado.tscn")
const BIG_TORNADO: PackedScene = preload("res://art/effects/big_tornado.tscn")
const DASH_BURST: PackedScene = preload("res://art/effects/dash_burst.tscn")
const WALL_BURST: PackedScene = preload("res://art/effects/wall_burst.tscn")
const ROCK_FX: PackedScene = preload("res://art/effects/rock.tscn")
const ROCK_SHATTER: PackedScene = preload("res://art/effects/rock_shatter.tscn")
const CHARGE_TRAIL: PackedScene = preload("res://art/effects/charge_trail.tscn")
const RAGE_AURA: PackedScene = preload("res://art/effects/rage_aura.tscn")
const GROUND_WARNING: PackedScene = preload("res://art/effects/ground_warning.tscn")
const GROUND_SLAM: PackedScene = preload("res://art/effects/ground_slam.tscn")

var _camera: Camera3D
var _stage: Node3D
var _frame := 0

var _moving_rock: Node3D
var _charging_bulli: Node3D
var _big_tornado_node: Node3D
var _big_tornado_target: Node3D


func _ready() -> void:
	_build_base_arena()

	_stage = Node3D.new()
	_stage.name = "Stage"
	add_child(_stage)

	_camera = Camera3D.new()
	_camera.fov = 55.0
	_camera.near = 0.05
	_camera.far = 200.0
	_camera.current = true
	add_child(_camera)

	_setup_shot_1_windy_small()


func _build_base_arena() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(120.0, 0.4, 120.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.74, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var fl := MeshInstance3D.new()
	fl.mesh = floor_mesh
	fl.position = Vector3(0.0, -0.2, 0.0)
	add_child(fl)


func _clear_stage() -> void:
	_moving_rock = null
	_charging_bulli = null
	_big_tornado_node = null
	_big_tornado_target = null
	for c in _stage.get_children():
		_stage.remove_child(c)
		c.queue_free()


func _add_marker_post(pos: Vector3, height := 1.6, color := Color(1.0, 0.96, 0.25)) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.10, height, 0.10)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = Vector3(pos.x, height * 0.5, pos.z)
	_stage.add_child(mi)


func _setup_shot_1_windy_small() -> void:
	_clear_stage()

	# Left: small_tornado (radius 1.8, height ~3.5) with Windy standing nearby for scale.
	var tornado := SMALL_TORNADO.instantiate() as Node3D
	tornado.position = Vector3(-3.4, 0.0, 0.0)
	_stage.add_child(tornado)
	tornado.call("play", 3.0, 1.8)

	# Center: Windy performing dash_burst (-Z facing right-forward for clear side profile).
	var windy := WINDY_MODEL.instantiate() as Node3D
	windy.position = Vector3(0.2, 0.0, 0.3)
	windy.rotation_degrees = Vector3(0.0, -65.0, 0.0)
	_stage.add_child(windy)
	windy.call("set_motion", 11.0, true)

	var dash := DASH_BURST.instantiate() as Node3D
	dash.position = windy.position
	dash.rotation = windy.rotation
	_stage.add_child(dash)
	dash.call("play", 0.0, 1.2)

	# Right: wall block with wall_burst (-Z pointing away from wall toward camera-left).
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(0.4, 3.6, 3.6)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.98, 0.72, 0.30)
	wall_mat.roughness = 1.0
	wall_mesh.material = wall_mat
	var wall := MeshInstance3D.new()
	wall.mesh = wall_mesh
	wall.position = Vector3(4.3, 1.8, 0.0)
	_stage.add_child(wall)

	var wb := WALL_BURST.instantiate() as Node3D
	wb.position = Vector3(4.06, 1.4, 0.0)
	# Local -Z points along -X (away from the wall into the arena).
	wb.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_stage.add_child(wb)
	wb.call("play", 0.0, 1.15)

	_camera.fov = 52.0
	_camera.look_at_from_position(Vector3(0.3, 2.7, 9.6), Vector3(0.3, 1.5, 0.0), Vector3.UP)


func _setup_shot_2_big_tornado() -> void:
	_clear_stage()

	_big_tornado_node = BIG_TORNADO.instantiate() as Node3D
	_big_tornado_node.position = Vector3.ZERO
	_stage.add_child(_big_tornado_node)
	_big_tornado_node.call("play", 6.0, 7.0)

	# Place Windy outside edge and Bulli inside to check scale and interior visibility.
	var windy := WINDY_MODEL.instantiate() as Node3D
	windy.position = Vector3(-8.5, 0.0, 2.0)
	windy.rotation_degrees = Vector3(0.0, 160.0, 0.0)
	_stage.add_child(windy)

	_big_tornado_target = BULLI_MODEL.instantiate() as Node3D
	_big_tornado_target.position = Vector3(0.0, 0.0, -3.2)
	_big_tornado_target.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_stage.add_child(_big_tornado_target)

	_camera.fov = 58.0
	_camera.look_at_from_position(Vector3(0.0, 7.5, 24.5), Vector3(0.0, 7.2, 0.0), Vector3.UP)


func _setup_shot_3_inside_big_tornado() -> void:
	# Keep the live big_tornado running and move camera INSIDE its 7m radius!
	_camera.fov = 85.0
	_camera.look_at_from_position(Vector3(0.0, 1.65, 3.2), Vector3(0.0, 1.25, -3.2), Vector3.UP)


func _setup_shot_4_rock_and_shatter() -> void:
	_clear_stage()

	# Left/moving: tumbling 0.9m boulder flying across from left to right.
	_moving_rock = ROCK_FX.instantiate() as Node3D
	_moving_rock.position = Vector3(-4.2, 1.25, 0.2)
	_moving_rock.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	_stage.add_child(_moving_rock)
	_moving_rock.call("play", 2.0, 0.45)

	# Right: rock_shatter bursting into pieces with dust.
	var shatter := ROCK_SHATTER.instantiate() as Node3D
	shatter.position = Vector3(2.4, 1.2, 0.0)
	_stage.add_child(shatter)
	shatter.call("play", 0.0, 1.2)

	# Scale reference Bulli in background.
	var bulli := BULLI_MODEL.instantiate() as Node3D
	bulli.position = Vector3(0.0, 0.0, -2.5)
	bulli.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_stage.add_child(bulli)

	_camera.fov = 50.0
	_camera.look_at_from_position(Vector3(0.0, 2.3, 8.2), Vector3(0.0, 1.15, 0.0), Vector3.UP)


func _setup_shot_5_charge_and_rage() -> void:
	_clear_stage()

	# Left: Bulli charging diagonally forward with charge_trail attached.
	_charging_bulli = Node3D.new()
	_charging_bulli.position = Vector3(-3.0, 0.0, 1.5)
	_charging_bulli.rotation_degrees = Vector3(0.0, -32.0, 0.0)
	_stage.add_child(_charging_bulli)

	var b1 := BULLI_MODEL.instantiate() as Node3D
	_charging_bulli.add_child(b1)
	b1.call("set_motion", 12.0, true)

	var charge := CHARGE_TRAIL.instantiate() as Node3D
	_charging_bulli.add_child(charge)
	charge.call("play", 2.0, 1.2)

	# Right: Bulli standing with rage_aura (5s) verifying body stays clearly visible.
	var b2 := BULLI_MODEL.instantiate() as Node3D
	b2.position = Vector3(2.4, 0.0, 0.0)
	b2.rotation_degrees = Vector3(0.0, 165.0, 0.0)
	_stage.add_child(b2)

	var rage := RAGE_AURA.instantiate() as Node3D
	rage.position = b2.position
	_stage.add_child(rage)
	rage.call("play", 5.0, 1.2)

	_camera.fov = 50.0
	_camera.look_at_from_position(Vector3(0.0, 2.5, 8.5), Vector3(0.0, 1.1, 0.0), Vector3.UP)


func _setup_shot_6_ground_warning() -> void:
	_clear_stage()

	# 4 contrasting floor tiles (red, bright yellow, dark navy, white) to verify readability on any floor.
	var tiles: Array = [
		[Vector3(-2.5, 0.005, -2.5), Color(0.95, 0.25, 0.25)],
		[Vector3(2.5, 0.005, -2.5), Color(0.98, 0.88, 0.24)],
		[Vector3(-2.5, 0.005, 2.5), Color(0.10, 0.12, 0.20)],
		[Vector3(2.5, 0.005, 2.5), Color(0.96, 0.96, 0.96)],
	]
	for t in tiles:
		var bm := BoxMesh.new()
		bm.size = Vector3(5.0, 0.02, 5.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = t[1] as Color
		mat.roughness = 1.0
		bm.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = t[0] as Vector3
		_stage.add_child(mi)

	# Exact 3.5m radius ground_warning + 4 marker posts at exact +/-3.5m.
	var warn := GROUND_WARNING.instantiate() as Node3D
	_stage.add_child(warn)
	warn.call("play", 0.55, 3.5)

	for pt in [Vector3(3.5, 0.0, 0.0), Vector3(-3.5, 0.0, 0.0), Vector3(0.0, 0.0, 3.5), Vector3(0.0, 0.0, -3.5)]:
		_add_marker_post(pt, 0.8, Color(0.20, 0.95, 0.88))

	_camera.fov = 52.0
	_camera.look_at_from_position(Vector3(0.0, 7.6, 6.2), Vector3(0.0, 0.0, 0.0), Vector3.UP)


func _setup_shot_7_ground_slam() -> void:
	_clear_stage()

	# Bulli at slam epicenter + exact 4.5m radius marker posts.
	var bulli := BULLI_MODEL.instantiate() as Node3D
	bulli.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	_stage.add_child(bulli)

	var slam := GROUND_SLAM.instantiate() as Node3D
	_stage.add_child(slam)
	slam.call("play", 0.0, 4.5)

	for pt in [Vector3(4.5, 0.0, 0.0), Vector3(-4.5, 0.0, 0.0), Vector3(0.0, 0.0, 4.5), Vector3(0.0, 0.0, -4.5)]:
		_add_marker_post(pt, 1.2, Color(0.20, 0.95, 0.88))

	_camera.fov = 54.0
	_camera.look_at_from_position(Vector3(0.0, 5.2, 10.6), Vector3(0.0, 0.7, 0.0), Vector3.UP)


func _process(delta: float) -> void:
	_frame += 1

	if _moving_rock != null and is_instance_valid(_moving_rock):
		_moving_rock.position.x += delta * 5.2
	if _charging_bulli != null and is_instance_valid(_charging_bulli):
		_charging_bulli.position += -_charging_bulli.global_transform.basis.z * (delta * 4.5)

	if _frame == 24:
		_setup_shot_2_big_tornado()
	elif _frame == 52:
		_setup_shot_3_inside_big_tornado()
	elif _frame == 72:
		_setup_shot_4_rock_and_shatter()
	elif _frame == 96:
		_setup_shot_5_charge_and_rage()
	elif _frame == 124:
		_setup_shot_6_ground_warning()
	elif _frame == 156:
		_setup_shot_7_ground_slam()
