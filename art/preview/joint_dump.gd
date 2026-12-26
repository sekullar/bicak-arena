extends Node
## Prints the joints of every character model. Run headless.


func _ready() -> void:
	Graphics.set_high(false)
	for key in ["windy", "bulli", "foxi", "fismo", "morvi", "drak", "zappi", "hanz", "shad"]:
		var model: CharacterModel = load("res://art/characters/%s_model.tscn" % key).instantiate()
		add_child(model)
		model.set_process(false)
		print("== ", key, " root scale ", model._body_root.scale, " parent ", model._body_root.get_parent().name)
		for joint in ["_hips", "_torso", "_head", "_left_arm", "_left_forearm", "_right_arm", "_right_forearm", "_left_leg", "_left_shin", "_left_foot", "_right_leg", "_tail", "_tail_tip", "_cape", "_cloak_left"]:
			var node: Variant = model.get(joint)
			if node == null:
				print("  ", joint, " -")
			else:
				print("  ", joint, " in ", (node as Node3D).get_parent().name, " at ", node.position.snapped(Vector3.ONE * 0.001), " turn ", node.rotation_degrees.round(), " scale ", node.scale)
		for weapon in model.weapon_nodes():
			if weapon != null and weapon.get_parent() != null:
				print("  WEAPON ", weapon.name, " in ", weapon.get_parent().name, "/", weapon.get_parent().get_parent().name, " at ", weapon.position.snapped(Vector3.ONE * 0.001), " turn ", weapon.rotation_degrees.round())
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var box := part.get_aabb()
			print("  MESH ", model.get_path_to(part), " centre ", (part.transform * box.get_center()).snapped(Vector3.ONE * 0.01), " size ", box.size.snapped(Vector3.ONE * 0.01), "" if part in model._meshes else " (not listed)")
		model.queue_free()
	get_tree().quit()
