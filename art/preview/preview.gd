extends Node3D
## Visual showcase scene for characters, weapons, animations, highlight, and 40m silhouette check.

const WINDY_SCENE: PackedScene = preload("res://art/characters/windy_model.tscn")
const BULLI_SCENE: PackedScene = preload("res://art/characters/bulli_model.tscn")

var _windy: CharacterModel
var _bulli: CharacterModel
var _windy_blade_show: Node3D
var _bulli_axe_show: Node3D
var _camera: Camera3D
var _wall_cover: MeshInstance3D
var _frame := 0
var _dummy_mats: Array[ShaderMaterial] = []
var _dummy_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_setup_stage()

	_windy = WINDY_SCENE.instantiate() as CharacterModel
	_windy.position = Vector3(-1.35, 0.0, 0.0)
	_windy.rotation_degrees = Vector3(0.0, 162.0, 0.0)
	add_child(_windy)

	_bulli = BULLI_SCENE.instantiate() as CharacterModel
	_bulli.position = Vector3(1.35, 0.0, 0.0)
	_bulli.rotation_degrees = Vector3(0.0, -162.0, 0.0)
	add_child(_bulli)

	# Weapon close-up showcase stands in front-sides.
	_windy_blade_show = WeaponBuilder.build_windy_blade(_dummy_mats, _dummy_meshes, 1.0)
	_windy_blade_show.position = Vector3(-2.65, 1.15, 0.35)
	_windy_blade_show.scale = Vector3.ONE * 1.9
	_windy_blade_show.rotation_degrees = Vector3(-25.0, 35.0, 18.0)
	add_child(_windy_blade_show)

	_bulli_axe_show = WeaponBuilder.build_bulli_axe_hammer(_dummy_mats, _dummy_meshes, 1.0)
	_bulli_axe_show.position = Vector3(2.85, 0.95, 0.35)
	_bulli_axe_show.scale = Vector3.ONE * 1.05
	_bulli_axe_show.rotation_degrees = Vector3(8.0, -38.0, -12.0)
	add_child(_bulli_axe_show)

	# Removable cover wall for testing set_highlight(true) through walls.
	_wall_cover = MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(4.4, 2.4, 0.35)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.35, 0.45, 0.75)
	wall_mat.roughness = 1.0
	wall_mesh.material = wall_mat
	_wall_cover.mesh = wall_mesh
	_wall_cover.position = Vector3(0.0, 1.2, 2.1)
	_wall_cover.visible = false
	add_child(_wall_cover)

	_camera = Camera3D.new()
	_camera.fov = 48.0
	_camera.current = true
	add_child(_camera)
	_camera.look_at_from_position(Vector3(0.0, 1.55, 5.2), Vector3(0.0, 1.05, 0.0), Vector3.UP)


func _setup_stage() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(90.0, 0.4, 90.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.74, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0.0, -0.2, 0.0)
	add_child(floor_node)

	# Height reference posts (1.8m left, 2.0m right) subtly behind characters.
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.95, 0.92, 0.85)
	post_mat.roughness = 1.0
	for pair in [[-2.0, 1.8], [2.2, 2.0]]:
		var h: float = pair[1]
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, h, 0.08)
		bm.material = post_mat
		var p := MeshInstance3D.new()
		p.mesh = bm
		p.position = Vector3(pair[0], h * 0.5, -1.6)
		add_child(p)


func _process(delta: float) -> void:
	_frame += 1
	_windy_blade_show.rotation.y += delta * 1.1
	_bulli_axe_show.rotation.y -= delta * 0.9

	# Cycle through inspection shots across 120 frames (2 seconds at 60 fps).
	if _frame == 1:
		_wall_cover.visible = false
		_windy.set_motion(0.0, true)
		_bulli.set_motion(0.0, true)
		_windy.set_highlight(false)
		_bulli.set_highlight(false)
		_camera.fov = 48.0
		_camera.position = Vector3(0.0, 1.55, 5.4)
		_camera.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	elif _frame == 20:
		# Side / back 3/4 view showing scarf, hood crest, axe-hammer, tail.
		_windy.set_motion(11.0, true)
		_bulli.set_motion(9.0, true)
		_camera.position = Vector3(-4.2, 1.7, -3.4)
		_camera.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	elif _frame == 40:
		# Close-up front running + attacks!
		_windy.play_attack(true)
		_bulli.play_attack(true)
		_camera.position = Vector3(0.0, 1.45, 4.1)
		_camera.look_at(Vector3(0.0, 1.10, 0.0), Vector3.UP)
	elif _frame == 66:
		# Hit flash & highlight through wall check!
		_wall_cover.visible = true
		_windy.set_highlight(true)
		_bulli.set_highlight(true)
		_camera.position = Vector3(0.0, 1.55, 5.2)
		_camera.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	elif _frame == 80:
		# Death confetti pop!
		_wall_cover.visible = false
		_windy.set_highlight(false)
		_bulli.set_highlight(false)
		_windy.play_death()
		_bulli.play_hit()
	elif _frame == 106:
		# 40m silhouette readability test!
		_windy.reset_pose()
		_bulli.reset_pose()
		_windy.set_motion(11.0, true)
		_bulli.set_motion(9.0, true)
		_windy.position = Vector3(-2.6, 0.0, 0.0)
		_bulli.position = Vector3(2.6, 0.0, 0.0)
		_camera.fov = 95.0
		_camera.position = Vector3(0.0, 2.0, 40.0)
		_camera.look_at(Vector3(0.0, 1.1, 0.0), Vector3.UP)
