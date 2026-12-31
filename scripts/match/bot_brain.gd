class_name BotBrain
extends RefCounted
## Opponent for practice and for filling up a game. Goes to somebody, strikes a series of blows at the true cooldown,
## steps back and comes again, and answers a miss. The level only changes how well it plays: health, damage and
## cooldowns are those of people.

enum Level { EASY, NORMAL, HARD, MASTER }
enum State { APPROACH, FIGHT, BACK_OFF, PUNISH }

const LEVEL_NAMES: Array[String] = ["Kolay", "Orta", "Zor", "Usta"]
## Everything below by level. Time a target must stay in reach before the bot strikes.
const REACTION: Array[float] = [0.36, 0.32, 0.27, 0.2]
const TURN_SPEED: Array[float] = [3.5, 5.0, 7.0, 10.0]
const AIM_ERROR: Array[float] = [12.0, 8.0, 5.0, 3.0]
const SERIES: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 5)]
const PAUSE: Array[Vector2] = [Vector2(0.85, 1.45), Vector2(0.8, 1.4), Vector2(0.55, 0.95), Vector2(0.3, 0.6)]
const ANSWERS_MISS: Array[float] = [0.0, 0.3, 0.5, 0.75]
const ABILITY_WAIT: Array[float] = [1.6, 1.0, 0.7, 0.5]
## So many go for the same person at a time, the others wait around them.
const ATTACKERS: Array[int] = [1, 2, 3, 99]
## How often a blow that is coming is parried.
const PARRIES: Array[float] = [0.0, 0.15, 0.27, 0.42]
const SPRINT_BEYOND: Array[float] = [14.0, 6.0, 5.0, 4.0]

const LOOK_SECONDS := 0.25
## Blows that follow each other so quickly have a rhythm. Other ones have to be seen first.
const RHYTHM_SECONDS := 1.2
## A target that moves away faster than this is run after.
const FLEES := 2.0
## A raised guard is held for so long before the own blow ends it.
const GUARD_HELD := 1.5
const PUNISH_SECONDS := 0.8
## Somebody weak or who has just struck the bot counts as nearer.
const WEAK_COUNTS := 0.4
const ANGER := 0.6
const ANGER_SECONDS := 3.0
const LOYALTY := 0.8
const CROWDED := 2.5
const WAIT_DISTANCE := 7.0
const LITTLE_HEALTH := 0.3

var level := Level.NORMAL
var state := State.APPROACH
var target: Fighter
var wants_attack := false
var wants_heavy := false
var wants_parry := false
## Copies of a Foxi that a bot takes for real.
var decoys: Array[Decoy] = []
## Time of the match.
var clock := 0.0

var _yaw := 0.0
var _look_wait := 0.0
var _must_wait := false
var _in_reach_for := 0.0
var _series_left := 0
var _swing_wait := 0.0
var _pause_left := 0.0
var _heavy_next := false
var _error := 0.0
var _error_wait := 0.0
var _jump_wait := 1.0
var _strafe := 1.0
var _strafe_wait := 0.0
var _slides := false
var _stuck_for := 0.0
var _detour_left := 0.0
var _detour := 1.0
## What the target was doing a tick ago, to notice a miss.
var _was_striking := false
var _was_open := false
var _health_then := 0
var _answer_in := -1.0
var _punish_left := 0.0
var _parry_in := -1.0
## When the target began its last blow.
var _struck_at := -INF
## Rule of the match, set every tick.
var parry_on := true


func think(me: Fighter, fighters: Array, delta: float) -> PlayerCommand:
	var cmd := PlayerCommand.new()
	wants_attack = false
	wants_parry = false
	_pass_time(delta)
	_choose_target(me, fighters)
	var goal := target.global_position if target != null else Vector3.ZERO
	var nearest := me.global_position.distance_to(goal) if target != null else INF
	var fooled := false
	for decoy in decoys:
		var gap := me.global_position.distance_to(decoy.global_position)
		if decoy.owner_id != me.id and gap < nearest:
			nearest = gap
			goal = decoy.global_position
			fooled = true
	if nearest == INF:
		cmd.yaw = _yaw
		return cmd
	if not fooled:
		_watch(me, delta)

	var offset := goal - me.global_position
	var distance := Vector2(offset.x, offset.z).length()
	var straight := atan2(-offset.x, -offset.z)
	_yaw = rotate_toward(_yaw, straight + _error, TURN_SPEED[level] * delta)
	cmd.yaw = _yaw
	cmd.pitch = clampf(atan2(offset.y, maxf(distance, 0.5)), -1.2, 1.2)

	var weapon := me.stats.weapon
	var reach := weapon.reach_of(_heavy_next) * 0.9
	var in_reach := distance < reach and absf(offset.y) < 2.0
	_in_reach_for = _in_reach_for + delta if in_reach else 0.0
	_choose_state(distance, weapon.reach)
	_move(cmd, me, offset, distance, delta)

	if _parry_in >= 0.0:
		_parry_in -= delta
		wants_parry = _parry_in < 0.0
		return cmd
	if _must_wait and not fooled or _swing_wait > 0.0 or state == State.BACK_OFF or not in_reach \
			or me.is_disabled() or me.hands_busy() or me.statuses.get(&"guard", 0.0) > HanzKit.GUARD_SECONDS - GUARD_HELD:
		return cmd
	var aimed := absf(angle_difference(_yaw, straight)) < deg_to_rad(weapon.half_arc_of(_heavy_next)) * 0.8
	if not aimed:
		# A narrow blow needs a steady hand; not forever.
		if _in_reach_for > 0.8:
			_heavy_next = false
		return cmd
	if state == State.PUNISH or _in_reach_for >= REACTION[level]:
		_strike(me)
	return cmd


