extends Node
## Run: godot --headless --fixed-fps 60 --path . res://tests/test_sculptures.tscn
## Sculpted bodies of the high quality: they follow every movement, their capes hold together, and low quality
## brings back the old body exactly.

const STEP := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	var names := DirAccess.get_directories_at(SkinnedBody.FOLDER)
	_check(not names.is_empty(), "there are sculpted bodies")
	for key in names:
		await _test(key)
	Graphics.set_high(false)
	print("RESULT: %d failure(s)" % _failures)
	get_tree().quit(mini(_failures, 1))


func _test(key: String) -> void:
	Graphics.set_high(false)
	var model: CharacterModel = load("res://art/characters/%s_model.tscn" % key).instantiate()
	add_child(model)
	model.set_process(false)
	_run(model, 10)
	var places: Dictionary[Node3D, Vector3] = {}
	for node: Node3D in [model._torso, model._head, model._left_leg, model._right_leg]:
		places[node] = node.position
	var parts := model._meshes.duplicate()
	var shown := parts.filter(func(part: MeshInstance3D) -> bool: return part.visible).size()
	_check(model._sculpture == null, "%s keeps the old body with low quality" % key)
	Graphics.set_high(true)
	for i in 200:
		model._process(STEP)
		if model._sculpture != null:
			break
		await get_tree().process_frame
	var body := model._sculpture
	_check(body != null, "%s wears the sculpted body" % key)
	if body == null:
		return
	_check(parts.any(func(part: MeshInstance3D) -> bool: return part.visible), "%s keeps the weapon" % key)
	_check(body.mesh.mesh.get_faces().size() / 3 <= 26000, "%s is light" % key, body.mesh.mesh.get_faces().size() / 3)
	var worst := 0.0
	var sound := true
	var stretch := 1.0
	var movements: Array[Callable] = [func() -> void: model.set_motion(12.0, true), func() -> void: model.play_attack(false),
			func() -> void: model.play_attack(true), func() -> void: model.play_gesture(&"guard", 0.5, 0.25),
			func() -> void: model.set_motion(0.0, false), func() -> void: model.play_hit(), func() -> void: model.position += Vector3(9, 0, 3),
			func() -> void: model.rotation.y += 2.5]
	for movement in movements:
		movement.call()
		for i in 40:
			model._process(STEP)
			for b in body.get_bone_count():
				sound = sound and body.get_bone_pose(b).is_finite()
			worst = maxf(worst, (body.get_bone_pose(body.find_bone("head")).origin - _joint(model, model._head)).length())
			for c in body._columns:
				for r in range(1, body._rows):
					var at := c * body._rows + r
					stretch = maxf(stretch, body._points[at].distance_to(body._points[at - 1]) / body._rest[at].distance_to(body._rest[at - 1]))
	_check(sound, "every bone of %s has a sound pose" % key)
	_check(worst < 0.001, "the head of %s follows its joint" % key, worst)
	_check(stretch < 1.45, "the cape of %s does not stretch" % key, stretch)
	_test_calm_cape(model, body, key)
	model.set_cloaked(true)
	_run(model, 5)
	_check(body.mesh.material_override != body.material, "%s can vanish" % key)
	model.set_cloaked(false)
	_run(model, 5)
	_check(body.mesh.material_override == body.material, "%s can appear again" % key)
	Graphics.set_high(false)
	_run(model, 2)
	await get_tree().process_frame
	var back := true
	for node in places:
		if node == model._torso or node == model._head:
			continue
		back = back and node.position.is_equal_approx(places[node])
	_check(model._sculpture == null and not is_instance_valid(body) and back
			and parts.filter(func(part: MeshInstance3D) -> bool: return part.visible).size() == shown and model._meshes.slice(0, parts.size()) == parts,
			"low quality brings the old %s back" % key, [back, shown, parts.filter(func(part: MeshInstance3D) -> bool: return part.visible).size(), model._meshes.size() - parts.size()])
	Graphics.set_high(true)
	for i in 200:
		model._process(STEP)
		if model._sculpture != null:
			break
		await get_tree().process_frame
	model.play_death()
	_run(model, 200)
	_check(model._sculpture != null, "%s dies in the sculpted body" % key)
	model.queue_free()
	await get_tree().process_frame


func _run(model: CharacterModel, frames: int) -> void:
	for i in frames:
		model._process(STEP)


func _joint(model: CharacterModel, node: Node3D) -> Vector3:
	return model._body_root.global_transform.affine_inverse() * node.global_position


func _check(passed: bool, what: String, value: Variant = null) -> void:
	print("%s  %s  %s" % ["PASS" if passed else "FAIL", what, "" if value == null else value])
	if not passed:
		_failures += 1


## A cape comes to rest on someone who stands, and neither a run nor a blow throws it up.
func _test_calm_cape(model: CharacterModel, body: SkinnedBody, key: String) -> void:
	if body._columns == 0 or body._held_by != "torso":
		return
	model.set_motion(0.0, true)
	_run(model, 150)
	var way := 0.0
	for i in 60:
		var before := body._points.duplicate()
		model._process(STEP)
		for at in before.size():
			way = maxf(way, before[at].distance_to(body._points[at]) / STEP)
	_check(way < 0.35, "the cape of %s comes to rest, metres per second" % key, way)
	var most := 0.0
	for blow in [false, false, true]:
		model.set_motion(7.0, true)
		model.play_attack(blow)
		for i in 60:
			model.position.z -= 7.0 * STEP
			model._process(STEP)
			for c in body._columns:
				var hang := body._points[(c + 1) * body._rows - 1] - body._points[c * body._rows]
				most = maxf(most, rad_to_deg(hang.angle_to(body._down)))
	_check(most < 60.0, "the cape of %s stays down, degrees" % key, most)
