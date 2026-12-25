class_name Whirlwind
extends Node3D
## A travelling tornado. Every peer moves its own copy along the same course;
## each peer drags the bodies it simulates and the host deals the damage.

const TICK_SECONDS := 0.5

var owner_id := 0
var big := false
var direction := Vector3.FORWARD
var speed := 9.0
var lifetime := 3.5
var travel := 30.0
var radius := 2.2
var pull_radius := 4.5
var damage_per_tick := 5
var max_damage := 30

var age := 0.0
## Host only: damage dealt so far and time of the last contact per fighter.
var dealt: Dictionary[int, int] = {}
var touched: Dictionary[int, float] = {}

var _origin := Vector3.ZERO
var _effect: Node3D
var _tick_left := 0.2


func start(origin: Vector3) -> void:
	_origin = origin
	global_position = origin


## Shows the funnel and the air and dust it sucks in from around.
func dress(effect: Node3D, visual_radius: float) -> void:
	_effect = effect
	add_child(effect)
	effect.play(lifetime, visual_radius)
	_add_suction(EffectCache.get_particle_streak_mesh(), 1.6, Color(0.75, 1.0, 0.98, 0.85), 40 if big else 26)
	_add_suction(EffectCache.get_particle_puff_mesh(), 0.15, Color(0.93, 0.88, 0.76, 0.7), 40 if big else 22)


func _add_suction(mesh: Mesh, height: float, color: Color, amount: int) -> void:
	var air := CPUParticles3D.new()
	air.mesh = mesh
	air.amount = amount
	air.lifetime = 0.6
	air.local_coords = true
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	air.emission_ring_axis = Vector3.UP
	air.emission_ring_radius = pull_radius * 1.1
	air.emission_ring_inner_radius = pull_radius * 0.8
	air.emission_ring_height = height
	air.position.y = height * 0.5 + 0.1
	air.gravity = Vector3.UP * 2.0
	air.spread = 0.0
	air.initial_velocity_min = 0.0
	air.initial_velocity_max = 0.1
	air.radial_accel_min = -pull_radius * 5.0
	air.radial_accel_max = -pull_radius * 3.5
	air.tangential_accel_min = pull_radius * 3.0
	air.tangential_accel_max = pull_radius * 4.5
	air.particle_flag_align_y = true
	air.scale_amount_min = 0.7
	air.scale_amount_max = 1.5 if big else 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.35, color)
	air.color_ramp = fade
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


## Moves on; returns true when damage is due on this tick.
func advance(delta: float) -> bool:
	age += delta
	var spot := _origin + direction * minf(speed * age, travel)
	spot.y = global_position.y
	var query := PhysicsRayQueryParameters3D.create(
			spot + Vector3.UP * 2.5, spot + Vector3.DOWN * 12.0, Melee.WORLD_MASK)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not floor_hit.is_empty():
		spot.y = move_toward(spot.y, floor_hit.position.y, 14.0 * delta)
	global_position = spot
	if _effect != null:
		# Lean into the run and snake from side to side.
		var side := direction.cross(Vector3.UP)
		_effect.position = side * sin(age * 4.0) * (0.6 if big else 0.35)
		var lean := 0.16 if speed * age < travel else 0.0
		_effect.rotation = Basis(side, -lean).get_euler()
	_tick_left -= delta
	if _tick_left > 0.0:
		return false
	_tick_left += TICK_SECONDS
	return true


func is_finished() -> bool:
	return age >= lifetime


func distance_to(point: Vector3) -> float:
	var offset := point - global_position
	if offset.y < -3.0 or offset.y > (14.0 if big else 4.0):
		return INF
	return Vector2(offset.x, offset.z).length()


## Applies the pull of this tornado to a body for the current tick.
func drag(fighter: Fighter) -> void:
	var distance := distance_to(fighter.global_position)
	if distance > pull_radius:
		return
	var inward := global_position - fighter.global_position
	inward.y = 0.0
	inward = inward.normalized() if distance > 0.05 else Vector3.ZERO
	var around := inward.cross(Vector3.UP)
	var travelling := direction * speed if speed * age < travel else Vector3.ZERO
	if big:
		# Caught fighters circle the core off the ground.
		fighter.drag_velocity = travelling + around * 11.0 + inward * (distance - 3.0) * 4.0
		fighter.drag_velocity.y = clampf((global_position.y + 2.6 - fighter.global_position.y) * 3.0, -5.0, 5.0)
		fighter.drag_lifts = true
		fighter.drag_rate = 6.0
		fighter.gravity_scale = 0.0
		fighter.control_scale = 0.15
	else:
		fighter.drag_velocity = travelling + inward * minf(distance * 4.0, 9.0) + around * 3.0
		fighter.drag_rate = 5.0
		fighter.control_scale = minf(fighter.control_scale, 0.5)
