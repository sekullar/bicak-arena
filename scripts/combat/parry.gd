class_name Parry
extends Node
## Anybody can turn a blade away: a key with a short window. The host decides. Whoever is struck on another computer gets
## the time a message needs to get here, so that a parry made in time on the own screen counts.

## The local player turned a blade away.
signal turned_away

## What becomes of a blow: it hits, it was turned away, or it waits for a parry that may be on its way.
enum Verdict {LANDS, TURNED, WAITS}

const WINDOW := 0.25
const PAUSE := 1.0
const PAUSE_AFTER_SUCCESS := 0.5
## After a miss the weapon hangs low.
const OPEN_SECONDS := 0.4
## The attacker cannot strike again for so long.
const THROWN_BACK := 0.3
const FRONT_DEGREES := 75.0
const LONGEST_WAIT := 0.1
## Packets bunch up, so a press may arrive slightly early.
const LEEWAY := 0.1
## A guest waits so long for the word of the host before it goes on by itself.
const PATIENCE := 0.35

## Rule of the match, chosen by the host.
var enabled := true
var match_: Match
var abilities: Abilities
var local: LocalPlayer

## Host: blows whose verdict waits for a parry that may be on its way: {victim, life, land, until}.
var _waiting: Array[Dictionary] = []
## Own press: when the weapon may strike again if nothing was met, and when the next press is allowed.
var _own_free_at := 0.0
var _own_ready_at := 0.0


func _ready() -> void:
	match_.session_reset.connect(_clear)
	match_.match_restarted.connect(_clear)


func _clear() -> void:
	_waiting.clear()
	_own_free_at = 0.0
	_own_ready_at = 0.0

#region Pressing

## The owner wants to parry; false when that is not possible now.
func press(me: Fighter) -> bool:
	if me.brain != null:
		return _raise(me)
	if not can_press(me):
		return false
	_own_ready_at = match_.clock() + PAUSE
	_own_free_at = match_.clock() + WINDOW + OPEN_SECONDS
	me.statuses[&"parry"] = WINDOW + PATIENCE
	_press.rpc_id(1)
	return true


## The local player could parry at this moment.
func can_press(me: Fighter) -> bool:
	return match_.clock() >= _own_ready_at and _can_raise(me) and not me.weapon_timer.is_winding_up()


## The own weapon is busy with a parry, or hangs low after one: no swing and no ability.
func holds_back(me: Fighter) -> bool:
	return me.has_status(&"parry") or me.has_status(&"open")


func _can_raise(fighter: Fighter) -> bool:
	return enabled and not match_.over and fighter.alive and not fighter.donkey and not fighter.is_disabled() \
			and not fighter.is_forced() and not fighter.hands_busy() and not fighter.has_status(&"guard")


@rpc("any_peer", "call_local", "reliable")
func _press() -> void:
	var fighter := match_.sender()
	if fighter != null and not match_.referee.is_held(fighter):
		_raise(fighter)


## Host: whether a parry could begin at this moment.
func may_raise(fighter: Fighter) -> bool:
	return _can_raise(fighter) and match_.clock() >= fighter.parry_ready_at - LEEWAY and match_.clock() >= fighter.strike_at


## Host: the window opens.
func _raise(fighter: Fighter) -> bool:
	if not may_raise(fighter):
		return false
	fighter.parry_ready_at = maxf(match_.clock(), fighter.parry_ready_at) + PAUSE
	fighter.parry_until = match_.clock() + WINDOW
	fighter.parry_met = false
	_raised.rpc(fighter.id)
	# Blows that arrived a moment earlier.
	for blow: Dictionary in _waiting.duplicate():
		if blow.victim == fighter:
			_waiting.erase(blow)
			if is_instance_valid(blow.attacker):
				_meet(blow.attacker, fighter)
	return true


## Every peer: a stun ends the parry, and it does not count as a miss.
func interrupt(fighter: Fighter) -> void:
	fighter.parry_until = -1.0
	if fighter == match_.local_fighter():
		_own_free_at = 0.0
	if fighter.model != null:
		fighter.model.drop_parry()


## Host: this fighter cannot strike or use an ability, because of a parry that is still open or that met nothing.
func forbids_attack(fighter: Fighter) -> bool:
	var now := match_.clock()
	if fighter.parry_until >= 0.0 and not fighter.parry_met:
		# Nobody gets out of a parry early: until it meets a blade it counts as missed.
		return now < fighter.parry_until + OPEN_SECONDS - LEEWAY
	return now < fighter.open_until - LEEWAY

#endregion

#region Verdict

## Host: a blow reaches somebody. After a wait `land` is called if it hits after all.
func takes(attacker: Fighter, victim: Fighter, push: Vector3, land: Callable) -> Verdict:
	if not enabled or not is_in_front(victim, push):
		return Verdict.LANDS
	if match_.clock() <= victim.parry_until and _can_raise(victim):
		_meet(attacker, victim)
		return Verdict.TURNED
	var wait := _wait_for(victim)
	if wait <= 0.0:
		return Verdict.LANDS
	_waiting.append({"attacker": attacker, "victim": victim, "life": victim.life, "land": land, "until": match_.clock() + wait})
	return Verdict.WAITS


