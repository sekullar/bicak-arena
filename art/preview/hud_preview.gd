extends Node3D
## Visual test scene for ui/hud.tscn across active gameplay, scoreboard, respawn, and match end.

const HUD_SCENE: PackedScene = preload("res://ui/hud.tscn")
const WINDY_VM: PackedScene = preload("res://art/weapons/windy_viewmodel.tscn")

var _hud: Node
var _frame := 0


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

	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 95.0
	cam.current = true
	add_child(cam)

	var vm := WINDY_VM.instantiate()
	cam.add_child(vm)

	_hud = HUD_SCENE.instantiate()
	add_child(_hud)

	# Populate realistic Turkish 12-player match state.
	_hud.call("set_character", "Windy", Color(0.25, 0.85, 0.80))
	_hud.call("set_health", 72, 100)
	_hud.call("set_time_left", 142.0)

	var scores: Array = [
		{"name": "ŞimşekÇocuk", "kills": 14, "deaths": 4, "is_self": false},
		{"name": "RüzgarGülü", "kills": 12, "deaths": 5, "is_self": true},
		{"name": "BoğaGücü", "kills": 9, "deaths": 7, "is_self": false},
		{"name": "ÖfkeliBıçak", "kills": 8, "deaths": 6, "is_self": false},
		{"name": "ÇelikYumruk", "kills": 7, "deaths": 8, "is_self": false},
		{"name": "GölgeAvcısı", "kills": 6, "deaths": 9, "is_self": false},
		{"name": "FırtınaKuşu", "kills": 5, "deaths": 8, "is_self": false},
		{"name": "Kıvılcım", "kills": 4, "deaths": 10, "is_self": false},
		{"name": "DağÖküzü", "kills": 3, "deaths": 9, "is_self": false},
		{"name": "UçanHançer", "kills": 2, "deaths": 11, "is_self": false},
		{"name": "SertÇekiç", "kills": 1, "deaths": 10, "is_self": false},
		{"name": "AcemiOyuncu", "kills": 0, "deaths": 12, "is_self": false},
	]
	_hud.call("set_scores", scores)
	_hud.call("add_kill", "RüzgarGülü", "BoğaGücü")
	_hud.call("add_kill", "ŞimşekÇocuk", "ÖfkeliBıçak")
	_hud.call("add_kill", "ÇelikYumruk", "Kıvılcım")


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 4:
		# Active gameplay HUD + hit marker + directional damage from right & behind.
		_hud.call("show_hit_marker", true)
		_hud.call("show_damage", PI * 0.5)
		_hud.call("show_damage", 0.0)
	elif _frame == 18:
		# Full 12-player scoreboard visible.
		_hud.call("set_scoreboard_visible", true)
	elif _frame == 32:
		# Respawn overlay.
		_hud.call("set_scoreboard_visible", false)
		_hud.call("set_health", 0, 100)
		_hud.call("show_respawn", 2.8)
	elif _frame == 46:
		# Match end overlay.
		_hud.call("hide_respawn")
		_hud.call("set_time_left", 0.0)
		_hud.call("show_match_end", "ŞimşekÇocuk", 5.0)
