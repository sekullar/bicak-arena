class_name MorviKit
extends AbilityKit
## Shadow walk through walls, safe from all damage (C), crow flight (Q), dagger flurry (E) and the giant
## crow (X). A kill with the crow lets C jump to the place of the kill.

const PHASE_SECONDS := 2.5
const PHASE_SPEED := 1.1

const CROW_SECONDS := 7.0
const CROW_SPEED := 14.0
const CROW_LIFT := 7.0

const FLURRY_LENGTH := 12.0
const FLURRY_SPEED := 24.0
const FLURRY_RADIUS := 1.8
const FLURRY_CUTS := 5
const FLURRY_GAP := 0.1
const FLURRY_DAMAGE := 8
## A cut victim is slowed until the next cut can reach it.
const FLURRY_SLOW := 0.25

const SOUL_WINDUP := 0.45
const SOUL_RANGE := 45.0
const SOUL_SPEED := 38.0
const SOUL_HALF_WIDTH := 2.5
const SOUL_HALF_HEIGHT := 1.7
const SOUL_DAMAGE := 75
## The crow leans towards one target near the crosshair: how far from it, and how fast.
const SOUL_AIM_ANGLE := 20.0
const SOUL_TURN := 30.0
const SOUL_SECONDS := 3.0
const SOUL_VIEW_ANGLE := 50.0

## Host: running flurries {fighter, from, to, direction, age, victims: {id: {cuts, next}}}.
var _flurries: Array[Dictionary] = []
## Giant crows on every peer: {owner, at, direction, left, effect, struck}.
var _crows: Array[Dictionary] = []
## Places of kills with the giant crow, by killer id.
var _souls: Dictionary[int, Vector3] = {}


func _ready() -> void:
	match_.fighter_damaged.connect(_on_damaged)


func clear() -> void:
	for crow in _crows:
		if is_instance_valid(crow.effect):
			crow.effect.queue_free()
	_crows.clear()
	_flurries.clear()
	_souls.clear()


func replace(me: Fighter, action: int) -> int:
	if action == Abilities.Action.CROW and me.has_status(&"crow"):
		return Abilities.Action.LAND
	if action == Abilities.Action.PHASE and can_step(me):
		return Abilities.Action.SOUL_STEP
	return action


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	match action:
		Abilities.Action.PHASE:
			me.statuses[&"phase"] = PHASE_SECONDS
			if mine:
				local.play_gesture(&"phase", 0.4)
		Abilities.Action.CROW:
			me.statuses[&"crow"] = CROW_SECONDS
			me.velocity.y = CROW_LIFT
			if mine:
				local.play_gesture(&"crow", 0.35)
		Abilities.Action.LAND:
			me.statuses.erase(&"crow")
		Abilities.Action.FLURRY:
			var direction := Melee.aim_direction(me.look_yaw, 0.0)
			var seconds := _flurry_room(me.global_position, direction) / FLURRY_SPEED
			me.statuses[&"flurry"] = seconds + 0.1
			me.force_move(direction * FLURRY_SPEED, seconds, 0.0)
			if mine:
				local.play_gesture(&"flurry", 0.6)
				local.push_view(Vector3(-1.4, 0.0, 0.0))
		Abilities.Action.SOUL_CROW:
			me.statuses[&"soul_crow"] = SOUL_WINDUP + 0.3
			abilities.queue(me, action, SOUL_WINDUP, false, 0.0)
			if mine:
				local.play_gesture(&"soul_crow", 0.8)


func finish(me: Fighter, _action: int) -> void:
	if _is_mine(me):
		local.add_shake(0.7)
		local.push_view(Vector3(1.8, 0.0, 0.0))
	if me.brain != null:
		_release_crow(me, me.global_position, me.look_yaw, me.look_pitch)
	else:
		_request_crow.rpc_id(1, me.global_position, me.look_yaw, me.look_pitch)


