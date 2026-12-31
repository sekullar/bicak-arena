class_name HorrorKnifeHand
extends Node3D
## The survivor's hand with a knife: it sways with the walk, pumps when running and slashes.

const SIZE := 0.105
## The layer of the own hands, as in the game.
const HAND_LAYER := 1 << 1
const REST := Vector3(0.18, -0.18, -0.36)
const SWING := 0.42

var _pivot := Node3D.new()
var _stride := 0.0
var _time := 0.0
var _slash := -1.0
var _run := 0.0


func _init() -> void:
	var model := (load("res://horror/models/hand.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * SIZE
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.layers = HAND_LAYER
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(model)
	add_child(_pivot)


func slash() -> void:
	_slash = 0.0


## stride is the phase of the own steps in radians; run is 1 at a full sprint.
func move(delta: float, speed: float, stride: float, sprinting: bool) -> void:
	_time += delta
	_stride = stride
	_run = move_toward(_run, 1.0 if sprinting and speed > 3.0 else 0.0, delta * 5.0)
	var walk := clampf(speed / 3.2, 0.0, 1.0)
	var at := REST + Vector3(sin(_stride) * 0.012, -absf(cos(_stride)) * 0.014, 0.0) * walk
	at.y += sin(_time * 1.7) * 0.003
	# The blade leans forward and in; in a sprint the arm swings far up and back.
	var turn := Vector3(-0.3, 0.35, 0.12)
	var pump := sin(_stride)
	at += Vector3(0.008 * pump, -0.018 + 0.012 * pump, -0.022 * pump) * _run
	turn += Vector3(-0.08 - 0.07 * pump, 0.0, 0.03) * _run
	if _slash >= 0.0:
		_slash += delta / SWING
		if _slash >= 1.0:
			_slash = -1.0
		else:
			# Up and out, then across the view, then back.
			var lift := sin(clampf(_slash / 0.28, 0.0, 1.0) * PI / 2)
			var cut := smoothstep(0.22, 0.55, _slash)
			var back := smoothstep(0.62, 1.0, _slash)
			at += (Vector3(0.06, 0.07, -0.02) * lift * (1.0 - cut) + Vector3(-0.2, -0.02, -0.2) * cut) * (1.0 - back)
			turn += (Vector3(0.12, -0.1, -0.5) * lift * (1.0 - cut) + Vector3(-0.05, 0.45, 1.15) * cut) * (1.0 - back)
	_pivot.position = at
	_pivot.rotation = turn
