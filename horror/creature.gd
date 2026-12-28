class_name HorrorCreature
extends Node3D
## What others see of a survivor or the wolf: a skinned model whose bones are moved by code.
## It stands on its own origin and looks towards -z like every body of the game.

var wolf := false
## Set every frame by the game.
var speed := 0.0
var crouched := false
var prone := false
## 0..1 while the wolf is in the air or on its prey.
var leaping := 0.0

var _model: Node3D
var _skeleton: Skeleton3D
var _phase := 0.0
var _low := 0.0
var _flat := 0.0
var _time := 0.0


func _init(is_wolf := false) -> void:
	wolf = is_wolf


func _ready() -> void:
	var path := "res://horror/models/%s.glb" % ("kurt" if wolf else "kacan")
	_model = (load(path) as PackedScene).instantiate()
	# Both come about one unit long, centred, looking towards +z.
	var size := 1.9 if wolf else 1.75
	_model.scale = Vector3.ONE * size
	_model.position.y = size * (0.339 if wolf else 0.5)
	var turned := Node3D.new()
	turned.rotation.y = PI
	turned.add_child(_model)
	add_child(turned)
	var found := _model.find_children("*", "Skeleton3D", true, false)
	_skeleton = found[0] if not found.is_empty() else null


func has_skeleton() -> bool:
	return _skeleton != null


func _process(delta: float) -> void:
	if _skeleton == null or not is_visible_in_tree():
		return
	_time += delta
	var stride := clampf(speed / (4.0 if wolf else 3.0), 0.0, 1.0)
	_phase = fmod(_phase + delta * speed * (1.9 if wolf else 2.3), TAU)
	_low = lerpf(_low, 1.0 if crouched else 0.0, 1.0 - exp(-10.0 * delta))
	_flat = lerpf(_flat, 1.0 if prone else 0.0, 1.0 - exp(-9.0 * delta))
	var breath := sin(_time * (3.4 if wolf else 1.8))
	if wolf:
		_move_wolf(stride, breath)
	else:
		_move_person(stride, breath)


func _move_person(stride: float, breath: float) -> void:
	var swing := sin(_phase) * 0.6 * stride
	for side: String in ["L", "R"]:
		var step := swing if side == "L" else -swing
		var lift := maxf(cos(_phase) if side == "L" else -cos(_phase), 0.0) * stride
		_turn("thigh_" + side, -step - _low * 1.0)
		_turn("shin_" + side, lift * 1.1 + _low * 1.7)
		_turn("foot_" + side, -_low * 0.6)
		# The model came with its arms held out: let them hang.
		_turn("upper_arm_" + side, step * 0.7 - _flat * (2.4 + swing * (0.4 if side == "L" else -0.4)), 0.0,
				-0.32 if side == "L" else 0.32)
		_turn("forearm_" + side, -0.2 - stride * 0.4 - _low * 0.4)
	_turn("spine", stride * 0.08 + _low * 0.45 + breath * 0.015)
	_turn("neck", -_low * 0.3 - _flat * 0.6)
	# Prone: the whole figure tips forward onto the floor.
	rotation.x = -_flat * PI * 0.47
	position.y = _flat * 0.18 - _low * 0.38 * (1.0 - _flat)


func _move_wolf(stride: float, breath: float) -> void:
	# A trot: the legs move in diagonal pairs.
	var swing := sin(_phase) * 0.55 * stride
	for side: String in ["L", "R"]:
		var sign_ := 1.0 if side == "L" else -1.0
		var lift := maxf(cos(_phase) * sign_, 0.0) * stride
		var back_lift := maxf(-cos(_phase) * sign_, 0.0) * stride
		_turn("upper_arm_" + side, -swing * sign_ - leaping * 1.1)
		_turn("forearm_" + side, lift * 0.9 + leaping * 0.3)
		_turn("hand_" + side, lift * 0.5)
		_turn("thigh_" + side, swing * sign_ + leaping * 0.9)
		_turn("shin_" + side, -back_lift * 0.5 + leaping * 0.4)
		_turn("foot_" + side, back_lift * 0.8)
	_turn("spine", sin(_phase * 2.0) * 0.06 * stride + breath * 0.02)
	_turn("neck", sin(_phase * 2.0 + 0.8) * 0.08 * stride + breath * 0.03 - leaping * 0.2)
	_turn("head", sin(_time * 0.9) * 0.05)
	_turn("jaw", 0.08 + maxf(breath, 0.0) * 0.08 + leaping * 0.35)
	_turn("tail1", 0.0, sin(_time * 2.0) * 0.12 + swing * 0.3)
	_turn("tail2", leaping * 0.4, sin(_time * 2.0 - 1.0) * 0.18)
	position.y = absf(sin(_phase)) * 0.05 * stride


## Turns a bone away from its rest, around axes of the whole skeleton: `pitch` around the
## sideways one (positive tips the top forward), `yaw` around the upright one, `roll` around the one ahead.
func _turn(bone: String, pitch: float, yaw := 0.0, roll := 0.0) -> void:
	var index := _skeleton.find_bone(bone)
	if index < 0:
		return
	var rest := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	var whole := _skeleton.get_bone_global_rest(index).basis.get_rotation_quaternion()
	var turn := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, roll)
	_skeleton.set_bone_pose_rotation(index, rest * (whole.inverse() * turn * whole))