func validate(fighter: Fighter, action: int, _at: Vector3, _yaw: float, _pitch: float) -> bool:
	# Nothing to land from; a body moved on this peer has already ended the flight in `begin`.
	if action == Abilities.Action.LAND and not fighter.has_status(&"crow") and not match_.simulates(fighter):
		return false
	return action != Abilities.Action.SOUL_STEP or (fighter.has_status(&"soul") and _souls.has(fighter.id))


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	if action == Abilities.Action.PHASE or action == Abilities.Action.SOUL_STEP:
		abilities.combos.shadow_used(fighter)
	if action == Abilities.Action.SOUL_STEP:
		var spot := _souls[fighter.id]
		fighter.global_position = spot
		_stepped.rpc(fighter.id, spot)
		abilities.combos.soul_taken(fighter)
		return
	if action != Abilities.Action.FLURRY:
		super(fighter, action, at, yaw, pitch)
		return
	var direction := Melee.aim_direction(yaw, 0.0)
	var length := _flurry_room(at, direction)
	var from := at + Vector3.UP
	_flurries.append({"fighter": fighter, "from": from, "to": from + direction * length, "direction": direction,
			"age": 0.0, "victims": {}, "decoys": false})
	abilities._perform.rpc(fighter.id, action, at, direction, Vector3(length, 0.0, 0.0))


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, target: Vector3) -> void:
	var elsewhere := not match_.simulates(fighter)
	match action:
		Abilities.Action.PHASE:
			if elsewhere:
				fighter.statuses[&"phase"] = PHASE_SECONDS
			if not _through_eyes(fighter):
				abilities._attach(&"phase_trail", fighter, PHASE_SECONDS, 1.0, direction)
			abilities._sound(&"shadow_walk", origin)
		Abilities.Action.CROW:
			if elsewhere:
				fighter.statuses[&"crow"] = CROW_SECONDS
			abilities._sound(&"crow_call", origin)
		Abilities.Action.LAND:
			fighter.statuses.erase(&"crow")
		Abilities.Action.FLURRY:
			if elsewhere:
				fighter.statuses[&"flurry"] = target.x / FLURRY_SPEED + 0.1
			var tunnel: Node3D = abilities.EFFECTS[&"flurry_tunnel"].instantiate()
			match_.add_child(tunnel)
			tunnel.global_position = origin
			tunnel.rotation.y = atan2(-direction.x, -direction.z)
			tunnel.set_length(target.x)
			tunnel.play(maxf(target.x / FLURRY_SPEED, 0.2), FLURRY_RADIUS)
			if _through_eyes(fighter):
				abilities.spare_view(tunnel)
			abilities._sound(&"flurry", origin)
		Abilities.Action.SOUL_CROW:
			if elsewhere:
				fighter.statuses[&"soul_crow"] = SOUL_WINDUP + 0.3
			abilities._sound(&"shadow_mark", origin)


func modify(fighter: Fighter) -> void:
	fighter.limits = match_.arena.map
	fighter.set_ghost(fighter.has_status(&"phase"))
	fighter.set_flying(CROW_SPEED if fighter.has_status(&"crow") else 0.0)
	if fighter.has_status(&"phase"):
		fighter.speed_scale *= PHASE_SPEED
	if fighter.has_status(&"soul_crow"):
		fighter.speed_scale *= 0.4


func tick(delta: float) -> void:
	for fighter: Fighter in match_.fighters.values():
		if fighter.has_status(&"caught"):
			fighter.statuses.erase(&"crow")
		_show_crow(fighter)
	for id: int in _souls.keys():
		var owner_: Fighter = match_.fighters.get(id)
		if owner_ == null or not owner_.has_status(&"soul"):
			_souls.erase(id)
	for crow in _crows.duplicate():
		_fly(crow, delta)


func host_tick(delta: float) -> void:
	for flurry in _flurries.duplicate():
		_cut(flurry, delta)


#region Crow form

func _show_crow(fighter: Fighter) -> void:
	var on := fighter.alive and fighter.has_status(&"crow")
	if fighter.get_meta("crow", false) != on:
		fighter.set_meta("crow", on)
		if fighter.alive:
			var burst := abilities._effect(&"feather_burst", abilities._seen_position(fighter), Vector3.FORWARD, 0.0, 1.2)
			if _through_eyes(fighter):
				abilities.spare_view(burst)
			abilities._sound(&"wing_flap", abilities._seen_position(fighter))
	if fighter.character != 4:
		return
	if fighter.model != null:
		if fighter.model.has_method(&"set_crow"):
			fighter.model.set_crow(on)
	elif _is_mine(fighter):
		local.set_crow(on)


## A real hit brings the crow down; burning alone does not.
func _on_damaged(victim: Fighter, _attacker: Fighter, impulse: Vector3) -> void:
	if impulse != Vector3.ZERO:
		victim.statuses.erase(&"crow")

#endregion

#region Flurry

## Free way ahead, up to the full length.
func _flurry_room(at: Vector3, direction: Vector3) -> float:
	var chest := at + Vector3.UP
	var wall := abilities._ray(chest, chest + direction * (FLURRY_LENGTH + 0.5))
	return FLURRY_LENGTH if wall.is_empty() else maxf(chest.distance_to(wall.position) - 0.5, 0.2)


