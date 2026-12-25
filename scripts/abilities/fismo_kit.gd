class_name FismoKit
extends AbilityKit
## Lava eruption (C), fire shield (Q), burning scythe slam (E, then heavy attack)
## and the hand blast (X).

const ERUPT_DELAY := 0.2
const ERUPT_RADIUS := 5.0
const ERUPT_DAMAGE := 15
## Flight of a thrown victim: metres when standing close and at the rim.
const THROW_NEAR := 10.0
const THROW_FAR := 8.0
const THROW_SECONDS := 0.55
const THROW_LIFT := 6.5
const POOL_SECONDS := 4.5

const BURN_TICK := 0.5
const BURN_DAMAGE := 2
const POOL_BURN_SECONDS := 1.5

const SHIELD_SECONDS := 8.0
const SHIELD_POINTS := 30

const IGNITE_SECONDS := 6.0
const SLAM_IMPACT := 0.36
const SLAM_SECONDS := 0.75
const QUAKE_RADIUS := 7.0
const QUAKE_HALF_ANGLE := 70.0
const QUAKE_DAMAGE := 20
const QUAKE_BURN_SECONDS := 3.0
const SLOW_SECONDS := 2.5
const SLOW_SPEED := 0.55

const BEAM_WINDUP := 0.6
const BEAM_SECONDS := 5.0
const BEAM_RANGE := 90.0
const BEAM_RADIUS := 1.1
const BEAM_TICK := 0.2
const BEAM_DAMAGE := 15
const BEAM_TURN := 0.4

## Lava on the ground: {owner, center, left}.
var _pools: Array[Dictionary] = []
## Blasts on every peer: {fighter, age, tick, charge, effect}.
var _beams: Array[Dictionary] = []
## Host: delayed parts {fighter, left, action} and burning fighters {victim id: {attacker, left, tick}}.
var _delayed: Array[Dictionary] = []
var _burns: Dictionary[int, Dictionary] = {}
var _flames: Dictionary[int, Node3D] = {}


func _ready() -> void:
	local.heavy_override = _swing_heavy


func clear() -> void:
	for beam in _beams.duplicate():
		_drop_beam(beam)
	_pools.clear()
	_delayed.clear()
	_burns.clear()
	_flames.clear()


func _swing_heavy(me: Fighter) -> bool:
	if me.character != 3 or not me.has_status(&"ignited"):
		return false
	abilities.use(me, 2)
	return true


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	match action:
		Abilities.Action.ERUPT:
			if mine:
				local.play_gesture(&"erupt", 0.6)
		Abilities.Action.SHIELD:
			if mine:
				local.play_gesture(&"shield", 0.5)
		Abilities.Action.IGNITE:
			if mine:
				local.play_gesture(&"ignite", 0.4)
		Abilities.Action.SLAM:
			me.statuses.erase(&"ignited")
			me.statuses[&"slam"] = SLAM_SECONDS
			if mine:
				local.play_gesture(&"slam", SLAM_SECONDS)
		Abilities.Action.BEAM:
			me.statuses[&"beam"] = BEAM_WINDUP + BEAM_SECONDS
			if mine:
				local.play_gesture(&"beam", 1.0, [], 0.7)


func validate(fighter: Fighter, action: int, _at: Vector3, _yaw: float, _pitch: float) -> bool:
	# A body moved on this peer has already spent it in `begin`.
	return action != Abilities.Action.SLAM or fighter.has_status(&"ignited") or match_.simulates(fighter)


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	super(fighter, action, at, yaw, pitch)
	if action == Abilities.Action.ERUPT:
		_delayed.append({"fighter": fighter, "left": ERUPT_DELAY, "action": action})
	elif action == Abilities.Action.SLAM:
		_delayed.append({"fighter": fighter, "left": SLAM_IMPACT, "action": action})


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, _target: Vector3) -> void:
	match action:
		Abilities.Action.SHIELD:
			fighter.shield = SHIELD_POINTS
			fighter.statuses[&"shield"] = SHIELD_SECONDS
			if not _through_eyes(fighter):
				fighter.shield_effect = abilities._attach(&"fire_shield", fighter, SHIELD_SECONDS + BEAM_WINDUP + BEAM_SECONDS, 1.1, direction)
			abilities._sound(&"fire_shield", origin)
			match_.shield_changed.emit(fighter)
		Abilities.Action.IGNITE:
			fighter.statuses[&"ignited"] = IGNITE_SECONDS
			abilities._sound(&"fire_ignite", origin)
		Abilities.Action.SLAM:
			fighter.statuses.erase(&"ignited")
			if not match_.simulates(fighter):
				fighter.statuses[&"slam"] = SLAM_SECONDS
			abilities._sound(&"swing_heavy", origin)
		Abilities.Action.BEAM:
			if not match_.simulates(fighter):
				fighter.statuses[&"beam"] = BEAM_WINDUP + BEAM_SECONDS
			var charge: Node3D = abilities.EFFECTS[&"beam_charge"].instantiate()
			match_.add_child(charge)
			charge.global_position = _palms(fighter, true)
			charge.play(BEAM_WINDUP, 0.13 if _through_eyes(fighter) else 0.35)
			if _through_eyes(fighter):
				abilities.spare_view(charge)
			_beams.append({"fighter": fighter, "age": 0.0, "tick": 0.0, "charge": charge, "effect": null})
			abilities._sound(&"beam_charge", origin)


