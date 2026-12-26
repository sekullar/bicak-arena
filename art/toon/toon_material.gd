class_name ToonMaterial
extends RefCounted
## Factory for unique per-instance cartoon ShaderMaterials with inverted-hull outlines.

const TOON_SHADER: Shader = preload("res://art/toon/toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://art/toon/outline.gdshader")
const HIGHLIGHT_SHADER: Shader = preload("res://art/toon/highlight.gdshader")

## What a part of a character is made of. Only the high quality shows it.
enum Kind { LINEN, WOOL, VELVET, HIDE, HAIR, SKIN, FUR, BONE }

## [layer of the surface details, repeats per metre, relief, cloth, light from behind]
const KINDS := {
	Kind.LINEN: [9, 3.0, 0.9, 1.0, 0.0],
	Kind.WOOL: [10, 3.0, 1.1, 1.0, 0.0],
	Kind.VELVET: [11, 2.6, 1.0, 1.0, 0.35],
	Kind.HIDE: [12, 2.6, 1.3, 0.0, 0.0],
	Kind.HAIR: [14, 2.2, 1.5, 0.0, 0.12],
	Kind.SKIN: [0, 5.0, 0.55, 0.0, 0.22],
	Kind.FUR: [14, 2.4, 1.0, 1.0, 0.1],
	Kind.BONE: [1, 2.5, 0.9, 0.0, 0.0],
}

const DEFAULT_OUTLINE_COLOR := Color(0.09, 0.07, 0.13, 1.0)
const DEFAULT_SHADOW_TINT := Color(0.44, 0.39, 0.64, 1.0)


