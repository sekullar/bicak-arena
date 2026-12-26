class_name AbilityKit
extends Node
## Abilities of one character that live outside Abilities. The hooks are called
## by Abilities at the same points as for the built-in characters.

var abilities: Abilities

var match_: Match:
	get:
		return abilities.match_
var local: LocalPlayer:
	get:
		return abilities.local


## Owner: false refuses the ability before anything happens.
func can_use(_me: Fighter, _action: int) -> bool:
	return true


## Owner: another ability on the same key, depending on the situation.
func replace(_me: Fighter, action: int) -> int:
	return action


## Owner: immediate part.
func begin(_me: Fighter, _action: int, _hold: bool) -> void:
	pass


## Owner: second half of an ability queued with Abilities.queue.
func finish(_me: Fighter, _action: int) -> void:
	pass


## Host: false refuses before the cost is paid.
func validate(_fighter: Fighter, _action: int, _at: Vector3, _yaw: float, _pitch: float) -> bool:
	return true


## Host: starts the ability for everyone.
func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, _pitch: float) -> void:
	abilities._perform.rpc(fighter.id, action, at, Melee.aim_direction(yaw, 0.0), Vector3.ZERO)


## Every peer: visible part.
func perform(_fighter: Fighter, _action: int, _origin: Vector3, _direction: Vector3, _target: Vector3) -> void:
	pass


func modify(_fighter: Fighter) -> void:
	pass


func tick(_delta: float) -> void:
	pass


func host_tick(_delta: float) -> void:
	pass


func clear() -> void:
	pass


## The fighter goes on as another character.
func forget(_fighter: Fighter) -> void:
	pass


func _is_mine(fighter: Fighter) -> bool:
	return fighter == match_.local_fighter()


## Mine, and seen in first person: effects then keep out of the picture.
func _through_eyes(fighter: Fighter) -> bool:
	return match_.through_eyes(fighter)


func _sender() -> Fighter:
	if not match_.active or not multiplayer.is_server():
		return null
	var id := multiplayer.get_remote_sender_id()
	return match_.fighters.get(1 if id == 0 else id)


func _others(than: Fighter) -> Array[Fighter]:
	var list: Array[Fighter] = []
	for fighter: Fighter in match_.fighters.values():
		if fighter != than and fighter.alive:
			list.append(fighter)
	return list


func _sees(from: Vector3, victim: Vector3) -> bool:
	return not Melee.is_blocked(match_.get_world_3d().direct_space_state, from, victim)