func modify(fighter: Fighter) -> void:
	if fighter.has_status(&"slow"):
		fighter.speed_scale *= SLOW_SPEED
	if fighter.has_status(&"slam"):
		fighter.speed_scale *= 0.25
		fighter.jump_locked = true
	if fighter.has_status(&"beam"):
		fighter.speed_scale *= 0.35
		fighter.jump_locked = true


func tick(delta: float) -> void:
	for fighter: Fighter in match_.fighters.values():
		if abilities.combos.holds_shield(fighter):
			fighter.statuses[&"shield"] += delta
		if fighter.shield > 0 and not fighter.has_status(&"shield"):
			fighter.shield = 0
			match_.shield_changed.emit(fighter)
		if fighter.shield == 0 and is_instance_valid(fighter.shield_effect):
			fighter.shield_effect.stop()
			fighter.shield_effect = null
		_show_burning(fighter)
	local.turn_scale = 1.0
	for beam in _beams.duplicate():
		_run_beam(beam, delta)
	for pool in _pools.duplicate():
		pool.left -= delta
		if pool.left <= 0.0:
			_pools.erase(pool)


func host_tick(delta: float) -> void:
	for item in _delayed.duplicate():
		item.left -= delta
		if item.left > 0.0:
			continue
		_delayed.erase(item)
		if is_instance_valid(item.fighter) and item.fighter.alive and not item.fighter.is_disabled():
			if item.action == Abilities.Action.ERUPT:
				_erupt(item.fighter)
			else:
				_quake(item.fighter)
	for pool in _pools:
		for victim: Fighter in match_.fighters.values():
			if victim.id == pool.owner or not victim.alive:
				continue
			var offset: Vector3 = victim.global_position - pool.center
			if absf(offset.y) < 0.9 and Vector2(offset.x, offset.z).length() < ERUPT_RADIUS - 0.3:
				ignite(victim, pool.owner, POOL_BURN_SECONDS)
	_run_burns(delta)


#region Burning

## Host: sets a fighter on fire, or keeps it burning.
func ignite(victim: Fighter, attacker_id: int, seconds: float) -> void:
	if victim.is_safe(match_.clock()):
		return
	var burn: Dictionary = _burns.get_or_add(victim.id, {"tick": 0.1, "left": 0.0})
	burn.attacker = attacker_id
	# Standing in lava refreshes constantly, so only tell the others now and then.
	if seconds > burn.left + 0.4 or not victim.has_status(&"burning"):
		burn.left = seconds
		abilities._set_status.rpc(victim.id, &"burning", seconds)


func _run_burns(delta: float) -> void:
	for id: int in _burns.keys():
		var burn := _burns[id]
		var victim: Fighter = match_.fighters.get(id)
		var attacker: Fighter = match_.fighters.get(burn.attacker)
		burn.left -= delta
		burn.tick -= delta
		if victim == null or not victim.alive or attacker == null or burn.left <= 0.0:
			_burns.erase(id)
		elif burn.tick <= 0.0:
			burn.tick += BURN_TICK
			match_.hurt(victim, attacker, BURN_DAMAGE, Vector3.ZERO, true, "Yanık")


func _show_burning(fighter: Fighter) -> void:
	if fighter.model != null and fighter.model.has_method(&"set_burning"):
		fighter.model.set_burning(fighter.has_status(&"ignited"))
	if _through_eyes(fighter):
		local.set_burning(fighter.has_status(&"ignited"))
		return
	var flames: Variant = _flames.get(fighter.id)
	if fighter.has_status(&"burning") and fighter.alive:
		if not is_instance_valid(flames):
			_flames[fighter.id] = abilities._attach(&"burning", fighter, 60.0, 1.0, Vector3.FORWARD)
	elif is_instance_valid(flames):
		flames.stop()
		_flames.erase(fighter.id)

