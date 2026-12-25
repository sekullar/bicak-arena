class_name ThrowPreview
extends Node3D
## Hologram for the thrower only: the exact flight path and where the rock lands.

const STEPS := 60
const STEP_SECONDS := 1.0 / 45.0
const CLEAR := Color(0.35, 0.95, 1.0)
const HIT := Color(1.0, 0.25, 0.15)

const PATH_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec4 color : source_color;
void fragment() {
	float dash = step(0.38, fract(UV.x * 1.1 - TIME * 3.0));
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(UV.y * 2.0 - 1.0));
	ALBEDO = mix(color.rgb, vec3(1.0), edge * 0.35);
	ALPHA = (0.45 + 0.55 * dash) * (0.5 + 0.5 * edge) * smoothstep(0.5, 2.5, UV.x);
}
"""
const MARK_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec4 color : source_color;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) + TIME * 1.6;
	float outer = (1.0 - smoothstep(0.04, 0.08, abs(r - 0.88))) * step(0.25, fract(turn / TAU * 8.0));
	float inner = 1.0 - smoothstep(0.03, 0.06, abs(r - 0.25 - 0.55 * fract(1.0 - TIME * 1.2)));
	float core = 1.0 - smoothstep(0.08, 0.14, r);
	ALBEDO = color.rgb;
	ALPHA = clamp(outer + inner * 0.6 + core + 0.16 * step(r, 0.88), 0.0, 0.95);
}
"""

var _path := ImmediateMesh.new()
var _path_material := ShaderMaterial.new()
var _mark := MeshInstance3D.new()
var _mark_material := ShaderMaterial.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_path_material.shader = Shader.new()
	_path_material.shader.code = PATH_SHADER
	_mark_material.shader = Shader.new()
	_mark_material.shader.code = MARK_SHADER
	var line := MeshInstance3D.new()
	line.mesh = _path
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 2.6
	_mark.mesh = quad
	_mark.material_override = _mark_material
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	hide()


## Follows the flight from `origin` to `target`. `bodies` are the feet of possible victims.
func display(origin: Vector3, target: Vector3, bodies: Array[Vector3], eye: Vector3) -> void:
	show()
	var space := get_world_3d().direct_space_state
	var points: Array[Vector3] = [origin]
	var velocity := Boulder.launch_velocity(origin, target)
	var at := origin
	var normal := Vector3.UP
	var landed := false
	var victim := false
	for i in STEPS:
		velocity.y -= Boulder.GRAVITY * STEP_SECONDS
		var next := at + velocity * STEP_SECONDS
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, Melee.WORLD_MASK))
		if not hit.is_empty():
			next = hit.position
			normal = hit.normal
			landed = true
		for feet in bodies:
			var low := feet + Vector3.UP * 0.4
			var near := Geometry3D.get_closest_points_between_segments(at, next, low, low + Vector3.UP)
			if near[0].distance_to(near[1]) < Boulder.RADIUS + Melee.BODY_RADIUS:
				next = near[0]
				normal = (eye - next).normalized()
				victim = true
				landed = true
				break
		points.append(next)
		at = next
		if landed:
			break
	_present(points, landed, normal, victim, eye)


## Straight course, for a hook.
func display_line(origin: Vector3, end: Vector3, normal: Vector3, landed: bool, victim: bool, eye: Vector3) -> void:
	show()
	var points: Array[Vector3] = []
	for i in 9:
		points.append(origin.lerp(end, i / 8.0))
	_present(points, landed, normal, victim, eye)


func _present(points: Array[Vector3], landed: bool, normal: Vector3, victim: bool, eye: Vector3) -> void:
	var at := points[-1]
	var color := HIT if victim else CLEAR
	_path_material.set_shader_parameter("color", color)
	_mark_material.set_shader_parameter("color", color)
	_draw_path(points, eye)
	_mark.visible = landed
	if landed:
		var side := normal.cross(Vector3.FORWARD if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
		var large := clampf(at.distance_to(eye) / 14.0, 1.0, 3.0)
		_mark.global_transform = Transform3D(Basis(side, normal, side.cross(normal)).scaled(Vector3.ONE * large),
				at + normal * 0.06)


func _draw_path(points: Array[Vector3], eye: Vector3) -> void:
	_path.clear_surfaces()
	_path.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _path_material)
	var length := 0.0
	for i in points.size():
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := along.cross(eye - points[i]).normalized()
		# Keep the ribbon readable far away.
		var width := 0.07 + points[i].distance_to(eye) * 0.012
		if i > 0:
			length += points[i].distance_to(points[i - 1])
		for edge: float in [0.0, 1.0]:
			_path.surface_set_uv(Vector2(length, edge))
			_path.surface_add_vertex(points[i] + side * width * (edge * 2.0 - 1.0))
	_path.surface_end()
