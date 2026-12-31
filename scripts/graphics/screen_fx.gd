class_name ScreenFx
extends CanvasLayer
## Lens effects of the high quality: dark corners, colour fringes and blur when something hits hard.

const LOOK: Shader = preload("res://art/high/screen.gdshader")

var local: LocalPlayer
var _plate := ColorRect.new()
var _material := ShaderMaterial.new()
var _pain := 0.0
var _triumph := 0.0


func _ready() -> void:
	# Below the HUD and the pictures of the abilities.
	layer = -2
	_material.shader = LOOK
	_plate.material = _material
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_plate)
	Graphics.changed.connect(_follow)
	_follow()


func _follow() -> void:
	visible = Graphics.high


func hurt(amount: float) -> void:
	_pain = clampf(_pain + amount, 0.0, 1.0)


## The player has just killed somebody: the edges light up for a moment.
func triumph() -> void:
	_triumph = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_pain = move_toward(_pain, 0.0, delta * 1.8)
	_material.set_shader_parameter("pain", _pain)
	_triumph = move_toward(_triumph, 0.0, delta * 3.2)
	_material.set_shader_parameter("triumph", _triumph * _triumph)
	_material.set_shader_parameter("jolt", clampf(local.jolt() * Graphics.shake, 0.0, 1.0) if local != null else 0.0)
