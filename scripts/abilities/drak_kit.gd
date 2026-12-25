class_name DrakKit
extends AbilityKit
## Vampire who gambles with his own blood. Every claw hit feeds him. Claw circle (C, costs health and
## gives it back per victim), free leap that can miss (Q), short blood cloud to escape (E) and the feast (X).

## Health for every victim of a normal swing.
const HIT_HEAL := 6

const CLAWS_SECONDS := 0.45
const CLAWS_RADIUS := 3.0
const CLAWS_COST := 10
const CLAWS_DAMAGE := 15
const CLAWS_HEAL := 10

const POUNCE_RANGE := 12.0
const POUNCE_SPEED := 34.0
## Distance to the line of flight at which he grabs somebody.
const POUNCE_REACH := 1.7
const POUNCE_STOP := 1.3
const POUNCE_DAMAGE := 20
const POUNCE_MISS_STUN := 0.7
## Time the host waits longer than the owner, for the network.
const POUNCE_SLACK := 0.12

const CLOUD_SECONDS := 3.0
const CLOUD_SPRINT := 1.5
const CLOUD_RADIUS := 2.6

const FEAST_WINDUP := 0.5
const FEAST_RANGE := 40.0
const FEAST_ANGLE := 12.0
## Closer than this counts as near.
const FEAST_NEAR := 6.0
const FEAST_FAR_SHARE := 0.4
const FEAST_FRONT_SHARE := 0.6

## Every peer: running leaps by fighter id {left, from}; `from` is the last position the host checked.
var _pounces: Dictionary[int, Dictionary] = {}
## Host: {fighter, left, struck}.
var _spins: Array[Dictionary] = []
## Host: {fighter, victim, left}.
var _feasts: Array[Dictionary] = []
## Every peer: visible clouds by fighter id.
var _clouds: Dictionary[int, Node3D] = {}


func _ready() -> void:
	match_.fighter_attacked.connect(func(fighter: Fighter, _heavy: bool) -> void: _leave_cloud(fighter))
	match_.swing_landed.connect(func(attacker: Fighter) -> void:
		if attacker.character == 5:
			match_.mend(attacker, HIT_HEAL))


func clear() -> void:
	_pounces.clear()
	_spins.clear()
	_feasts.clear()
	_clouds.clear()


## The enemy closest to the crosshair, in sight and not protected.
func pick_target(me: Fighter, at: Vector3, yaw: float, pitch: float, reach: float, angle: float) -> Fighter:
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(yaw, pitch)
	var best: Fighter = null
	var smallest := deg_to_rad(angle)
	for other in _others(me):
		var feet := abilities._seen_position(other)
		var chest := feet + Vector3.UP
		# Next to each other the body fills the view, so the angle may be wider.
		var off := aim.angle_to(chest - eye) - atan2(Melee.BODY_RADIUS, eye.distance_to(chest))
		if off < smallest and eye.distance_to(chest) < reach and not other.is_safe(match_.clock()) and _sees(eye, feet):
			smallest = off
			best = other
	return best


## Bots leap only when somebody is in front of them.
func bot_may_pounce(bot: Fighter) -> bool:
	return pick_target(bot, bot.global_position, bot.look_yaw, bot.look_pitch, POUNCE_RANGE - 1.0, 7.0) != null


func _feast_target(me: Fighter, at: Vector3, yaw: float, pitch: float, slack := 0.0) -> Fighter:
	return pick_target(me, at, yaw, pitch, FEAST_RANGE + slack, FEAST_ANGLE + slack * 2.0)


