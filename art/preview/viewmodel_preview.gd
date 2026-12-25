extends Node3D
## First-person viewmodel inspection scene: checks FOV 95/107, near=0.05 clipping, rest crosshair, attacks.

const WINDY_VM: PackedScene = preload("res://art/weapons/windy_viewmodel.tscn")
const BULLI_VM: PackedScene = preload("res://art/weapons/bulli_viewmodel.tscn")

var _camera: Camera3D
var _windy_vm: ViewmodelBase
var _bulli_vm: ViewmodelBase
var _label: Label
var _frame := 0


func _ready() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(60.0, 0.4, 60.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.74, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0.0, -1.6, 0.0)
	add_child(floor_node)

	# Reference target block in distance so perspective feels like arena.
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(2.0, 2.0, 2.0)
	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(0.97, 0.50, 0.55)
	box_mat.roughness = 1.0
	box_mesh.material = box_mat
	var target := MeshInstance3D.new()
	target.mesh = box_mesh
	target.position = Vector3(0.0, -0.4, -10.0)
	add_child(target)

	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.fov = 95.0
	_camera.current = true
	add_child(_camera)

	_windy_vm = WINDY_VM.instantiate() as ViewmodelBase
	_camera.add_child(_windy_vm)

	_bulli_vm = BULLI_VM.instantiate() as ViewmodelBase
	_bulli_vm.visible = false
	_camera.add_child(_bulli_vm)

	# Crosshair + shot label.
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var cross := Label.new()
	cross.text = "+"
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -20.0
	cross.offset_top = -20.0
	cross.offset_right = 20.0
	cross.offset_bottom = 20.0
	cross.add_theme_font_size_override("font_size", 28)
	cross.add_theme_color_override("font_outline_color", Color.BLACK)
	cross.add_theme_constant_override("outline_size", 6)
	canvas.add_child(cross)

	_label = Label.new()
	_label.position = Vector2(20.0, 16.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	canvas.add_child(_label)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 1:
		_windy_vm.visible = true
		_bulli_vm.visible = false
		_camera.fov = 95.0
		_windy_vm.set_motion(0.0, true)
		_label.text = "Windy VM - Rest - FOV 95"
	elif _frame == 12:
		_camera.fov = 107.0
		_label.text = "Windy VM - Rest - FOV 107"
	elif _frame == 20:
		_camera.fov = 95.0
		_windy_vm.play_attack(false)
		_label.text = "Windy VM - Quick Attack 1"
	elif _frame == 32:
		_windy_vm.play_attack(true)
		_label.text = "Windy VM - Heavy Attack"
	elif _frame == 55:
		_windy_vm.visible = false
		_bulli_vm.visible = true
		_camera.fov = 95.0
		_bulli_vm.set_motion(0.0, true)
		_label.text = "Bulli VM - Rest - FOV 95"
	elif _frame == 66:
		_camera.fov = 107.0
		_label.text = "Bulli VM - Rest - FOV 107"
	elif _frame == 74:
		_camera.fov = 95.0
		_bulli_vm.play_attack(false)
		_label.text = "Bulli VM - Quick Cleave"
	elif _frame == 96:
		_bulli_vm.play_attack(true)
		_label.text = "Bulli VM - Heavy Slam"
