class_name FlightPath
extends RefCounted
## Distances along a course made of straight pieces.


static func length(path: PackedVector3Array) -> float:
	var sum := 0.0
	for i in path.size() - 1:
		sum += path[i].distance_to(path[i + 1])
	return sum


## Place after this many metres; the end when the course is shorter.
static func along(path: PackedVector3Array, distance: float) -> Vector3:
	for i in path.size() - 1:
		var step := path[i].distance_to(path[i + 1])
		if distance < step:
			return path[i].lerp(path[i + 1], distance / step)
		distance -= step
	return path[path.size() - 1]
