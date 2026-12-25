class_name ShadeFigure
extends Node3D
## A living shadow in the shape of a character.

const SHADER: Shader = preload("res://art/toon/shade.gdshader")

static var _material: ShaderMaterial

var model: CharacterModel


static func create(parent: Node, model_path: String) -> ShadeFigure:
	var figure := ShadeFigure.new()
	parent.add_child(figure)
	figure.model = (load(model_path) as PackedScene).instantiate()
	figure.add_child(figure.model)
	figure.model.set_shaded(true)
	return figure


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Looks along `way`.
func face(way: Vector3) -> void:
	if Vector2(way.x, way.z).length() > 0.05:
		rotation.y = atan2(-way.x, -way.z)
