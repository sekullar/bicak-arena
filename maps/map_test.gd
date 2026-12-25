extends Node3D
## Headless validation of every map in MapList.MAPS:
## checks 12 spawn points, solid floor within 0.3 m below each spawn,
## free player capsule (radius 0.4, height 1.8), and >= 4 m pairwise spacing.
## Exit code equals the number of failures.

const EXPECTED_SPAWNS := 12
const MAX_FLOOR_DROP := 0.3
const MIN_SPAWN_SPACING := 4.0
const CAPSULE_RADIUS := 0.4
const CAPSULE_HEIGHT := 1.8

var _failures := 0


func _ready() -> void:
	for idx in MapList.MAPS.size():
		var entry: Dictionary = MapList.MAPS[idx]
		await _test_map(entry)
	print("MAP TEST RESULT: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _test_map(entry: Dictionary) -> void:
	var map_name: String = entry["name"]
	var scene_path: String = entry["scene"]
	print("--- Testing map: %s (%s) ---" % [map_name, scene_path])

	var packed := load(scene_path) as PackedScene
	if packed == null:
		_fail("%s: failed to load scene" % map_name)
		return
	var map := packed.instantiate() as ArenaMap
	if map == null:
		_fail("%s: scene root is not ArenaMap" % map_name)
		return

	add_child(map)
	await _wait_physics(3)

	var spawns := map.spawn_points
	if spawns.size() != EXPECTED_SPAWNS:
		_fail("%s: expected %d spawns, got %d" % [map_name, EXPECTED_SPAWNS, spawns.size()])
	else:
		_pass("%s: has %d spawns" % [map_name, spawns.size()])

	var space := get_world_3d().direct_space_state
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = CAPSULE_RADIUS
	cap_shape.height = CAPSULE_HEIGHT

	var floor_ok := 0
	var capsule_ok := 0
	for i in spawns.size():
		var p := spawns[i]
		# Raycast from slightly above feet to 0.35 m below feet on layer 1.
		var ray := PhysicsRayQueryParameters3D.create(
			p + Vector3(0.0, 0.25, 0.0),
			p + Vector3(0.0, -(MAX_FLOOR_DROP + 0.05), 0.0),
			1
		)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			_fail("%s: spawn %d at %s has no floor within %.2f m below" % [map_name, i, str(p), MAX_FLOOR_DROP])
		else:
			var drop := p.y - (hit["position"] as Vector3).y
			if drop < -0.02 or drop > MAX_FLOOR_DROP + 0.001:
				_fail("%s: spawn %d at %s floor drop %.3f m out of [0, %.2f]" % [map_name, i, str(p), drop, MAX_FLOOR_DROP])
			else:
				floor_ok += 1

		# Check free player capsule at spawn + (0, 0.9, 0) on layer 1.
		var shape_query := PhysicsShapeQueryParameters3D.new()
		shape_query.shape = cap_shape
		shape_query.collision_mask = 1
		shape_query.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, CAPSULE_HEIGHT * 0.5, 0.0))
		var hits := space.intersect_shape(shape_query, 4)
		if not hits.is_empty():
			_fail("%s: spawn %d at %s capsule overlaps %d collider(s)" % [map_name, i, str(p), hits.size()])
		else:
			capsule_ok += 1

	if floor_ok == spawns.size():
		_pass("%s: all %d spawns have solid floor within %.2f m" % [map_name, floor_ok, MAX_FLOOR_DROP])
	if capsule_ok == spawns.size():
		_pass("%s: all %d spawns have free player capsule" % [map_name, capsule_ok])

	# Pairwise spacing check (>= 4.0 m).
	var min_dist := INF
	var too_close := 0
	for i in spawns.size():
		for j in range(i + 1, spawns.size()):
			var d := spawns[i].distance_to(spawns[j])
			if d < min_dist:
				min_dist = d
			if d < MIN_SPAWN_SPACING:
				_fail("%s: spawns %d and %d too close (%.2f m < %.2f m)" % [map_name, i, j, d, MIN_SPAWN_SPACING])
				too_close += 1
	if too_close == 0 and spawns.size() >= 2:
		_pass("%s: all spawn pairs >= %.1f m apart (min %.2f m)" % [map_name, MIN_SPAWN_SPACING, min_dist])

	remove_child(map)
	map.queue_free()
	await _wait_physics(2)


func _wait_physics(ticks: int) -> void:
	for _i in ticks:
		await get_tree().physics_frame


func _pass(msg: String) -> void:
	print("PASS  %s" % msg)


func _fail(msg: String) -> void:
	print("FAIL  %s" % msg)
	_failures += 1
