class_name BotBrain
extends RefCounted
## Simple opponent for practice: chases the nearest fighter, hops and swings
## with a human-like delay.

const TURN_SPEED := 2.8
## Time a target must stay in reach before the bot reacts to it.
const REACTION_SECONDS := 0.3

var wants_attack := false
var wants_heavy := false
## Copies of a Foxi that a bot takes for real.
var decoys: Array[Decoy] = []

var _yaw := 0.0
var _swing_wait := 0.6
var _in_reach_for := 0.0
var _jump_wait := 1.0
var _strafe := 1.0
var _strafe_wait := 0.0


func think(me: Fighter, fighters: Array, delta: float) -> PlayerCommand:
	var cmd := PlayerCommand.new()
	wants_attack = false
	var target := _nearest(me, fighters)
	_swing_wait -= delta
	_jump_wait -= delta
	_strafe_wait -= delta
	if _strafe_wait <= 0.0:
		_strafe = [-1.0, 0.0, 1.0].pick_random()
		_strafe_wait = randf_range(0.4, 1.2)
	var goal := target.global_position if target != null else Vector3.ZERO
	var nearest := me.global_position.distance_to(goal) if target != null else INF
	for decoy in decoys:
		var gap := me.global_position.distance_to(decoy.global_position)
		if decoy.owner_id != me.id and gap < nearest:
			nearest = gap
			goal = decoy.global_position
	if nearest == INF:
		cmd.yaw = _yaw
		return cmd

	var offset := goal - me.global_position
	var distance := Vector2(offset.x, offset.z).length()
	_yaw = rotate_toward(_yaw, atan2(-offset.x, -offset.z), TURN_SPEED * delta)
	cmd.yaw = _yaw
	cmd.pitch = clampf(atan2(offset.y, maxf(distance, 0.5)), -1.2, 1.2)
	var reach := me.stats.weapon.reach
	cmd.move = Vector2(_strafe * 0.6, 1.0 if distance > reach * 0.6 else -0.3)
	cmd.sprint = distance > 14.0

	var stuck := me.is_on_wall() or (distance < 6.0 and offset.y > 1.5)
	if _jump_wait <= 0.0 or (stuck and _jump_wait < 0.8):
		cmd.jump_pressed = true
		_jump_wait = randf_range(1.2, 3.0)
	var in_reach := distance < reach * 0.9 and absf(offset.y) < 2.0
	_in_reach_for = _in_reach_for + delta if in_reach else 0.0
	if _in_reach_for >= REACTION_SECONDS and _swing_wait <= 0.0:
		wants_attack = true
		wants_heavy = randf() < 0.2
		_swing_wait = me.stats.weapon.cooldown(wants_heavy) + randf_range(0.6, 1.4)
	return cmd


func _nearest(me: Fighter, fighters: Array) -> Fighter:
	var best: Fighter = null
	for other: Fighter in fighters:
		if other == me or not other.alive or (other.has_status(&"vanished")
				and me.global_position.distance_to(other.global_position) > FoxiKit.VANISH_NOTICE):
			continue
		if best == null or me.global_position.distance_squared_to(other.global_position) \
				< me.global_position.distance_squared_to(best.global_position):
			best = other
	return best
