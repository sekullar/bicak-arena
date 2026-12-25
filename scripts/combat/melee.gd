class_name Melee
## Geometry of a knife or axe swing. No state, used by the host only.

const BODY_RADIUS := 0.4
const BODY_HEIGHTS: Array[float] = [0.3, 0.9, 1.5]
const WORLD_MASK := 1


static func aim_direction(yaw: float, pitch: float) -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Vector3.FORWARD


## Distance to the body part that is hit, or INF for a miss.
static func hit_distance(eye: Vector3, aim: Vector3, feet: Vector3, weapon: WeaponStats,
		heavy := false) -> float:
	var best := INF
	for height in BODY_HEIGHTS:
		var offset := feet + Vector3.UP * height - eye
		var distance := maxf(offset.length() - BODY_RADIUS, 0.0)
		if distance > weapon.reach_of(heavy) or distance >= best:
			continue
		# Touching bodies count as long as the target is not behind.
		var limit := 90.0 if distance < 0.4 else weapon.half_arc_of(heavy)
		if aim.angle_to(offset) <= deg_to_rad(limit):
			best = distance
	return best


static func is_blocked(space: PhysicsDirectSpaceState3D, eye: Vector3, feet: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(eye, feet + Vector3.UP * 0.9, WORLD_MASK)
	return not space.intersect_ray(query).is_empty()
