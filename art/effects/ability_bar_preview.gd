extends Node3D
## Visual preview for ui/ability_bar.tscn integrated with the main HUD across Windy and Bulli states.

const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")
const ABILITY_BAR_SCENE: PackedScene = preload("res://ui/ability_bar.tscn")
const WINDY_VM: PackedScene = preload("res://art/weapons/windy_viewmodel.tscn")
const BULLI_VM: PackedScene = preload("res://art/weapons/bulli_viewmodel.tscn")

var _hud: Node
var _bar: Control
var _cam: Camera3D
var _vm: Node
var _frame := 0
var _cd_q := 3.6
var _cd_e := 2.4


func _ready() -> void:
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(60.0, 0.4, 60.0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.42, 0.74, 0.50)
	floor_mat.roughness = 1.0
	floor_mesh.material = floor_mat
	var fl := MeshInstance3D.new()
	fl.mesh = floor_mesh
	fl.position = Vector3(0.0, -1.6, 0.0)
	add_child(fl)

	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.fov = 95.0
	_cam.current = true
	add_child(_cam)

	_vm = WINDY_VM.instantiate()
	_cam.add_child(_vm)

	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_hud.call("set_character", "Windy", Color(0.25, 0.85, 0.80))
	_hud.call("set_health", 84, 100)
	_hud.call("set_time_left", 195.0)
	_hud.call("set_scores", [
		{"name": "RüzgarGülü", "kills": 9, "deaths": 3, "is_self": true},
		{"name": "BoğaGücü", "kills": 7, "deaths": 4, "is_self": false},
		{"name": "ŞimşekÇocuk", "kills": 5, "deaths": 5, "is_self": false},
	])

	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)

	_bar = ABILITY_BAR_SCENE.instantiate() as Control
	ui_layer.add_child(_bar)

	# Initial state: Windy with C active, Q on cooldown, E ready, X charging 4/6.
	_bar.call("set_character", 0)
	_bar.call("set_dev_mode", false)
	_bar.call("set_slot", 0, 0.0, 10.0, true)
	_bar.call("set_slot", 1, _cd_q, 8.0, false)
	_bar.call("set_slot", 2, 0.0, 6.0, false)
	_bar.call("set_ultimate", 4, 6, false)


func _process(delta: float) -> void:
	_frame += 1

	if _frame < 24:
		_cd_q = maxf(_cd_q - delta, 0.0)
		_bar.call("set_slot", 1, _cd_q, 8.0, false)
	elif _frame == 24:
		# Windy: DEV MODE on, Q finishes cooldown -> ready flash, X ready strong glow!
		_bar.call("set_dev_mode", true)
		_bar.call("set_slot", 0, 0.0, 10.0, false)
		_bar.call("set_slot", 1, 0.0, 8.0, false)
		_bar.call("set_slot", 2, 0.0, 6.0, true)
		_bar.call("set_ultimate", 6, 6, true)
	elif _frame == 48:
		# Switch to Bulli: C active glow, Q ready, E on radial cooldown, X charging 3/5.
		if _vm != null and is_instance_valid(_vm):
			_vm.queue_free()
		_vm = BULLI_VM.instantiate()
		_cam.add_child(_vm)
		_hud.call("set_character", "Bulli", Color(0.96, 0.38, 0.24))
		_bar.call("set_character", 1)
		_bar.call("set_dev_mode", true)
		_bar.call("set_slot", 0, 0.0, 9.0, true)
		_bar.call("set_slot", 1, 0.0, 12.0, false)
		_bar.call("set_slot", 2, _cd_e, 6.0, false)
		_bar.call("set_ultimate", 3, 5, false)
	elif _frame > 48 and _frame < 72:
		_cd_e = maxf(_cd_e - delta, 0.0)
		_bar.call("set_slot", 2, _cd_e, 6.0, false)
	elif _frame == 72:
		# Bulli: ultimate ready glow + denied shake on slot 1 (Q) and slot 3 (X) + DEV MODE off.
		_bar.call("set_dev_mode", false)
		_bar.call("set_slot", 0, 0.0, 9.0, false)
		_bar.call("set_slot", 2, 0.0, 6.0, false)
		_bar.call("set_ultimate", 5, 5, true)
		_bar.call("show_denied", 1)
		_bar.call("show_denied", 3)