func can_use(me: Fighter, action: int) -> bool:
	return validate(me, action, me.global_position, me.look_yaw, me.look_pitch, 0.0)


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	_leave_cloud(me)
	match action:
		Abilities.Action.CLAWS:
			me.statuses[&"claws"] = CLAWS_SECONDS
			if mine:
				local.play_gesture(&"claws", CLAWS_SECONDS)
				local.push_view(Vector3(-0.8, 0.0, 1.0))
		Abilities.Action.POUNCE:
			_start_pounce(me)
			var course := Melee.aim_direction(me.look_yaw, me.look_pitch)
			if me.is_on_floor() and course.y < 0.0:
				course = _flat(course)
			me.force_move(course * POUNCE_SPEED, POUNCE_RANGE / POUNCE_SPEED, 0.1)
			if mine:
				local.play_gesture(&"pounce", 0.8)
				local.push_view(Vector3(-1.4, 0.0, 0.0))
		Abilities.Action.CLOUD:
			me.statuses[&"blood_cloud"] = CLOUD_SECONDS
			if mine:
				local.play_gesture(&"cloud", 0.45)
		Abilities.Action.FEAST:
			me.statuses[&"feast"] = FEAST_WINDUP + 0.25
			if mine:
				local.play_gesture(&"feast", 0.9)


## The claws are paid with health, so they are refused when that would kill him.
func validate(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float, slack := 4.0) -> bool:
	match action:
		Abilities.Action.CLAWS:
			return fighter.health > CLAWS_COST
		Abilities.Action.FEAST:
			return _feast_target(fighter, at, yaw, pitch, slack) != null
	return true


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	_end_cloud.rpc(fighter.id)
	match action:
		Abilities.Action.POUNCE:
			_pounced.rpc(fighter.id, Melee.aim_direction(yaw, pitch))
			return
		Abilities.Action.FEAST:
			var victim := _feast_target(fighter, at, yaw, pitch, 4.0)
			_feasts.append({"fighter": fighter, "victim": victim, "left": FEAST_WINDUP})
			_feast_starts.rpc(fighter.id, victim.id)
			return
		Abilities.Action.CLAWS:
			match_.mend(fighter, -CLAWS_COST)
			_spins.append({"fighter": fighter, "left": CLAWS_SECONDS, "struck": {}})
	super(fighter, action, at, yaw, pitch)
	if action == Abilities.Action.CLOUD and abilities.combos.take_bite(fighter):
		match_.mend(fighter, Combos.BITE_HEAL)


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, _target: Vector3) -> void:
	var elsewhere := not match_.simulates(fighter)
	match action:
		Abilities.Action.CLAWS:
			if elsewhere:
				fighter.statuses[&"claws"] = CLAWS_SECONDS
			abilities._attach(&"claw_circle", fighter, CLAWS_SECONDS, CLAWS_RADIUS, direction)
			abilities._sound(&"claw_circle", origin)
		Abilities.Action.CLOUD:
			fighter.statuses[&"blood_cloud"] = CLOUD_SECONDS
			_clouds[fighter.id] = abilities._attach(&"blood_cloud", fighter, CLOUD_SECONDS, CLOUD_RADIUS, direction)
			abilities._sound(&"blood_cloud", origin)


func modify(fighter: Fighter) -> void:
	fighter.sprint_scale = CLOUD_SPRINT if fighter.has_status(&"blood_cloud") else 1.0
	if fighter.has_status(&"feast"):
		fighter.speed_scale *= 0.5


func tick(delta: float) -> void:
	for id: int in _pounces.keys():
		var fighter: Fighter = match_.fighters.get(id)
		_pounces[id].left -= delta
		if fighter == null or not fighter.alive or fighter.is_disabled():
			# Thrown up or stunned in flight: that is the end of the leap.
			_pounces.erase(id)
			if fighter != null:
				_stop_pounce(fighter)
		elif match_.simulates(fighter):
			_brake_pounce(fighter)
	for id: int in _clouds.keys():
		var fighter: Fighter = match_.fighters.get(id)
		if not is_instance_valid(_clouds[id]):
			_clouds.erase(id)
		elif fighter == null or not fighter.has_status(&"blood_cloud"):
			_clouds[id].stop()
			_clouds.erase(id)


func host_tick(delta: float) -> void:
	for spin in _spins.duplicate():
		_run_spin(spin, delta)
	for id: int in _pounces.keys():
		_run_pounce(match_.fighters[id], _pounces[id])
	for feast in _feasts.duplicate():
		feast.left -= delta
		if feast.left <= 0.0:
			_feasts.erase(feast)
			_eat(feast)


func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z).normalized()