static func is_in_front(victim: Fighter, push: Vector3) -> bool:
	return Melee.aim_direction(victim.look_yaw, 0.0).dot(-push) >= cos(deg_to_rad(FRONT_DEGREES))


## A parry of somebody on another computer may be on its way, if it is possible at all.
func _wait_for(victim: Fighter) -> float:
	if victim.brain != null or victim.id == multiplayer.get_unique_id() or not may_raise(victim):
		return 0.0
	return clampf(match_.referee.ping_of(victim) / 1000.0, 0.0, LONGEST_WAIT)


func _meet(attacker: Fighter, victim: Fighter) -> void:
	var now := match_.clock()
	victim.parry_met = true
	victim.open_until = -1.0
	# A press that came early by the leeway does not make the next one earlier still.
	victim.parry_ready_at = maxf(now, victim.parry_ready_at - PAUSE) + PAUSE_AFTER_SUCCESS
	victim.attack_ready_at = now
	attacker.attack_ready_at = maxf(attacker.attack_ready_at, now + THROWN_BACK)
	if victim.brain != null:
		victim.weapon_timer.reset()
		victim.brain.has_parried()
	if attacker.brain != null:
		attacker.weapon_timer.hold(THROWN_BACK)
		attacker.brain.was_parried()
	if victim.character == HanzKit.CHARACTER:
		abilities._set_status.rpc(victim.id, &"riposte", HanzKit.RIPOSTE_SECONDS)
	_met.rpc(victim.id, attacker.id)


func _physics_process(_delta: float) -> void:
	if not match_.active or not multiplayer.is_server():
		return
	var now := match_.clock()
	for blow: Dictionary in _waiting.duplicate():
		if now >= blow.until:
			_waiting.erase(blow)
			if is_instance_valid(blow.attacker) and is_instance_valid(blow.victim) and blow.victim.alive and blow.victim.life == blow.life:
				blow.land.call()
	for fighter: Fighter in match_.fighters.values():
		if fighter.parry_until >= 0.0 and now > fighter.parry_until:
			fighter.parry_until = -1.0
			if not fighter.parry_met and fighter.alive and not fighter.is_disabled():
				fighter.open_until = now + OPEN_SECONDS
				if fighter.brain != null:
					fighter.brain.missed_parry()
				_missed.rpc(fighter.id)

#endregion

#region Everyone

@rpc("authority", "call_local", "reliable")
func _raised(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if fighter != match_.local_fighter():
		fighter.statuses[&"parry"] = WINDOW
	if fighter.model != null:
		fighter.model.raise_weapon(WINDOW)
	if not match_.through_eyes(fighter):
		CombatEffects.play_at(match_, &"guard_up", match_.seen_position(fighter) + Vector3.UP * 1.2, -9.0, 1.5)


@rpc("authority", "call_local", "reliable")
func _met(id: int, attacker_id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var attacker: Fighter = match_.fighters.get(attacker_id)
	if fighter == null or attacker == null:
		return
	fighter.statuses.erase(&"parry")
	fighter.statuses.erase(&"open")
	var toward := match_.seen_position(attacker) - match_.seen_position(fighter)
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.05 else Melee.aim_direction(fighter.look_yaw, 0.0)
	var at := match_.seen_position(fighter) + toward * 0.75 + Vector3.UP * 1.3
	abilities._effect(&"parry_flash", at, toward, 0.0, 1.0)
	CombatEffects.play_at(match_, &"parry", at, 1.0, randf_range(1.02, 1.12))
	if fighter.model != null:
		fighter.model.meet_blade()
	if attacker.model != null:
		attacker.model.play_hit(0.35, toward)
	if fighter == match_.local_fighter():
		_own_ready_at = match_.clock() + PAUSE_AFTER_SUCCESS
		_own_free_at = 0.0
		fighter.weapon_timer.reset()
		local.meet_blade(true)
		turned_away.emit()
	elif attacker == match_.local_fighter():
		attacker.weapon_timer.hold(THROWN_BACK)
		local.meet_blade(false)


@rpc("authority", "call_local", "reliable")
func _missed(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	fighter.statuses.erase(&"parry")
	var mine := fighter == match_.local_fighter()
	# Counted from the own press, whatever time the message took.
	var left := clampf(_own_free_at - match_.clock(), 0.05, OPEN_SECONDS) if mine else OPEN_SECONDS
	fighter.statuses[&"open"] = left
	if fighter.model != null:
		fighter.model.lower_weapon(left)
	if mine:
		local.miss_blade(left)
	CombatEffects.play_at(match_, &"parry_miss", match_.seen_position(fighter) + Vector3.UP, -3.0 if mine else -8.0)

#endregion