#endregion

#region Eruption and quake

func _erupt(fighter: Fighter) -> void:
	var at := fighter.global_position
	var ground := abilities._ray(at + Vector3.UP * 0.5, at + Vector3.DOWN * 4.0)
	_erupted.rpc(fighter.id, at, at if ground.is_empty() else ground.position, not ground.is_empty())
	abilities.foxi.strike_area(at, ERUPT_RADIUS, fighter)
	for victim in _others(fighter):
		var offset := victim.global_position - at
		var distance := Vector2(offset.x, offset.z).length()
		if absf(offset.y) > 2.5 or distance > ERUPT_RADIUS or victim.is_safe(match_.clock()) \
				or not _sees(at + Vector3.UP, victim.global_position):
			continue
		var away := Vector3(offset.x, 0.0, offset.z).normalized() if distance > 0.05 \
				else Melee.aim_direction(fighter.look_yaw, 0.0)
		match_.hurt(victim, fighter, ERUPT_DAMAGE, away * 0.1, true, "Lav")
		if victim.alive:
			ignite(victim, fighter.id, 2.0)
			_throw_back.rpc(victim.id, away * lerpf(THROW_NEAR, THROW_FAR, distance / ERUPT_RADIUS))


@rpc("authority", "call_local", "reliable")
func _erupted(id: int, at: Vector3, ground: Vector3, has_ground: bool) -> void:
	var burst := abilities._effect(&"lava_burst", at, Vector3.FORWARD, 0.0, ERUPT_RADIUS)
	if match_.local_fighter() != null and match_.local_fighter().id == id and match_.through_eyes(match_.local_fighter()):
		abilities.spare_view(burst)
	abilities._sound(&"fire_burst", at)
	if has_ground:
		abilities._effect(&"lava_pool", ground + Vector3.UP * 0.02, Vector3.FORWARD, POOL_SECONDS, ERUPT_RADIUS)
		_pools.append({"owner": id, "center": ground, "left": POOL_SECONDS})
	_rumble(at, id, 0.8)


@rpc("authority", "call_local", "reliable")
func _throw_back(id: int, course: Vector3) -> void:
	var victim: Fighter = match_.fighters.get(id)
	if victim != null and victim.alive and match_.simulates(victim) and not victim.is_unstoppable():
		victim.force_move(course / THROW_SECONDS + Vector3.UP * THROW_LIFT, THROW_SECONDS, 0.05,
				THROW_LIFT * 2.0 / THROW_SECONDS)


func _quake(fighter: Fighter) -> void:
	var at := fighter.global_position
	var ground := abilities._ray(at + Vector3.UP * 0.5, at + Vector3.DOWN * 4.0)
	if not ground.is_empty():
		at = ground.position
	var forward := Melee.aim_direction(fighter.look_yaw, 0.0)
	var radius := QUAKE_RADIUS * abilities.combos.quake_reach(fighter)
	var half_angle := QUAKE_HALF_ANGLE + abilities.combos.quake_spread(fighter)
	_quaked.rpc(fighter.id, at, forward, radius, half_angle)
	abilities.foxi.strike_area(at + forward * radius * 0.5, radius * 0.6, fighter)
	var hits := 0
	for victim in _others(fighter):
		var offset := victim.global_position - at
		var flat := Vector3(offset.x, 0.0, offset.z)
		if absf(offset.y) > 2.5 or flat.length() > radius or victim.is_safe(match_.clock()):
			continue
		if flat.length() > 1.0 and forward.angle_to(flat) > deg_to_rad(half_angle):
			continue
		if not _sees(at + Vector3.UP, victim.global_position):
			continue
		hits += 1
		match_.hurt(victim, fighter, QUAKE_DAMAGE, flat.normalized() * 2.0 + Vector3.UP * 3.0, true, "Alevli tırpan")
		if victim.alive:
			ignite(victim, fighter.id, QUAKE_BURN_SECONDS)
			abilities._set_status.rpc(victim.id, &"slow", SLOW_SECONDS)
	# One slam counts once, however many it hits.
	if hits > 0:
		abilities.combos.slam_hit(fighter)


