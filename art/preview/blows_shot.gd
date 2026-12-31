extends Node3D
## Blows of every character with all their layers: trail, shreds, petals, white hit, cracked ground, bloom and light.
## godot --path . --write-movie OUT.avi --fixed-fps 30 res://art/preview/blows_shot.tscn -- [eyes] [low] [names]
## `eyes` shows them as the player sees them.

const NAMES: Array[String] = ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]

var _camera := Camera3D.new()
var _title := Label.new()


func _ready() -> void:
	var words := Array(OS.get_cmdline_user_args())
	var eyes := words.has("eyes")
	var names := NAMES.filter(func(one: String) -> bool: return words.has(one))
	add_child(ArenaMap.new())
	add_child(_camera)
	var ground := StaticBody3D.new()
	var form := CollisionShape3D.new()
	form.shape = WorldBoundaryShape3D.new()
	ground.add_child(form)
	add_child(ground)
	var plate := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(40, 40)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.40, 0.38)
	stone.roughness = 0.9
	mesh.material = stone
	plate.mesh = mesh
	add_child(plate)
	_camera.fov = 75.0 if eyes else 42.0
	_camera.make_current()
	_title.position = Vector2(40, 24)
	_title.add_theme_font_size_override("font_size", 40)
	_title.add_theme_constant_override("outline_size", 10)
	add_child(_title)
	var victim: CharacterModel = load("res://art/characters/bulli_model.tscn").instantiate()
	add_child(victim)
	victim.position = Vector3(0, 0, -1.9)
	victim.rotation.y = PI
	for name_: String in (names if not names.is_empty() else NAMES):
		await _show(name_, victim, eyes)
	get_tree().quit()


func _show(name_: String, victim: CharacterModel, eyes: bool) -> void:
	var made: Node3D
	if eyes:
		_camera.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))
		_camera.rotation.x = -0.12
		made = load("res://art/weapons/%s_viewmodel.tscn" % name_).instantiate()
		_camera.add_child(made)
	else:
		_camera.look_at_from_position(Vector3(-4.6, 2.0, -1.6), Vector3(0, 0.95, -0.9))
		made = load("res://art/characters/%s_model.tscn" % name_).instantiate()
		add_child(made)
	_title.text = name_.to_upper()
	for i in 400:
		await get_tree().process_frame
		if victim.is_dressed() and (eyes or made.is_dressed()) and ClipPlayer.ensure_loaded():
			break
	made.set_motion(0.0, true)
	await _wait(25)
	var stats: CharacterStats = load("res://characters/%s.tres" % name_)
	for blow: Array in [["HIZLI 1", false, false], ["HIZLI 2 (isabet)", false, true], ["AGIR", true, false], ["AGIR (isabet)", true, true]]:
		_title.text = "%s: %s" % [name_.to_upper(), blow[0]]
		victim.visible = blow[2]
		made.play_attack(blow[1])
		var windup := stats.weapon.windup(blow[1])
		get_tree().create_timer(windup, false).timeout.connect(_land.bind(name_, made, victim, blow[1], blow[2]))
		await _wait(44 if blow[1] else 24)
	made.queue_free()
	await _wait(12)


func _land(name_: String, made: Node3D, victim: CharacterModel, heavy: bool, hits: bool) -> void:
	var theme := BlowTheme.of(name_)
	if heavy:
		GroundBlow.land(self, Vector3.ZERO, Vector3.FORWARD, 1.55, theme)
	if not hits:
		return
	if made is ViewmodelBase:
		made.play_impact(0.07 if heavy else 0.04)
	else:
		made.land_blow(heavy)
	victim.play_hit(0.9 if heavy else 0.4)
	victim.ignite(theme.color, heavy)
	HighFx.strike(self, Vector3(0, 1.1, -1.4), Vector3.FORWARD, heavy, theme.color)
	Petals.burst(self, Vector3(0, 1.1, -1.4), Vector3.FORWARD, theme, 14 if heavy else 6, 6.0 if heavy else 4.0)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