func _reaches(fighter: Fighter, victim: Fighter, reach: float) -> bool:
	return fighter.global_position.distance_to(victim.global_position) < reach \
			and _sees(fighter.global_position + Vector3.UP, victim.global_position)


#region Claw circle

func _run_spin(spin: Dictionary, delta: float) -> void:
	spin.left -= delta
	var fighter: Fighter = spin.fighter if is_instance_valid(spin.fighter) else null
	if fighter == null or not fighter.alive or fighter.is_disabled() or spin.left <= 0.0:
		_spins.erase(spin)
		return
	abilities.foxi.strike_area(fighter.global_position, CLAWS_RADIUS, fighter)
	for victim in _others(fighter):
		var offset := victim.global_position - fighter.global_position
		if spin.struck.has(victim.id) or victim.is_safe(match_.clock()) or absf(offset.y) > 2.0 \
				or Vector2(offset.x, offset.z).length() > CLAWS_RADIUS + Melee.BODY_RADIUS \
				or not _sees(fighter.global_position + Vector3.UP, victim.global_position):
			continue
		spin.struck[victim.id] = true
		match_.hurt(victim, fighter, CLAWS_DAMAGE, _flat(offset) * 3.0 + Vector3.UP * 1.5, true, "Pençe çemberi")
		match_.mend(fighter, CLAWS_HEAL)
		_blood_flows.rpc(victim.id, fighter.id, 0.8)

#endregion

#region Pounce

func _start_pounce(fighter: Fighter) -> void:
	var seconds := POUNCE_RANGE / POUNCE_SPEED
	_pounces[fighter.id] = {"left": seconds, "from": fighter.global_position}
	# Stays busy until the host has decided between a bite and a miss.
	fighter.statuses[&"pounce"] = seconds + 0.6


## Owner: stops next to whoever is in the way.
func _brake_pounce(fighter: Fighter) -> void:
	for other in _others(fighter):
		if fighter.global_position.distance_to(abilities._seen_position(other)) < POUNCE_STOP:
			fighter.stop_forced(0.1)


## Host: looks along the way since the last tick, so that nobody is skipped at this speed.
func _run_pounce(fighter: Fighter, pounce: Dictionary) -> void:
	var from: Vector3 = pounce.from
	var to := fighter.global_position
	pounce.from = to
	var best: Fighter = null
	var nearest := INF
	for victim in _others(fighter):
		if victim.is_safe(match_.clock()) or not _sees(to + Vector3.UP, victim.global_position):
			continue
		# The attacker aims at what is on screen, which is a little behind.
		for feet: Vector3 in [victim.global_position, abilities._seen_position(victim)]:
			var at := Geometry3D.get_closest_point_to_segment(feet, from, to)
			if at.distance_to(feet) < POUNCE_REACH and from.distance_to(at) < nearest:
				nearest = from.distance_to(at)
				best = victim
	if best != null:
		_pounce_lands.rpc(fighter.id, best.id)
		match_.hurt(best, fighter, POUNCE_DAMAGE, _flat(best.global_position - from) * 1.5, true, "Isırık")
		abilities.combos.bitten(fighter)
	elif pounce.left <= -POUNCE_SLACK:
		_pounce_misses.rpc(fighter.id)


func _stop_pounce(fighter: Fighter) -> void:
	fighter.statuses.erase(&"pounce")
	if match_.simulates(fighter):
		fighter.stop_forced(0.1)


