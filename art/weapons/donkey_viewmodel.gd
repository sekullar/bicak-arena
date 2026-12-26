extends ViewmodelBase
## A donkey in first person: its own forehead and ears from behind, which prick up for a bray.

const BRAY_SECONDS := 1.35

var _head: Node3D
var _ears: Array[Node3D] = []


func _get_attack_duration(_heavy: bool) -> float:
	return BRAY_SECONDS


func _get_impact_time(_heavy: bool) -> float:
	return 0.2


func _build_viewmodel(rig_root: Node3D) -> void:
	var fur := DonkeyModel.fur_material(0.006)
	var dark := DonkeyModel.dark_material(0.005)
	_head = Node3D.new()
	rig_root.add_child(_head)
	_add(_head, ToonMesh.curved_tube(PackedVector3Array([Vector3(0, -0.10, 0.14), Vector3(0, 0.0, 0.0), Vector3(0, -0.03, -0.20), Vector3(0, -0.12, -0.42)]),
			PackedFloat32Array([0.10, 0.17, 0.15, 0.10]), 18), fur)
	for i in 4:
		var tuft := SphereMesh.new()
		tuft.radius = 0.5
		tuft.height = 1.0
		var ball := _add(_head, tuft, dark)
		ball.position = Vector3([0.012, -0.015, 0.01, 0.0][i], 0.15 + 0.015 * sin(i * 2.0), 0.08 - i * 0.075)
		ball.scale = Vector3(0.06, 0.13, 0.12)
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(side * 0.12, 0.11, -0.02)
		_head.add_child(ear)
		_add(ear, DonkeyModel.ear_mesh(0.95), fur)
		_ears.append(ear)


func _add(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := ToonMesh.make_instance(mesh, material)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	_meshes.append(part)
	return part


func _apply_pose(_delta: float) -> void:
	var cry := 0.0
	if _attack_active:
		var share := _attack_time / BRAY_SECONDS
		cry = smoothstep(0.0, 0.12, share) * (1.0 - smoothstep(0.8, 1.0, share))
	var pace := clampf(_smooth_speed / 10.0, 0.0, 1.0)
	_head.position = Vector3(0.0, -0.62 + cry * 0.10 + sin(_bob_phase * 2.0) * 0.012 * pace, -0.72)
	_head.rotation = Vector3(cry * 0.30, 0.0, sin(_bob_phase) * 0.03 * pace + sin(_attack_time * 40.0) * 0.03 * cry)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var twitch := maxf(sin(_idle_time * 1.3 + i * 2.4) - 0.9, 0.0) * 10.0 * sin(_idle_time * 32.0) * 0.2
		_ears[i].rotation = Vector3(0.25 * pace - 0.35 * cry, 0.0, -side * (0.30 + 0.12 * sin(_bob_phase * 2.0) * pace) + twitch)