## Everyone inside the cylinder is cut five times, starting when Morvi gets there.
func _cut(flurry: Dictionary, delta: float) -> void:
	flurry.age += delta
	var fighter: Fighter = flurry.fighter if is_instance_valid(flurry.fighter) else null
	var length: float = flurry.from.distance_to(flurry.to)
	if fighter == null or not fighter.alive \
			or flurry.age > length / FLURRY_SPEED + FLURRY_GAP * FLURRY_CUTS + 0.1:
		_flurries.erase(flurry)
		return
	if not flurry.decoys and flurry.age > length / FLURRY_SPEED * 0.5:
		flurry.decoys = true
		abilities.foxi.strike_line(flurry.from, flurry.to, FLURRY_RADIUS, fighter)
	for victim in _others(fighter):
		var cuts: Dictionary = flurry.victims.get(victim.id, {"left": FLURRY_CUTS, "next": 0.0})
		if cuts.left == 0 or flurry.age < cuts.next or victim.is_safe(match_.clock()):
			continue
		var low := victim.global_position + Vector3.UP * 0.4
		var near := Geometry3D.get_closest_points_between_segments(flurry.from, flurry.to, low, low + Vector3.UP)
		if near[0].distance_to(near[1]) > FLURRY_RADIUS + Melee.BODY_RADIUS \
				or flurry.from.distance_to(near[0]) > flurry.age * FLURRY_SPEED + 1.5 \
				or not _sees(near[0], victim.global_position):
			continue
		cuts.left -= 1
		cuts.next = flurry.age + FLURRY_GAP
		flurry.victims[victim.id] = cuts
		match_.hurt(victim, fighter, FLURRY_DAMAGE, flurry.direction * 0.6, true, "Bıçak yağmuru")
		if victim.alive:
			abilities._set_status.rpc(victim.id, &"slow", FLURRY_SLOW)

#endregion

#region Giant crow

@rpc("any_peer", "call_local", "reliable")
func _request_crow(at: Vector3, yaw: float, pitch: float) -> void:
	var fighter := _sender()
	if fighter == null or fighter.character != 4 or not fighter.alive or not fighter.has_status(&"soul_crow") \
			or not (at.is_finite() and is_finite(yaw) and is_finite(pitch)):
		return
	if at.distance_to(fighter.global_position) > Match.MAX_CLAIM_DISTANCE:
		at = fighter.global_position
	_release_crow(fighter, at, yaw, pitch)


func _release_crow(fighter: Fighter, at: Vector3, yaw: float, pitch: float) -> void:
	# One crow per ultimate, however often a client asks.
	if match_.clock() < fighter.get_meta("next_crow", 0.0):
		return
	fighter.set_meta("next_crow", match_.clock() + SOUL_WINDUP + 0.3)
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var direction := Melee.aim_direction(yaw, pitch)
	_crow_flies.rpc(fighter.id, eye, direction, _crow_target(fighter, eye, direction))


## Whoever is closest to the crosshair, in sight and not hidden; 0 for nobody.
func _crow_target(fighter: Fighter, eye: Vector3, direction: Vector3) -> int:
	var best := 0
	var least := deg_to_rad(SOUL_AIM_ANGLE)
	for other in _others(fighter):
		var way := other.global_position + Vector3.UP * 0.9 - eye
		if _can_follow(other) and way.length() < SOUL_RANGE and direction.angle_to(way) < least \
				and _sees(eye, other.global_position):
			least = direction.angle_to(way)
			best = other.id
	return best


func _can_follow(victim: Fighter) -> bool:
	return victim.alive and not victim.has_status(&"vanished") and not victim.has_status(&"phase")


