class_name Decoy
extends Node3D
## Running copy of a Foxi. Every peer moves its own along the same course.

const SPEED := 12.5
const LIFETIME := 5.0
const GRAVITY := 25.0

var id := 0
var owner_id := 0
var direction := Vector3.FORWARD
var age := 0.0
var model: CharacterModel

var _fall := 0.0


func dress(fighter: Fighter) -> void:
	model = (load(fighter.stats.model_path) as PackedScene).instantiate()
	add_child(model)
	add_child(Fighter.make_tag(fighter.player_name))


func advance(delta: float) -> void:
	age += delta
	var chest := global_position + Vector3.UP * 0.9
	var wall := _ray(chest, chest + direction * (0.7 + SPEED * delta))
	if not wall.is_empty():
		var normal := Vector3(wall.normal.x, 0.0, wall.normal.z).normalized()
		var along := direction.slide(normal)
		direction = along.normalized() if along.length() > 0.35 else direction.bounce(normal).normalized()
	elif _ray(chest + direction * 1.5, chest + direction * 1.5 + Vector3.DOWN * 6.0).is_empty():
		direction = direction.rotated(Vector3.UP, PI * 0.6)
	var next := global_position + direction * SPEED * delta
	_fall += GRAVITY * delta
	next.y -= _fall * delta
	var ground := _ray(next + Vector3.UP * 0.9, next + Vector3.DOWN * 0.15)
	if not ground.is_empty():
		next.y = ground.position.y
		_fall = 0.0
	global_position = next
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-14.0 * delta))
	if model != null:
		model.set_motion(SPEED, _fall < 2.0)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, Melee.WORLD_MASK))