func _pass_time(delta: float) -> void:
	_look_wait -= delta
	_swing_wait -= delta
	_pause_left -= delta
	_punish_left -= delta
	_jump_wait -= delta
	_strafe_wait -= delta
	_detour_left -= delta
	_error_wait -= delta
	if _strafe_wait <= 0.0:
		_strafe = [-1.0, 0.0, 1.0].pick_random() if level < Level.HARD else [-1.0, 1.0].pick_random()
		_strafe_wait = randf_range(0.4, 1.2)
	if _error_wait <= 0.0:
		_error = deg_to_rad(AIM_ERROR[level]) * randf_range(-1.0, 1.0)
		_error_wait = randf_range(0.3, 0.7)


func _strike(me: Fighter) -> void:
	var weapon := me.stats.weapon
	wants_attack = true
	wants_heavy = _heavy_next
	_swing_wait = weapon.cooldown(wants_heavy)
	if _series_left <= 0:
		_series_left = randi_range(SERIES[level].x, SERIES[level].y)
	_series_left -= 1
	if _series_left == 0:
		_pause_left = _swing_wait + randf_range(PAUSE[level].x, PAUSE[level].y)
		if level > Level.EASY and me.health < me.stats.max_health * LITTLE_HEALTH:
			_pause_left += 0.5
		_punish_left = 0.0
	_heavy_next = randf() < 0.2


func _choose_state(distance: float, reach: float) -> void:
	if _punish_left > 0.0:
		state = State.PUNISH
	elif _pause_left > 0.0:
		state = State.BACK_OFF
	elif distance > reach * 1.2:
		if state != State.APPROACH:
			_slides = level >= Level.HARD and randf() < 0.4
		state = State.APPROACH
	else:
		state = State.FIGHT


## Notices when the blow of the target went past, or when the target cannot defend itself.
func _watch(me: Fighter, delta: float) -> void:
	if target == null:
		return
	var striking := target.strike_at >= 0.0
	var open := target.is_disabled() or target.has_status(&"open")
	if striking and not _was_striking:
		var left := target.strike_at - clock
		var foreseen := left >= REACTION[level] or clock - _struck_at < RHYTHM_SECONDS
		_struck_at = clock
		if foreseen and _may_parry(me) and randf() < PARRIES[level]:
			# The blow lands in the middle of the window.
			_parry_in = maxf(left - Parry.WINDOW * 0.5, 0.0)
	if _was_striking and not striking and me.health >= _health_then or open and not _was_open:
		if _answer_in < 0.0 and _punish_left <= 0.0 and randf() < ANSWERS_MISS[level]:
			_answer_in = REACTION[level]
	if not striking:
		_health_then = me.health
	_was_striking = striking
	_was_open = open
	if _answer_in >= 0.0:
		_answer_in -= delta
		if _answer_in < 0.0:
			_punish_left = PUNISH_SECONDS
			_pause_left = 0.0
			_series_left = maxi(_series_left, 2)
			_heavy_next = randf() < 0.35


## The target strikes at the bot, from where the bot can see it.
func _may_parry(me: Fighter) -> bool:
	var way := (me.global_position - target.global_position) * Vector3(1.0, 0.0, 1.0)
	var weapon := target.stats.weapon
	return parry_on and way.length() < weapon.reach_of(target.strike_heavy) * 1.1 and me.strike_at < 0.0 and _parry_in < 0.0 \
			and clock >= me.parry_ready_at and Parry.is_in_front(me, way.normalized()) \
			and Melee.aim_direction(target.look_yaw, 0.0).dot(way.normalized()) > cos(deg_to_rad(weapon.half_arc_of(target.strike_heavy))) \
			and not Melee.is_blocked(me.get_world_3d().direct_space_state, target.global_position + Vector3.UP * Match.EYE_HEIGHT, me.global_position)


## Enough others go for the target; this one keeps its distance.
func is_waiting() -> bool:
	return _must_wait


func _flees(offset: Vector3) -> bool:
	if level == Level.EASY or target == null:
		return false
	return target.velocity.dot((offset * Vector3(1.0, 0.0, 1.0)).normalized()) > FLEES