static func create(
	color: Color,
	outline_width := 0.016,
	specular_size := 0.0,
	rim_strength := 0.22,
	emission_color := Color.BLACK,
	emission_energy := 0.0,
	distance_scale := 0.0022
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON_SHADER
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("shadow_tint", DEFAULT_SHADOW_TINT)
	mat.set_shader_parameter("specular_size", specular_size)
	mat.set_shader_parameter("rim_strength", rim_strength)
	mat.set_shader_parameter("emission_color", emission_color)
	mat.set_shader_parameter("emission_energy", emission_energy)

	if outline_width > 0.0:
		var outline := ShaderMaterial.new()
		outline.shader = OUTLINE_SHADER
		outline.set_shader_parameter("outline_color", _tinted_outline(color))
		outline.set_shader_parameter("outline_width", outline_width)
		outline.set_shader_parameter("distance_scale", distance_scale)
		mat.next_pass = outline
		Graphics.register_outline(mat, outline)

	return mat


## Call it when all other parameters are set: fur copies them.
static func dress(mat: ShaderMaterial, kind: Kind, fur_length := 0.022) -> ShaderMaterial:
	var look: Array = KINDS[kind]
	mat.set_shader_parameter("weave", look[0])
	mat.set_shader_parameter("weave_scale", look[1])
	mat.set_shader_parameter("relief", look[2])
	mat.set_shader_parameter("cloth", look[3])
	mat.set_shader_parameter("thin", look[4])
	if kind == Kind.FUR:
		mat.set_meta("fur_length", fur_length)
		Graphics.dress_fur(mat)
	return mat


static func create_metal(
	color: Color,
	outline_width := 0.014,
	distance_scale := 0.0022
) -> ShaderMaterial:
	var mat := create(color, outline_width, 0.062, 0.34, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("metal_sheen", 0.72)
	mat.set_shader_parameter("specular_strength", 1.05)
	mat.set_shader_parameter("shadow_tint", Color(0.42, 0.44, 0.68, 1.0))
	mat.set_shader_parameter("pattern_mode", 2)
	mat.set_shader_parameter("pattern_strength", 0.20)
	mat.set_shader_parameter("pattern_scale", 22.0)
	return mat


static func create_wood(
	color: Color,
	grain_color: Color,
	outline_width := 0.014,
	distance_scale := 0.0022
) -> ShaderMaterial:
	var mat := create(color, outline_width, 0.0, 0.16, Color.BLACK, 0.0, distance_scale)
	mat.set_shader_parameter("shadow_tint", Color(0.48, 0.35, 0.50, 1.0))
	mat.set_shader_parameter("pattern_mode", 1)
	mat.set_shader_parameter("pattern_strength", 0.74)
	mat.set_shader_parameter("pattern_scale", 13.0)
	mat.set_shader_parameter("pattern_color", grain_color)
	mat.set_shader_parameter("gradient_strength", 0.22)
	mat.set_shader_parameter("weave", 14)
	mat.set_shader_parameter("weave_scale", 1.7)
	mat.set_shader_parameter("relief", 0.7)
	return mat


static func create_emissive(
	color: Color,
	emission: Color,
	energy := 1.4,
	outline_width := 0.012,
	distance_scale := 0.002
) -> ShaderMaterial:
	var mat := create(color, outline_width, 0.05, 0.18, emission, energy, distance_scale)
	mat.set_shader_parameter("gradient_strength", 0.06)
	return mat


static func create_highlight(color := Color(1.0, 0.1, 0.14, 1.0)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HIGHLIGHT_SHADER
	mat.set_shader_parameter("highlight_color", color)
	mat.render_priority = 20
	return mat


static func with_detail_outline(mat: ShaderMaterial, detail_scale: float) -> ShaderMaterial:
	var outline := Graphics.outline_of(mat)
	if outline != null:
		outline.set_shader_parameter("detail_scale", detail_scale)
	return mat


static func with_gradient(
	mat: ShaderMaterial,
	strength: float,
	min_y := -0.45,
	max_y := 0.55,
	bottom_tint := Color(0.76, 0.74, 0.86, 1.0),
	top_tint := Color(1.08, 1.05, 1.00, 1.0)
) -> ShaderMaterial:
	mat.set_shader_parameter("gradient_strength", strength)
	mat.set_shader_parameter("gradient_min_y", min_y)
	mat.set_shader_parameter("gradient_max_y", max_y)
	mat.set_shader_parameter("gradient_bottom_tint", bottom_tint)
	mat.set_shader_parameter("gradient_top_tint", top_tint)
	return mat


static func with_shadow_tint(mat: ShaderMaterial, tint: Color, lift := 0.22) -> ShaderMaterial:
	mat.set_shader_parameter("shadow_tint", tint)
	mat.set_shader_parameter("shadow_lift", lift)
	return mat


static func set_flash(materials: Array[ShaderMaterial], amount: float) -> void:
	for mat in materials:
		mat.set_shader_parameter("flash_amount", amount)
		var outline := Graphics.outline_of(mat)
		if outline != null:
			outline.set_shader_parameter("flash_amount", amount)
		if Graphics.high and mat.has_meta("fur_length"):
			var hairs := mat.next_pass as ShaderMaterial
			while hairs != null:
				hairs.set_shader_parameter("flash_amount", amount)
				hairs = hairs.next_pass as ShaderMaterial


## Light over the whole body, only in high quality.
static func set_aura(materials: Array[ShaderMaterial], color: Color, amount: float) -> void:
	for mat in materials:
		var layer := mat
		while layer != null:
			layer.set_shader_parameter("aura_color", color)
			layer.set_shader_parameter("aura", amount)
			layer = layer.next_pass as ShaderMaterial


static func _tinted_outline(albedo: Color) -> Color:
	return Color(
		lerpf(DEFAULT_OUTLINE_COLOR.r, albedo.r * 0.24, 0.35),
		lerpf(DEFAULT_OUTLINE_COLOR.g, albedo.g * 0.22, 0.35),
		lerpf(DEFAULT_OUTLINE_COLOR.b, albedo.b * 0.28, 0.35),
		1.0
	)
