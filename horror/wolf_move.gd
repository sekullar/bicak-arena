class_name HorrorWolfMove
extends RefCounted
## The wolf on walls and ceiling. `cling` is the normal of the surface it holds on to: zero on the
## floor, a sideways direction on a wall, down on the ceiling.

## Bits of the flags that carry the surface to the others.
const CLING := 8
const DIRECTION_SHIFT := 4
const CEILING := 64
const WALLS: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]

## The wolf's body is low, so that there is wall left to climb.
const HEIGHT := 1.1
const RADIUS := 0.38
const GAP := 0.4


static func flags_of(cling: Vector3) -> int:
	if cling == Vector3.ZERO:
		return 0
	if cling == Vector3.DOWN:
		return CEILING
	return CLING | (maxi(WALLS.find(cling), 0) << DIRECTION_SHIFT)


static func cling_of(flags: int) -> Vector3:
	if flags & CEILING != 0:
		return Vector3.DOWN
	if flags & CLING != 0:
		return WALLS[(flags >> DIRECTION_SHIFT) & 3]
	return Vector3.ZERO


## Where the feet are seen, for a body standing at `at`.
static func feet(at: Vector3, cling: Vector3) -> Vector3:
	if cling == Vector3.DOWN:
		return Vector3(at.x, HorrorMap.HEIGHT - 0.03, at.z)
	if cling != Vector3.ZERO:
		return at + Vector3.UP * HEIGHT / 2 - cling * (GAP - 0.02)
	return at


## A wall within reach, the one most nearly in front. Its normal, or zero.
static func find_wall(body: PhysicsBody3D, yaw: float, reach := 1.3) -> Vector3:
	var ahead := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var best := Vector3.ZERO
	var score := -2.0
	for normal in WALLS:
		var from := body.global_position + Vector3.UP * HEIGHT / 2
		if not _ray(body, from, from - normal * reach).is_empty() and -normal.dot(ahead) > score:
			score = -normal.dot(ahead)
			best = normal
	return best


## One step on a wall or the ceiling. `move` is the stick: x sideways, y forward, both as seen by eyes
## that look along `eyes` and have the surface under them. Returns the new cling.
static func step(body: CharacterBody3D, cling: Vector3, move: Vector2, eyes: Vector3, speed: float,
		delta: float) -> Vector3:
	var ahead := eyes - cling * eyes.dot(cling)
	# Staring straight into the surface or off it: forward is up the wall.
	if ahead.length() < 0.1:
		ahead = Vector3.UP - cling * cling.y
	ahead = ahead.normalized()
	var want := ahead * move.y + ahead.cross(cling) * move.x
	var velocity := want.normalized() * speed if want.length() > 0.05 else Vector3.ZERO
	var hit := body.move_and_collide(velocity * delta)
	if hit != null:
		var normal := hit.get_normal()
		# An inner corner: carry on along the next wall.
		# On the ceiling a wall only stops it; taking to it would climb straight back up.
		if cling != Vector3.DOWN and absf(normal.y) < 0.3 and normal.dot(cling) < 0.5:
			cling = _nearest(normal)
	var top := HorrorMap.HEIGHT - HEIGHT - 0.02
	if cling == Vector3.DOWN:
		body.global_position.y = top
		return cling
	var from := body.global_position + Vector3.UP * HEIGHT / 2
	var wall := _ray(body, from, from - cling * 1.1)
	if wall.is_empty():
		return Vector3.ZERO
	var off: float = (from - (wall.position as Vector3)).dot(cling)
	body.global_position += cling * (GAP - off)
	if body.global_position.y >= top:
		body.global_position.y = top
		if velocity.y > speed * 0.35:
			return Vector3.DOWN
	elif body.global_position.y <= 0.02 and velocity.y < -speed * 0.35:
		return Vector3.ZERO
	body.global_position.y = maxf(body.global_position.y, 0.02)
	return cling


static func _nearest(normal: Vector3) -> Vector3:
	var best := WALLS[0]
	for wall in WALLS:
		if wall.dot(normal) > best.dot(normal):
			best = wall
	return best


static func _ray(body: PhysicsBody3D, from: Vector3, to: Vector3) -> Dictionary:
	return body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