## A parry has turned the blade away: now it is the bot's turn.
func has_parried() -> void:
	_punish_left = PUNISH_SECONDS
	_pause_left = 0.0
	_swing_wait = REACTION[level] * 0.5
	_series_left = maxi(_series_left, 2)
	_heavy_next = randf() < 0.35


func missed_parry() -> void:
	_swing_wait = maxf(_swing_wait, Parry.OPEN_SECONDS)


## The own blow was turned away.
func was_parried() -> void:
	_swing_wait = maxf(_swing_wait, Parry.THROWN_BACK)
	_pause_left = Parry.THROWN_BACK + randf_range(0.0, 0.4)
	_punish_left = 0.0
	_series_left = 0


func _move(cmd: PlayerCommand, me: Fighter, offset: Vector3, distance: float, delta: float) -> void:
	var reach := me.stats.weapon.reach
	var ahead := 1.0 if distance > reach * 0.6 else -0.3
	match state:
		State.APPROACH:
			var flees := _flees(offset)
			cmd.move = Vector2(0.0 if flees else _strafe * 0.35, 1.0)
			cmd.sprint = flees or distance > SPRINT_BEYOND[level]
			cmd.slide_pressed = _slides and distance > 4.0 and distance < 7.0
			if cmd.slide_pressed and me.is_sliding():
				_slides = false
		State.FIGHT:
			cmd.move = Vector2(_strafe * (0.6 if level < Level.HARD else 0.9), ahead)
			if distance > reach * 0.85 and _flees(offset):
				cmd.move = Vector2(0.0, 1.0)
				cmd.sprint = true
		State.PUNISH:
			cmd.move = Vector2(0.0, ahead)
			cmd.sprint = distance > reach
		State.BACK_OFF:
			# Out of the other one's reach; a beginner just stands around.
			var safe := (target.stats.weapon.reach if target != null else reach) + 0.7
			cmd.move = Vector2(_strafe, 0.0 if level == Level.EASY or distance > safe else -1.0)
	if _must_wait:
		cmd.move = Vector2(_strafe * 0.7, 0.8 if distance > WAIT_DISTANCE + 1.0 else (-0.6 if distance < WAIT_DISTANCE - 1.0 else 0.0))
		cmd.sprint = distance > WAIT_DISTANCE * 2.0

	# Something is in the way: along it for a moment, the next time to the other side.
	var pushing := cmd.move.y > 0.5 and distance > reach * 1.2
	_stuck_for = _stuck_for + delta if pushing and Vector2(me.velocity.x, me.velocity.z).length() < 1.5 else 0.0
	if _stuck_for > 0.5:
		_stuck_for = 0.0
		_detour_left = 0.7
		_detour = -_detour
	if _detour_left > 0.0:
		cmd.move = Vector2(_detour, 0.3)
	cmd.move = cmd.move.limit_length(1.0)

	var stuck := me.is_on_wall() or (distance < 6.0 and offset.y > 1.5)
	if _jump_wait <= 0.0 or (stuck and _jump_wait < 0.8):
		cmd.jump_pressed = true
		_jump_wait = randf_range(1.2, 3.0)


func _choose_target(me: Fighter, fighters: Array) -> void:
	if not is_instance_valid(target) or not _sees(me, target):
		target = null
	if target != null and _look_wait > 0.0:
		return
	_look_wait = LOOK_SECONDS
	var before := target
	var best_score := INF
	target = null
	_must_wait = false
	for other: Fighter in fighters:
		if not _sees(me, other):
			continue
		var score := me.global_position.distance_to(other.global_position)
		score *= lerpf(1.0 - WEAK_COUNTS, 1.0, float(other.health) / other.stats.max_health)
		if me.last_attacker == other.id and clock - me.last_hurt_at < ANGER_SECONDS:
			score *= ANGER
		if other == before:
			score *= LOYALTY
		var crowded := _is_crowded(me, other, fighters)
		if crowded:
			score *= CROWDED
		if score < best_score:
			best_score = score
			target = other
			_must_wait = crowded
	if target != before:
		_was_striking = false
		_was_open = false
		_answer_in = -1.0
		_struck_at = -INF


func _sees(me: Fighter, other: Fighter) -> bool:
	return other != me and other.alive and not (other.has_status(&"vanished")
			and me.global_position.distance_to(other.global_position) > FoxiKit.VANISH_NOTICE)


## Enough bots that are nearer go for this person already.
func _is_crowded(me: Fighter, person: Fighter, fighters: Array) -> bool:
	if person.brain != null:
		return false
	var mine := me.global_position.distance_squared_to(person.global_position)
	var busy := 0
	for other: Fighter in fighters:
		if other != me and other.brain != null and other.alive and is_instance_valid(other.brain.target) and other.brain.target == person \
				and other.global_position.distance_squared_to(person.global_position) < mine:
			busy += 1
	return busy >= ATTACKERS[level]
