extends AbilityEffect
## Somebody who flies as lightning: crackling rings around the body and a huge bolt
## behind it that stands in the air until the flight is over. Along -Z.

## Distance between two corners of the huge bolt, and how far they stand out.
const STEP := 3.4
const SWING := 1.5
const WIDTH := 1.9
const RIM := 8

## Metres flown so far, there and back, set by the kit.
var gone := 0.0
var _mine := false
var _path := PackedVector3Array()
var _length := 0.0
## Corners of the bolt by way: arrays of [distance on the path, place], and its forks [corner, points].
var _corners: Array = [[], []]
var _forks: Array = [[], []]
var _trail_mesh := ImmediateMesh.new()
var _trail_left := 0.0
var _rim: SparkLines
var _streaks: SparkLines
var _sparks: CPUParticles3D


func _get_default_radius() -> float:
	return 2.5


func _get_fade_duration() -> float:
	return 0.55


## Call before `play`: the course, and whether the camera is on board.
func follow(path: PackedVector3Array, mine: bool) -> void:
	_path = path
	_mine = mine
	_length = FlightPath.length(path)
	for leg in 2:
		var count := maxi(roundi(_length / STEP), 2)
		for i in count + 1:
			var distance := _length * i / count
			var at := FlightPath.along(path, distance)
			var ahead := FlightPath.along(path, minf(distance + 0.5, _length)) - FlightPath.along(path, maxf(distance - 0.5, 0.0))
			var along := ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
			var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
			# Second way: the mirrored zigzag, so that both together make a braid.
			var sign_ := 1.0 if (i + leg) % 2 == 0 else -1.0
			# Slanting, so that it is a zigzag from the side as well as from above.
			var out := (side * randf_range(0.5, 0.9) + side.cross(along) * 0.8).normalized() * sign_
			if i > 0 and i < count:
				# Most of it stays above the floor.
				at += out * SWING * randf_range(0.8, 1.2) * Vector3(1.0, 1.0 if out.y > 0.0 else 0.35, 1.0) + Vector3.UP * 0.35 + along * randf_range(-0.7, 0.7)
				var tip := at + out * Vector3(1.0, 1.0 if out.y > 0.0 else 0.2, 1.0) * randf_range(2.0, 3.6) + along * randf_range(-3.0, 3.0)
				_forks[leg].append([distance, at, tip])
			_corners[leg].append([distance, at])


func _build_effect(_radius_val: float) -> void:
	_rim = SparkLines.add_to(self, 0.04)
	_streaks = SparkLines.add_to(self, 0.04)
	var trail := SparkFx.part(self, _trail_mesh, null, "Trail")
	trail.top_level = true
	trail.global_transform = Transform3D.IDENTITY
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.extra_cull_margin = 250.0
	_sparks = SparkFx.sparks(self, 60, 0.5, 5.0)
	_sparks.one_shot = false
	_sparks.explosiveness = 0.0
	_sparks.local_coords = false
	_sparks.emission_sphere_radius = 1.2


func _on_play(_duration_val: float, _radius_val: float) -> void:
	_sparks.emitting = true
	_update_effect(0.0, 0.0, 1.0)


func _on_fade_begin() -> void:
	_sparks.emitting = false


func _update_effect(delta: float, time: float, alpha: float) -> void:
	var flying := alpha >= 1.0
	_rim.visible = flying
	_streaks.visible = flying
	if flying:
		var size := _radius * smoothstep(0.0, 0.12, time)
		_rim.lines.clear()
		_streaks.lines.clear()
		if not _mine:
			for i in RIM:
				var a := TAU * i / RIM + time * 11.0
				var b := a + TAU / RIM
				_rim.lines.append([Vector3(cos(a), sin(a), 0.0) * size * 0.8, Vector3(cos(b), sin(b), 0.0) * size * 0.8, 0.12, 0.16])
				if i % 2 == 0:
					_rim.lines.append([Vector3(cos(a), sin(a), 0.0) * size * 0.25, Vector3(cos(a), sin(a), 0.0) * size * 0.8, 0.12, 0.2])
		for i in 6:
			var a := TAU * i / 6.0 + time * 4.0
			var from := Vector3(cos(a), sin(a) * 0.9, 0.0) * size
			_streaks.lines.append([from + Vector3.FORWARD * (6.0 if _mine else 0.5), from + Vector3.BACK * 3.5, 0.07 if _mine else 0.13, 0.22])
	_trail_left -= delta
	if _trail_left <= 0.0:
		_trail_left = 0.04
		_draw_trail(alpha)


func _draw_trail(strength: float) -> void:
	_trail_mesh.clear_surfaces()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or _path.is_empty() or strength <= 0.01:
		return
	var eye := camera.global_position
	# [points, width] of everything that stands so far.
	var shapes: Array = []
	for leg in 2:
		var flown := minf(gone, _length) if leg == 0 else gone - _length
		if flown <= 0.3:
			continue
		var points := PackedVector3Array()
		for corner: Array in _corners[leg]:
			if _flown_to(leg, corner[0]) < flown:
				points.append(corner[1] + _shiver(0.16))
		if leg == 1:
			points.reverse()
		var head := FlightPath.along(_path, flown if leg == 0 else _length - flown)
		if points.is_empty() or points[points.size() - 1].distance_to(head) > 0.2:
			points.append(head)
		if points.size() > 1:
			shapes.append([points, WIDTH * strength * randf_range(0.85, 1.1)])
		for fork: Array in _forks[leg]:
			if _flown_to(leg, fork[0]) < flown:
				var middle: Vector3 = fork[1].lerp(fork[2], 0.5) + _shiver(0.45)
				shapes.append([PackedVector3Array([fork[1], middle, fork[2] + _shiver(0.3)]), 0.62 * strength])
	if shapes.is_empty():
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, SparkLines.ink_material())
	for layer: Array in [[SparkLines.SHINING[0][0], 1.7]] if Graphics.high else [[SparkLines.INK, 1.45], [SparkLines.YELLOW, 1.1], [SparkLines.CORE, 0.5]]:
		_trail_mesh.surface_set_color(layer[0])
		for shape: Array in shapes:
			_ribbon(shape[0], shape[1] * layer[1], eye)
	_trail_mesh.surface_end()


## How far the flight has come on this way when it passes a place of the path.
func _flown_to(leg: int, distance: float) -> float:
	return distance if leg == 0 else _length - distance


static func _shiver(amount: float) -> Vector3:
	return Vector3(randf_range(-amount, amount), randf_range(-amount, amount), randf_range(-amount, amount))


## Ribbon that faces the eye. It gets thin next to the eye, or it would fill the picture.
func _ribbon(points: PackedVector3Array, width: float, eye: Vector3) -> void:
	var last := points.size() - 1
	var edges: Array[Vector3] = []
	for i in points.size():
		var along := points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		var near := lerpf(0.06, 1.0, smoothstep(1.0, 5.0, points[i].distance_to(eye)))
		var taper := 0.15 if i == last or i == 0 else 1.0
		edges.append(along.cross(eye - points[i]).normalized() * width * 0.5 * near * taper)
	for i in last:
		for corner: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1)]:
			_trail_mesh.surface_set_uv(Vector2(corner.y * 0.5 + 0.5, 0.0))
			_trail_mesh.surface_add_vertex(points[i + corner.x] + edges[i + corner.x] * corner.y)