@rpc("authority", "call_local", "reliable")
func _crow_flies(id: int, eye: Vector3, direction: Vector3, target: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	var wall := abilities._ray(eye, eye + direction * 1.5)
	var start := 1.5 if wall.is_empty() else eye.distance_to(wall.position)
	var turn := Basis.looking_at(direction, Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT)
	var cross: Node3D = abilities.EFFECTS[&"crow_cross"].instantiate()
	match_.add_child(cross)
	cross.global_transform = Transform3D(turn, eye + direction * start + Vector3.DOWN * 0.2)
	cross.play(0.0, 0.7 if _through_eyes(fighter) else 1.1)
	var effect: Node3D = abilities.EFFECTS[&"giant_crow"].instantiate()
	match_.add_child(effect)
	effect.global_transform = Transform3D(turn, eye + direction * start)
	effect.play(SOUL_RANGE / SOUL_SPEED + 1.0, SOUL_HALF_WIDTH)
	_crows.append({"owner": id, "at": eye + direction * start, "direction": direction, "left": SOUL_RANGE - start if wall.is_empty() else 0.0,
			"target": target,
			"effect": effect, "struck": {}})
	abilities._sound(&"giant_crow", eye)


func _fly(crow: Dictionary, delta: float) -> void:
	_lean(crow, delta)
	var step := minf(SOUL_SPEED * delta, crow.left)
	var before: Vector3 = crow.at
	var wall := abilities._ray(before, before + crow.direction * step)
	if wall.is_empty():
		crow.at += crow.direction * step
		crow.left -= step
	else:
		crow.at = wall.position
		crow.left = 0.0
	crow.effect.global_position = crow.at
	if multiplayer.is_server():
		_strike(crow, before)
	if crow.left <= 0.0:
		_crows.erase(crow)
		crow.effect.stop()


## Turns a little towards the target, until it is passed or hides.
func _lean(crow: Dictionary, delta: float) -> void:
	var victim: Fighter = match_.fighters.get(crow.target)
	if victim == null:
		return
	var way := abilities._seen_position(victim) + Vector3.UP * 0.9 - (crow.at as Vector3)
	if not _can_follow(victim) or way.dot(crow.direction) < 1.0:
		crow.target = 0
		return
	var angle := (crow.direction as Vector3).angle_to(way)
	if angle < 0.001:
		return
	crow.direction = (crow.direction as Vector3).slerp(way.normalized(), minf(deg_to_rad(SOUL_TURN) * delta / angle, 1.0)).normalized()
	crow.effect.global_basis = Basis.looking_at(crow.direction, Vector3.UP if absf(crow.direction.y) < 0.98 else Vector3.RIGHT)


## Host: the whole wing span hits, each victim once.
func _strike(crow: Dictionary, before: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(crow.owner)
	if fighter == null:
		return
	abilities.foxi.strike_line(before, crow.at, SOUL_HALF_WIDTH, fighter)
	var turn: Basis = crow.effect.global_basis
	var step := before.distance_to(crow.at)
	for victim in _others(fighter):
		var offset: Vector3 = turn.transposed() * (victim.global_position + Vector3.UP * 0.9 - crow.at)
		if crow.struck.has(victim.id) or absf(offset.x) > SOUL_HALF_WIDTH + Melee.BODY_RADIUS \
				or absf(offset.y) > SOUL_HALF_HEIGHT or offset.z < -1.2 or offset.z > step + 0.8 \
				or not _sees(crow.at, victim.global_position):
			continue
		crow.struck[victim.id] = true
		var at := victim.global_position
		match_.hurt(victim, fighter, SOUL_DAMAGE, crow.direction * 6.0 + Vector3.UP * 3.0, false, "Ruh kargası")
		if not victim.alive and fighter.alive:
			var ground := abilities._ray(at + Vector3.UP * 0.5, at + Vector3.DOWN * 30.0)
			if not ground.is_empty():
				_soul_stays.rpc(fighter.id, ground.position + Vector3.UP * 0.05)


@rpc("authority", "call_local", "reliable")
func _soul_stays(id: int, at: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	_souls[id] = at
	fighter.statuses[&"soul"] = SOUL_SECONDS
	abilities._effect(&"soul_mark", at, Vector3.FORWARD, SOUL_SECONDS, 1.2)


## The place of the kill is on screen and not behind a wall.
func can_step(me: Fighter) -> bool:
	if not me.has_status(&"soul") or not _souls.has(me.id):
		return false
	var eye := me.global_position + Vector3.UP * Match.EYE_HEIGHT
	var chest := _souls[me.id] + Vector3.UP * 0.9
	return Melee.aim_direction(me.look_yaw, me.look_pitch).angle_to(chest - eye) < deg_to_rad(SOUL_VIEW_ANGLE) \
			and _sees(eye, _souls[me.id])


@rpc("authority", "call_local", "reliable")
func _stepped(id: int, spot: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	fighter.statuses.erase(&"soul")
	_souls.erase(id)
	abilities._effect(&"feather_burst", abilities._seen_position(fighter), Vector3.FORWARD, 0.0, 1.2)
	var arrival := abilities._effect(&"feather_burst", spot, Vector3.FORWARD, 0.0, 1.2)
	abilities._sound(&"wing_flap", spot)
	if match_.simulates(fighter):
		fighter.teleport(spot)
	if _through_eyes(fighter):
		abilities.spare_view(arrival)
		local.play_gesture(&"phase", 0.4)
		local.add_shake(0.5)

#endregion
