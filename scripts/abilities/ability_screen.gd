class_name AbilityScreen
extends CanvasLayer
## Full-screen mood below the HUD: desaturation and a coloured vignette.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grey = 0.0;
uniform float vignette = 0.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	float level = dot(color, vec3(0.3, 0.55, 0.15));
	// Strong reds stay, so marked enemies stand out.
	float red = smoothstep(0.35, 0.6, color.r - max(color.g, color.b));
	color = mix(color, vec3(level) * 0.82, grey * (1.0 - red));
	float edge = smoothstep(0.38, 0.95, length((UV - 0.5) * vec2(1.5, 1.35)));
	COLOR = vec4(mix(color, tint.rgb, edge * vignette), 1.0);
}
"""

var _material := ShaderMaterial.new()
var _rect := ColorRect.new()
var _grey := 0.0
var _vignette := 0.0
var _tint := Color.BLACK


func _ready() -> void:
	layer = -1
	_material.shader = Shader.new()
	_material.shader.code = SHADER
	_rect.material = _material
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.hide()


func blend_to(grey: float, vignette: float, tint: Color, delta: float) -> void:
	var weight := 1.0 - exp(-9.0 * delta)
	_grey = lerpf(_grey, grey, weight)
	_vignette = lerpf(_vignette, vignette, weight)
	if vignette > 0.0:
		_tint = _tint.lerp(tint, weight)
	_rect.visible = _grey > 0.01 or _vignette > 0.01
	if _rect.visible:
		_material.set_shader_parameter("grey", _grey)
		_material.set_shader_parameter("vignette", _vignette)
		_material.set_shader_parameter("tint", _tint)
