extends "res://art/characters/morvi_model.gd"
## Skeleton of Hanz and Shad.

const UPPER := 0.27
const LOWER := 0.285
const THIGH := 0.42
const SHIN := 0.42
const HIP_HEIGHT := 0.918
const SOLE := 0.050


func set_crow(_on: bool) -> void:
	pass


## Name of the stroke in `_moves`.
func _stroke_name() -> StringName:
	return &"heavy" if _attack_heavy else &"quick"


func _skin_keeps() -> Array[Node3D]:
	return weapon_nodes()


func skin_stand() -> float:
	return 0.0


func _on_skin(_on: bool) -> void:
	pass


func _node(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _build_skeleton(root: Node3D, hip_width: float, shoulder_width: float) -> void:
	_hips = _node(root, "Hips", Vector3(0.0, HIP_HEIGHT, 0.0))
	_torso = _node(_hips, "Torso", Vector3(0.0, 0.07, 0.0))
	_head = _node(_torso, "Head", Vector3(0.0, 0.465, 0.0))
	_left_leg = _node(_hips, "LeftLeg", Vector3(-hip_width, -0.02, 0.0))
	_right_leg = _node(_hips, "RightLeg", Vector3(hip_width, -0.02, 0.0))
	_left_shin = _node(_left_leg, "Shin", Vector3(0.0, -THIGH, 0.0))
	_right_shin = _node(_right_leg, "Shin", Vector3(0.0, -THIGH, 0.0))
	_left_foot = _node(_left_shin, "Foot", Vector3(0.0, -SHIN, 0.0))
	_right_foot = _node(_right_shin, "Foot", Vector3(0.0, -SHIN, 0.0))
	_left_arm = _node(_torso, "LeftArm", Vector3(-shoulder_width, 0.375, 0.0))
	_right_arm = _node(_torso, "RightArm", Vector3(shoulder_width, 0.375, 0.0))
	_left_forearm = _node(_left_arm, "Forearm", Vector3(0.0, -UPPER, 0.0))
	_right_forearm = _node(_right_arm, "Forearm", Vector3(0.0, -UPPER, 0.0))
