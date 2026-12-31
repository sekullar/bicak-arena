class_name HorrorClawTrail
extends MeshInstance3D
## Four torn streaks that claws drag through the air. Dim: in the dark they only show against a light.

const SECONDS := 0.17
const WIDTH := 0.034
## Pieces between two frames.
const ROUND := 4

var _mesh := ImmediateMesh.new()
## Per finger the latest [age, place].
var _paths: Array[Array] = [[], [], [], []]
var _looks := ShaderMaterial.new()
var _near := false


func _init() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_looks.shader = preload("res://horror/claw_trail.gdshader")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


## For the claws before the own eyes: thin and dark, near as they are.
func make_near() -> void:
	_near = true
	_looks.set_shader_parameter("near_eye", 1.0)


## Tips of the four fingers beside the thumb, in the world. `suffix` as in the names of the bones.
static func tips(skeleton: Skeleton3D, suffix: String) -> PackedVector3Array:
	var found := PackedVector3Array()
	for i in range(2, 6):
		var tip := skeleton.find_bone("finger%db%s" % [i, suffix])
		if tip < 0:
			continue
		var pose := skeleton.global_transform * skeleton.get_bone_global_pose(tip)
		found.append(pose.origin + pose.basis.y.normalized() * 0.05)
	return found


## Call every frame; without `tips` the streaks only fade.
func follow(delta: float, points := PackedVector3Array()) -> void:
	_mesh.clear_surfaces()
	var eye := get_viewport().get_camera_3d()
	for i in 4:
		var path: Array = _paths[i]
		for row: Array in path:
			row[0] += delta / SECONDS
		while not path.is_empty() and path[0][0] >= 1.0:
			path.pop_front()
		if i < points.size():
			path.append([0.0, points[i]])
		if path.size() < 2 or eye == null:
			continue
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _looks)
		var last := path.size() - 1
		var width := WIDTH * (0.45 if _near else 1.0)
		# Between two frames the claws went in a curve, not straight.
		for step in last * ROUND + 1:
			var k := mini(step / ROUND, last - 1)
			var part := float(step) / ROUND - k
			var before: Vector3 = path[maxi(k - 1, 0)][1]
			var from: Vector3 = path[k][1]
			var to: Vector3 = path[k + 1][1]
			var after: Vector3 = path[mini(k + 2, last)][1]
			var at := from.cubic_interpolate(to, before, after, part)
			var along := from.cubic_interpolate(to, before, after, minf(part + 0.1, 1.0)) - from.cubic_interpolate(to, before, after, maxf(part - 0.1, 0.0))
			var age := lerpf(path[k][0], path[k + 1][0], part)
			# Thin where it begins and where the claw is.
			var aside := along.cross(eye.global_position - at).normalized() * width * (1.0 - age * 0.6) * smoothstep(0.0, 0.12, age + 0.03)
			for side: float in [-1.0, 1.0]:
				_mesh.surface_set_color(Color(age, 0.0, 0.0))
				_mesh.surface_set_uv(Vector2((k + part) * 0.31 + i * 3.7, side * 0.5 + 0.5))
				_mesh.surface_add_vertex(at + aside * side)
		_mesh.surface_end()