@rpc("authority", "call_local", "reliable")
func _pounced(id: int, course: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	# The owner is already on the way.
	if not match_.simulates(fighter):
		_start_pounce(fighter)
	if fighter.model != null:
		fighter.model.play_gesture(&"pounce", 0.8)
	abilities._attach(&"blood_trail", fighter, POUNCE_RANGE / POUNCE_SPEED, 1.0, course)
	abilities._sound(&"pounce", abilities._seen_position(fighter))


@rpc("authority", "call_local", "reliable")
func _pounce_lands(id: int, victim_id: int) -> void:
	_pounces.erase(id)
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	_stop_pounce(fighter)
	if _is_mine(fighter):
		local.add_shake(0.8)
		local.push_view(Vector3(2.0, 0.0, 0.0))
	_show_bite(victim_id, id, 1.0)


@rpc("authority", "call_local", "reliable")
func _pounce_misses(id: int) -> void:
	_pounces.erase(id)
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	_stop_pounce(fighter)
	abilities._set_status(id, &"stun", POUNCE_MISS_STUN)
	if _is_mine(fighter):
		local.add_shake(0.5)
		local.push_view(Vector3(-2.4, 0.0, 1.2))

#endregion

#region Cloud

## A swing or another ability gives the hiding place away.
func _leave_cloud(fighter: Fighter) -> void:
	fighter.statuses.erase(&"blood_cloud")


@rpc("authority", "call_local", "reliable")
func _end_cloud(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		_leave_cloud(fighter)

#endregion

#region Feast

@rpc("authority", "call_local", "reliable")
func _feast_starts(id: int, victim_id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or victim == null:
		return
	fighter.statuses[&"feast"] = FEAST_WINDUP + 0.25
	if fighter.model != null:
		fighter.model.play_gesture(&"feast", 0.9)
	abilities._sound(&"feast_mark", abilities._seen_position(fighter))
	if victim.alive:
		victim.statuses[&"prey"] = FEAST_WINDUP + 0.1
		abilities._attach(&"blood_mark", victim, FEAST_WINDUP, 1.2, Vector3.FORWARD)


## Host: whoever reached cover during the windup escapes, and the ultimate is kept.
func _eat(feast: Dictionary) -> void:
	var fighter: Fighter = feast.fighter if is_instance_valid(feast.fighter) else null
	var victim: Fighter = feast.victim if is_instance_valid(feast.victim) else null
	if fighter == null or not fighter.alive:
		return
	if fighter.is_disabled() or victim == null or not victim.alive or victim.is_safe(match_.clock()) \
			or not _reaches(fighter, victim, FEAST_RANGE + 6.0):
		fighter.ultimate_charge = Abilities.ULTIMATE_COST[fighter.character] * Abilities.CHARGE_PER_POINT
		return
	var toward := _flat(victim.global_position - fighter.global_position)
	var near := fighter.global_position.distance_to(victim.global_position) < FEAST_NEAR
	var behind := near and toward.dot(Melee.aim_direction(victim.look_yaw, 0.0)) > 0.3
	_feasted.rpc(fighter.id, victim.id, near)
	var push := toward * 4.0 + Vector3.UP * 3.0
	if behind:
		match_.execute(victim, fighter, push, "Kan ziyafeti")
		abilities.combos.fed_from_behind(fighter)
		return
	var before := victim.health
	match_.hurt(victim, fighter, roundi(victim.stats.max_health * (FEAST_FRONT_SHARE if near else FEAST_FAR_SHARE)), push, false, "Kan ziyafeti")
	match_.mend(fighter, before - victim.health)


@rpc("authority", "call_local", "reliable")
func _feasted(id: int, victim_id: int, near: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	if _is_mine(fighter):
		local.add_shake(0.9)
		local.push_view(Vector3(1.6 if near else -1.6, 0.0, 0.0))
	_show_bite(victim_id, id, 1.6)

#endregion

#region Blood

@rpc("authority", "call_local", "reliable")
func _blood_flows(victim_id: int, id: int, size: float) -> void:
	_show_bite(victim_id, id, size)


## Blood bursts out of the victim and runs to Drak.
func _show_bite(victim_id: int, id: int, size: float) -> void:
	var victim: Fighter = match_.fighters.get(victim_id)
	var fighter: Fighter = match_.fighters.get(id)
	if victim == null or fighter == null:
		return
	var from := abilities._seen_position(victim) + Vector3.UP * 1.1
	var stream: Node3D = abilities.EFFECTS[&"blood_drain"].instantiate()
	match_.add_child(stream)
	stream.global_position = from
	stream.follow(fighter.visual if fighter.visual != null else fighter as Node3D,
			Vector3(0.0, 1.1 if fighter.visual != null else 0.9, 0.0))
	stream.play(0.0, size)
	abilities._sound(&"blood_drain", from)

#endregion