@rpc("authority", "call_local", "reliable")
func _quaked(id: int, at: Vector3, forward: Vector3, radius: float, half_angle: float) -> void:
	var quake := abilities._effect(&"scythe_quake", at + Vector3.UP * 0.02, forward, 0.0, radius)
	quake.widen(deg_to_rad(half_angle))
	abilities._sound(&"slam", at)
	abilities._sound(&"fire_burst", at)
	_rumble(at, id, 1.0)


func _rumble(at: Vector3, owner_id: int, strength: float) -> void:
	var me := match_.local_fighter()
	if me == null:
		return
	var near := 1.0 if me.id == owner_id else 1.0 - me.global_position.distance_to(at) / 22.0
	if near > 0.0:
		local.add_shake(strength * near)
		local.push_view(Vector3(-1.8, 0.0, 0.0) * strength * near)

#endregion

#region Beam

## Between the hands: beside the hip while charging, in front afterwards.
func _palms(fighter: Fighter, charging: bool) -> Vector3:
	if _through_eyes(fighter):
		return local.camera.global_transform * (Vector3(0.32, -0.36, -0.55) if charging else Vector3(0.1, -0.5, -1.0))
	var turn := Basis(Vector3.UP, fighter.visual.rotation.y if fighter.visual != null else fighter.look_yaw)
	return abilities._seen_position(fighter) + turn * (Vector3(0.45, 0.95, 0.0) if charging else Vector3(0.0, 1.35, -0.85))


func _beam_direction(fighter: Fighter) -> Vector3:
	if fighter.visual != null:
		return Melee.aim_direction(fighter.visual.rotation.y, fighter.shown_pitch)
	return Melee.aim_direction(fighter.look_yaw, fighter.look_pitch)


func _run_beam(beam: Dictionary, delta: float) -> void:
	var fighter: Fighter = beam.fighter if is_instance_valid(beam.fighter) else null
	if fighter == null or not fighter.alive or not fighter.has_status(&"beam") or match_.over:
		_drop_beam(beam)
		return
	beam.age += delta
	var mine := _through_eyes(fighter)
	if beam.age < BEAM_WINDUP:
		if is_instance_valid(beam.charge):
			beam.charge.global_position = _palms(fighter, true)
		return
	if beam.effect == null:
		beam.effect = abilities.EFFECTS[&"fire_beam"].instantiate()
		match_.add_child(beam.effect)
		beam.effect.play(BEAM_SECONDS + 0.5, BEAM_RADIUS)
		if mine:
			beam.effect.set_own_view()
		abilities._sound(&"beam_fire", _palms(fighter, false))
		if mine:
			local.push_view(Vector3(2.5, 0.0, 0.0))
	var eye := abilities._seen_position(fighter) + Vector3.UP * Match.EYE_HEIGHT
	var end := _beam_end(eye, _beam_direction(fighter))
	beam.effect.set_beam(_palms(fighter, false), end)
	if mine:
		local.turn_scale = BEAM_TURN
		local.add_shake(0.45)
	if not multiplayer.is_server():
		return
	beam.tick -= delta
	if beam.tick <= 0.0:
		beam.tick += BEAM_TICK
		_burn_along(fighter)


func _beam_end(eye: Vector3, direction: Vector3) -> Vector3:
	var wall := abilities._ray(eye, eye + direction * BEAM_RANGE)
	return eye + direction * BEAM_RANGE if wall.is_empty() else wall.position


func _burn_along(fighter: Fighter) -> void:
	var eye := fighter.global_position + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(fighter.look_yaw, fighter.look_pitch)
	var end := _beam_end(eye, aim)
	abilities.foxi.strike_line(eye, end, BEAM_RADIUS, fighter)
	for victim in _others(fighter):
		var low := victim.global_position + Vector3.UP * 0.4
		var near := Geometry3D.get_closest_points_between_segments(eye, end, low, low + Vector3.UP)
		if near[0].distance_to(near[1]) > BEAM_RADIUS + Melee.BODY_RADIUS or not _sees(eye, victim.global_position):
			continue
		match_.hurt(victim, fighter, BEAM_DAMAGE, Vector3.ZERO, false, "Alev ışını")
		if victim.alive:
			ignite(victim, fighter.id, 1.5)


func _drop_beam(beam: Dictionary) -> void:
	_beams.erase(beam)
	for node: Variant in [beam.charge, beam.effect]:
		if is_instance_valid(node):
			node.stop()
	if is_instance_valid(beam.fighter):
		beam.fighter.statuses.erase(&"beam")
		if beam.fighter.model != null:
			beam.fighter.model.release_gesture()
		elif _is_mine(beam.fighter):
			local.release_gesture()

#endregion
