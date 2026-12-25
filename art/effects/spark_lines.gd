class_name SparkLines
extends MeshInstance3D
## Cartoon lightning: zigzag ribbons with an ink edge that jump to a new shape many times a second.

const YELLOW := Color(1.0, 0.82, 0.10)
const CORE := Color(1.0, 1.0, 0.88)
const INK := Color(0.10, 0.09, 0.22)
## Drawn from back to front: colour and share of the width.
const LAYERS := [[INK, 1.75], [YELLOW, 1.15], [CORE, 0.5]]

## The high quality has no ink but one wide ribbon, on which a shader draws glow and channel.
const SHINING := [[Color(1.0, 0.62, 0.10), 3.6]]
const BOLT: Shader = preload("res://art/high/bolt.gdshader")

## Each line is [from, to, width, jag] in local space.
var lines: Array = []
var amount := 1.0
var pace := 0.05
var _left := 0.0
var _drawing := ImmediateMesh.new()


static func layers() -> Array:
	return SHINING if Graphics.high else LAYERS


static func ink_material() -> Material:
	if Graphics.high:
		return EffectCache.material("high_bolt", func() -> Material:
			var shining := ShaderMaterial.new()
			shining.shader = BOLT
			return shining)
	return EffectCache.material("spark_lines", func() -> Material:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		return mat)


static func add_to(parent: Node3D, line_pace := 0.05) -> SparkLines:
	var node := SparkLines.new()
	node.name = "SparkLines"
	node.pace = line_pace
	node.mesh = node._drawing
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = pace
		redraw()


func redraw() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := to_local(camera.global_position) if camera != null else Vector3(0.0, 0.0, 5.0)
	draw(_drawing, lines, eye, amount)


## Replaces the content of `target` by the lines, seen from `eye`.
static func draw(target: ImmediateMesh, bolts: Array, eye: Vector3, strength: float) -> void:
	target.clear_surfaces()
	var shapes: Array = []
	for bolt: Array in bolts:
		var from: Vector3 = bolt[0]
		var to: Vector3 = bolt[1]
		if bolt[2] * strength > 0.0005 and from.distance_to(to) > 0.01:
			shapes.append([_zigzag(from, to, bolt[3]), bolt[2] * strength])
	if shapes.is_empty():
		return
	target.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ink_material())
	for layer: Array in layers():
		target.surface_set_color(layer[0])
		for shape: Array in shapes:
			_ribbon(target, shape[0], shape[1] * layer[1], eye)
	target.surface_end()


static func _zigzag(from: Vector3, to: Vector3, jag: float) -> PackedVector3Array:
	var steps := clampi(roundi(from.distance_to(to) / maxf(jag * 1.5, 0.01)), 3, 14)
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var points := PackedVector3Array([from])
	for i in range(1, steps):
		var turn := randf() * TAU
		# Alternating sides keep it a clear zigzag from every direction.
		var off := side.rotated(along, turn * 0.25) * (1.0 if i % 2 == 0 else -1.0) * randf_range(0.45, 1.0)
		points.append(from.lerp(to, (i + randf_range(-0.25, 0.25)) / steps) + off * jag)
	points.append(to)
	return points


static func _ribbon(target: ImmediateMesh, points: PackedVector3Array, width: float, eye: Vector3) -> void:
	var last := points.size() - 1
	var edges: Array[Vector3] = []
	for i in points.size():
		var along := points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		var side := along.cross(eye - points[i]).normalized()
		edges.append(side * width * 0.5 * (0.25 if i == last else 1.0 - 0.45 * i / last))
	for i in last:
		for corner: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1)]:
			target.surface_set_uv(Vector2(corner.y * 0.5 + 0.5, 0.0))
			target.surface_add_vertex(points[i + corner.x] + edges[i + corner.x] * corner.y)
