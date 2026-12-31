class_name ZappiKit
extends AbilityKit
## Lightning cat. Electric orb that slows (C), dash through enemies that charges them (Q), lightning from
## the sky (E) and a flight as lightning to the wall and back (X). The combos are in Combos.

const ORB_SPEED := 27.0
const ORB_GRAVITY := 20.0
const ORB_RADIUS := 3.5
const ORB_DAMAGE := 15
const ORB_SLOW := 2.5
## Distance to a body at which the orb bursts in flight.
const ORB_TOUCH := 0.45
const ORB_MAX_AGE := 3.0

const DASH_RANGE := 10.0
const DASH_SPEED := 62.0
## Distance to the line of the dash at which somebody is hit.
const DASH_WIDTH := 1.3
const DASH_DAMAGE := 15
## Share of the speed that is left afterwards, about a sprint.
const DASH_EXIT := 0.21
const CHARGED_SECONDS := 3.0

const THUNDER_RANGE := 35.0
const THUNDER_DELAY := 0.5
const THUNDER_RADIUS := 3.0
## The one that finds a charged enemy at once.
const ROD_RADIUS := 2.4
const THUNDER_HEIGHT := 12.0
const THUNDER_DAMAGE := 35
## Angles around the crosshair in which an enemy, or a charged one, is marked himself.
const THUNDER_AIM := 3.0
const THUNDER_LOCK := 9.0

const BOLT_WINDUP := 0.35
const BOLT_SPEED := 48.0
## He flies until he hits a wall, however far it is. Only without any wall he turns round after OPEN_RANGE.
const BOLT_RANGE := 250.0
const OPEN_RANGE := 45.0
const BOLT_RADIUS := 2.5
## The flying body: a capsule around the point of the path. Steps lower than
## its clearance do not stop it.
const BODY_MIDDLE := 1.05
const BODY_CLEARANCE := 0.5
const BODY_WIDTH := 0.35
const BODY_HEIGHT := 1.1
const CAST_PIECE := 4.0
## The shown body stays on the course this long after the end, until the snapshots have caught up.
const RIDE_SETTLE := 0.28
const BOLT_DAMAGE := 35
const BOLT_SLOW := 1.5

## Every peer: flying orbs {id, owner, at, speed, age, effect}.
var _orbs: Array[Dictionary] = []
var _next_orb := 1
## Host: running dashes by fighter id {left, start, from, struck}.
var _dashes: Dictionary[int, Dictionary] = {}
## Host: lightning on its way {fighter, at, left}.
var _strikes: Array[Dictionary] = []
## Every peer: fighters who fly as lightning {owner, life, path, length, gone, effect, struck}; `struck` has one
## list per way.
var _bolts: Array[Dictionary] = []
## Host: end of the time in which a victim, by [owner, victim], is slowed by the orb or charged by the dash.
var _soaked: Dictionary[Vector2i, float] = {}
var _charged: Dictionary[Vector2i, float] = {}
## Every peer: sparks around charged fighters.
var _sparks: Dictionary[int, Node3D] = {}


func _ready() -> void:
	# A new life begins without the charge of the last one.
	match_.fighter_died.connect(func(victim: Fighter, _attacker: Fighter) -> void:
		for marks: Dictionary[Vector2i, float] in [_soaked, _charged]:
			for key: Vector2i in marks.keys():
				if key.y == victim.id:
					marks.erase(key))


func clear() -> void:
	for flying: Dictionary in _orbs + _bolts:
		if is_instance_valid(flying.effect):
			flying.effect.queue_free()
	_orbs.clear()
	_bolts.clear()
	_dashes.clear()
	_strikes.clear()
	_soaked.clear()
	_charged.clear()
	for sparks: Variant in _sparks.values():
		if is_instance_valid(sparks):
			sparks.queue_free()
	_sparks.clear()


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	match action:
		Abilities.Action.ORB:
			if mine:
				local.play_gesture(&"orb", 0.45)
				local.push_view(Vector3(-0.8, 0.0, 0.0))
		Abilities.Action.SPARK:
			var course := Melee.aim_direction(me.look_yaw, me.look_pitch)
			if me.is_on_floor() and course.y < 0.0:
				course = Vector3(course.x, 0.0, course.z).normalized()
			me.statuses[&"spark"] = DASH_RANGE / DASH_SPEED
			me.force_move(course * DASH_SPEED, DASH_RANGE / DASH_SPEED, DASH_EXIT)
			if mine:
				local.play_gesture(&"spark", 0.34)
				local.push_view(Vector3(-1.2, 0.0, 0.0))
				local.add_shake(0.35)
		Abilities.Action.THUNDER:
			if mine:
				local.play_gesture(&"thunder", 0.5)
		Abilities.Action.BOUNCE:
			me.statuses[&"bolt"] = BOLT_WINDUP + 0.2
			abilities.queue(me, action, BOLT_WINDUP, false, 0.0)
			if mine:
				# Stays in the thrust until the flight is over.
				local.play_gesture(&"bounce", 0.75, [], 0.46)


func finish(me: Fighter, _action: int) -> void:
	if _is_mine(me):
		local.add_shake(0.7)
		local.push_view(Vector3(2.0, 0.0, 0.0))
	if me.brain != null:
		_release_bolt(me, me.global_position, me.look_yaw, me.look_pitch)
	else:
		if not multiplayer.is_server():
			# Leaves at once; the host computes the same course.
			_start_bolt(me, _course(me.global_position, me.look_yaw, me.look_pitch))
		_request_bolt.rpc_id(1, me.global_position, me.look_yaw, me.look_pitch)


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	match action:
		Abilities.Action.ORB:
			var eye := at + Vector3.UP * Match.EYE_HEIGHT
			_orb_flies.rpc(fighter.id, _next_orb, eye, Melee.aim_direction(yaw, pitch))
			_next_orb += 1
			return
		Abilities.Action.SPARK:
			_dashes[fighter.id] = {"left": DASH_RANGE / DASH_SPEED + (0.05 if match_.simulates(fighter) else 0.16),
					"start": at, "from": at, "struck": {}}
		Abilities.Action.THUNDER:
			var charged := _charged_target(fighter, at, yaw, pitch)
			var spot := charged.global_position if charged != null else _mark(fighter, at, yaw, pitch)
			abilities._perform.rpc(fighter.id, action, at, Melee.aim_direction(yaw, 0.0), spot)
			if charged != null:
				_strike(fighter, spot, ROD_RADIUS)
			else:
				_strikes.append({"fighter": fighter, "at": spot, "left": THUNDER_DELAY})
				_marked.rpc(spot)
			return
	super(fighter, action, at, yaw, pitch)


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, _target: Vector3) -> void:
	var elsewhere := not match_.simulates(fighter)
	match action:
		Abilities.Action.SPARK:
			if elsewhere:
				fighter.statuses[&"spark"] = DASH_RANGE / DASH_SPEED
			abilities._attach(&"spark_trail", fighter, DASH_RANGE / DASH_SPEED + 0.1, 1.0, direction)
			abilities._sound(&"zap_dash", origin)
		Abilities.Action.BOUNCE:
			if elsewhere:
				fighter.statuses[&"bolt"] = BOLT_WINDUP + 0.2
			abilities._sound(&"bolt_charge", origin)


func modify(fighter: Fighter) -> void:
	if fighter.has_status(&"bolt"):
		fighter.speed_scale *= 0.5


func tick(delta: float) -> void:
	for orb in _orbs.duplicate():
		_fly_orb(orb, delta)
	for bolt in _bolts.duplicate():
		_fly_bolt(bolt, delta)
	for fighter: Fighter in match_.fighters.values():
		fighter.ride_left = maxf(fighter.ride_left - delta, 0.0)
		_show_charge(fighter)


func host_tick(delta: float) -> void:
	for id: int in _dashes.keys():
		_run_dash(id, delta)
	for strike in _strikes.duplicate():
		strike.left -= delta
		if strike.left <= 0.0:
			_strikes.erase(strike)
			if is_instance_valid(strike.fighter):
				_strike(strike.fighter, strike.at, THUNDER_RADIUS)


func _slow(victim: Fighter, seconds: float) -> void:
	if victim.alive and victim.statuses.get(&"slow", 0.0) < seconds:
		abilities._set_status.rpc(victim.id, &"slow", seconds)


## Closest distance between a flight line and the body of a fighter, and the point on the line.
func _distance_to_body(from: Vector3, to: Vector3, feet: Vector3) -> Array:
	var low := feet + Vector3.UP * 0.4
	var near := Geometry3D.get_closest_points_between_segments(from, to, low, low + Vector3.UP)
	return [near[0].distance_to(near[1]), near[0]]


#region Orb

@rpc("authority", "call_local", "reliable")
func _orb_flies(owner_id: int, orb_id: int, eye: Vector3, direction: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(owner_id)
	if fighter == null:
		return
	if fighter.model != null:
		fighter.model.play_gesture(&"orb", 0.45)
	var effect: Node3D = abilities.EFFECTS[&"electric_orb"].instantiate()
	match_.add_child(effect)
	effect.global_position = eye + direction * 0.4 + Vector3.DOWN * 0.15
	effect.play(ORB_MAX_AGE, 0.34)
	_orbs.append({"id": orb_id, "owner": owner_id, "at": eye, "speed": direction * ORB_SPEED + Vector3.UP * 2.5, "age": 0.0,
			"effect": effect})
	abilities._sound(&"zap_orb", eye)


func _fly_orb(orb: Dictionary, delta: float) -> void:
	orb.age += delta
	var before: Vector3 = orb.at
	orb.speed += Vector3.DOWN * ORB_GRAVITY * delta
	orb.at += orb.speed * delta
	orb.effect.global_position = orb.at
	if not multiplayer.is_server():
		# The host decides where it bursts; without news it is gone.
		if orb.age > ORB_MAX_AGE + 0.5:
			_drop_orb(orb)
		return
	var fighter: Fighter = match_.fighters.get(orb.owner)
	if fighter == null or orb.age > ORB_MAX_AGE:
		_orb_bursts.rpc(orb.id, orb.at)
		return
	var wall := abilities._ray(before, orb.at)
	var end: Vector3 = orb.at if wall.is_empty() else wall.position
	var hit := not wall.is_empty() or abilities.foxi.strike_line(before, end, ORB_TOUCH, fighter)
	for victim in _others(fighter):
		var near := _distance_to_body(before, end, victim.global_position)
		if not victim.is_safe(match_.clock()) and near[0] < ORB_TOUCH + Melee.BODY_RADIUS:
			hit = true
			end = near[1]
	if hit:
		_burst(orb, fighter, end if wall.is_empty() else end + wall.normal * 0.15)


func _burst(orb: Dictionary, fighter: Fighter, at: Vector3) -> void:
	_orb_bursts.rpc(orb.id, at)
	abilities.foxi.strike_area(at, ORB_RADIUS, fighter)
	for victim in _others(fighter):
		var chest := victim.global_position + Vector3.UP * 0.9
		if victim.is_safe(match_.clock()) or chest.distance_to(at) > ORB_RADIUS + Melee.BODY_RADIUS \
				or not _sees(at, victim.global_position):
			continue
		var away := Vector3(chest.x - at.x, 0.0, chest.z - at.z).normalized()
		match_.hurt(victim, fighter, ORB_DAMAGE, away * 1.5 + Vector3.UP, true, "Elektrik topu")
		if victim.alive:
			_slow(victim, ORB_SLOW)
			_soaked[Vector2i(fighter.id, victim.id)] = match_.clock() + ORB_SLOW
			abilities.combos.soaked(fighter)


@rpc("authority", "call_local", "reliable")
func _orb_bursts(orb_id: int, at: Vector3) -> void:
	for orb in _orbs.duplicate():
		if orb.id == orb_id:
			_drop_orb(orb)
	abilities._effect(&"orb_burst", at, Vector3.FORWARD, 0.0, ORB_RADIUS)
	abilities._sound(&"zap_burst", at)
	_rumble(at, 0.5)


func _drop_orb(orb: Dictionary) -> void:
	_orbs.erase(orb)
	if is_instance_valid(orb.effect):
		orb.effect.queue_free()

#endregion

#region Dash

## Looks along the way since the last tick, so that nobody is skipped at this speed.
func _run_dash(id: int, delta: float) -> void:
	var dash := _dashes[id]
	var fighter: Fighter = match_.fighters.get(id)
	dash.left -= delta
	if fighter == null or not fighter.alive or dash.left <= 0.0:
		_dashes.erase(id)
		return
	var from: Vector3 = dash.from
	var to := fighter.global_position
	dash.from = to
	abilities.foxi.strike_line(from + Vector3.UP, to + Vector3.UP, DASH_WIDTH, fighter)
	for victim in _others(fighter):
		if dash.struck.has(victim.id) or victim.is_safe(match_.clock()):
			continue
		# The attacker aims at what is on screen, which is a little behind.
		for feet: Vector3 in [victim.global_position, abilities._seen_position(victim)]:
			var at := Geometry3D.get_closest_point_to_segment(feet, from, to)
			if at.distance_to(feet) < DASH_WIDTH and at.distance_to(dash.start) < DASH_RANGE + 1.0 \
					and _sees(at + Vector3.UP, victim.global_position):
				dash.struck[victim.id] = true
				_shock(fighter, victim, to - from)
				break


func _shock(fighter: Fighter, victim: Fighter, course: Vector3) -> void:
	var key := Vector2i(fighter.id, victim.id)
	match_.hurt(victim, fighter, DASH_DAMAGE, course.normalized() * 1.0, true, "Kıvılcım")
	if _soaked.get(key, 0.0) > match_.clock():
		abilities.combos.conducted(fighter, victim)
	if victim.alive:
		_charged[key] = match_.clock() + CHARGED_SECONDS
		abilities._set_status.rpc(victim.id, &"charged", CHARGED_SECONDS)
		abilities.combos.charged(fighter)


func is_charged(fighter: Fighter, victim: Fighter) -> bool:
	return _charged.get(Vector2i(fighter.id, victim.id), 0.0) > match_.clock()


func _show_charge(fighter: Fighter) -> void:
	var sparks: Variant = _sparks.get(fighter.id)
	if fighter.has_status(&"charged") and fighter.alive and not _is_mine(fighter):
		if not is_instance_valid(sparks):
			_sparks[fighter.id] = abilities._attach(&"charged", fighter, 60.0, 1.0, Vector3.FORWARD)
	elif is_instance_valid(sparks):
		sparks.stop()
		_sparks.erase(fighter.id)
	elif sparks != null:
		_sparks.erase(fighter.id)

#endregion

#region Lightning

## The charged enemy next to the crosshair, whom the lightning finds at once.
func _charged_target(fighter: Fighter, at: Vector3, yaw: float, pitch: float) -> Fighter:
	if not abilities.combos.enabled:
		return null
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(yaw, pitch)
	var best: Fighter = null
	var least := deg_to_rad(THUNDER_LOCK)
	for victim in _others(fighter):
		var chest := abilities._seen_position(victim) + Vector3.UP * 0.9
		var off := aim.angle_to(chest - eye) - atan2(Melee.BODY_RADIUS, eye.distance_to(chest))
		if off < least and is_charged(fighter, victim) and not victim.is_safe(match_.clock()) \
				and eye.distance_to(chest) < THUNDER_RANGE and _sees(eye, victim.global_position):
			least = off
			best = victim
	return best


## Floor under the crosshair, or under the enemy who stands in it.
func _mark(fighter: Fighter, at: Vector3, yaw: float, pitch: float) -> Vector3:
	var victim := abilities.drak.pick_target(fighter, at, yaw, pitch, THUNDER_RANGE, THUNDER_AIM)
	var above: Vector3
	if victim != null and not victim.has_status(&"vanished"):
		above = victim.global_position + Vector3.UP * 0.5
	else:
		var eye := at + Vector3.UP * Match.EYE_HEIGHT
		var aim := Melee.aim_direction(yaw, pitch)
		var hit := abilities._ray(eye, eye + aim * THUNDER_RANGE)
		if not hit.is_empty() and hit.normal.y > 0.7:
			return hit.position
		above = eye + aim * THUNDER_RANGE if hit.is_empty() else hit.position + hit.normal * 0.6
	var ground := abilities._ray(above, above + Vector3.DOWN * 40.0)
	return above if ground.is_empty() else ground.position


func _strike(fighter: Fighter, at: Vector3, radius: float) -> void:
	_struck.rpc(at, radius)
	abilities.foxi.strike_area(at, radius, fighter)
	for victim in _others(fighter):
		var offset := victim.global_position - at
		if victim.is_safe(match_.clock()) or offset.y < -1.5 or offset.y > THUNDER_HEIGHT \
				or Vector2(offset.x, offset.z).length() > radius + Melee.BODY_RADIUS \
				or not _sees(at + Vector3.UP, victim.global_position):
			continue
		var damage := THUNDER_DAMAGE
		if is_charged(fighter, victim) and abilities.combos.enabled:
			damage = Combos.ROD_DAMAGE
			_charged.erase(Vector2i(fighter.id, victim.id))
			_discharged.rpc(victim.id)
			abilities.combos.discharged(fighter)
		match_.hurt(victim, fighter, damage, Vector3(offset.x, 0.0, offset.z).normalized() * 2.0 + Vector3.UP * 3.0, true, "Yıldırım")


@rpc("authority", "call_local", "reliable")
func _marked(at: Vector3) -> void:
	abilities._effect(&"thunder_mark", at + Vector3.UP * 0.03, Vector3.FORWARD, THUNDER_DELAY, THUNDER_RADIUS)
	abilities._sound(&"thunder_mark", at)


@rpc("authority", "call_local", "reliable")
func _struck(at: Vector3, radius: float) -> void:
	abilities._effect(&"thunder_strike", at + Vector3.UP * 0.03, Vector3.FORWARD, 0.0, radius)
	abilities._sound(&"thunder", at)
	_rumble(at, 0.8)


@rpc("authority", "call_local", "reliable")
func _discharged(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"charged")


func _rumble(at: Vector3, strength: float) -> void:
	var me := match_.local_fighter()
	if me != null:
		var near := 1.0 - me.global_position.distance_to(at) / 24.0
		if near > 0.0:
			local.add_shake(strength * near)

#endregion

#region Flight as lightning

@rpc("any_peer", "call_local", "reliable")
func _request_bolt(at: Vector3, yaw: float, pitch: float) -> void:
	var fighter := _sender()
	if fighter == null or fighter.character != 6 or not fighter.alive or not fighter.has_status(&"bolt") \
			or not (Match.is_sane(at) and is_finite(yaw) and is_finite(pitch)):
		return
	at = match_.claimed_place(fighter, at)
	_release_bolt(fighter, at, yaw, pitch)


func _release_bolt(fighter: Fighter, at: Vector3, yaw: float, pitch: float) -> void:
	# One flight per ultimate, however often a client asks.
	if match_.clock() < fighter.get_meta("next_bolt", 0.0):
		return
	fighter.set_meta("next_bolt", match_.clock() + BOLT_WINDUP)
	_bolt_flies.rpc(fighter.id, _course(at, yaw, pitch))


func _course(feet: Vector3, yaw: float, pitch: float) -> PackedVector3Array:
	return trace_path(feet + Vector3.UP * BODY_MIDDLE, Melee.aim_direction(yaw, pitch), Melee.aim_direction(yaw, 0.0))


## Way of the body to the first wall. Floors and ceilings do not stop it, it slides along them.
func trace_path(from: Vector3, direction: Vector3, forward: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array([from])
	var way := direction
	var left := BOLT_RANGE
	var walled := false
	for i in 8:
		var hit := _cast_body(from, way, left)
		if hit.is_empty():
			path.append(from + way * left)
			break
		var normal: Vector3 = hit.normal
		var is_floor := normal.y > 0.7
		var margin := BODY_CLEARANCE / maxf(-way.dot(normal), 0.05) if is_floor else 0.05
		var run := maxf(hit.distance - margin, 0.0)
		from += way * run
		left -= run
		path.append(from)
		# A wall that is only grazed does not stop it either.
		if left < 0.5 or absf(normal.y) < 0.7 and way.dot(normal) < -0.3:
			walled = true
			break
		way = way.slide(normal)
		way = way.normalized() if way.length() > 0.15 else forward.slide(normal).normalized()
	var inside := _within_map(path)
	# The border of the map lies just in front of its walls.
	if walled and FlightPath.length(inside) > FlightPath.length(path) - 1.5:
		return inside
	return _shorten(inside, OPEN_RANGE)


static func _shorten(path: PackedVector3Array, most: float) -> PackedVector3Array:
	var short := PackedVector3Array([path[0]])
	for i in path.size() - 1:
		var step := path[i].distance_to(path[i + 1])
		if step >= most:
			short.append(path[i].move_toward(path[i + 1], most))
			break
		most -= step
		short.append(path[i + 1])
	return short


## First contact of the body on its way: {distance, normal}, or empty.
func _cast_body(from: Vector3, way: Vector3, distance: float) -> Dictionary:
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_WIDTH
	shape.height = BODY_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Melee.WORLD_MASK
	query.margin = 0.0
	var space := match_.get_world_3d().direct_space_state
	# The engine splits a motion into 256 parts at most, so a long one is looked at in pieces.
	var gone := 0.0
	while gone < distance:
		var piece := minf(CAST_PIECE, distance - gone)
		query.transform.origin = from + way * gone
		query.motion = way * piece
		var free := space.cast_motion(query)
		if free[1] < 1.0:
			query.transform.origin = from + way * (gone + piece * free[1])
			query.motion = Vector3.ZERO
			query.margin = 0.03
			var touch := space.get_rest_info(query)
			return {"distance": gone + piece * free[0], "normal": touch.normal if not touch.is_empty() else -way}
		gone += piece
	return {}


## Cuts the way where the map ends to the sides or below. The ceiling for flyers does not count.
func _within_map(path: PackedVector3Array) -> PackedVector3Array:
	var map := match_.arena.map
	var cut := PackedVector3Array([path[0]])
	for i in path.size() - 1:
		var steps := maxi(ceili(path[i].distance_to(path[i + 1]) / 0.5), 1)
		for step in range(1, steps + 1):
			var at := path[i].lerp(path[i + 1], float(step) / steps)
			var flat := Vector3(at.x, 0.0, at.z)
			if at.y < map.kill_height + 4.0 or map.keep_inside(flat).distance_to(flat) > 0.01:
				cut.append(path[i].lerp(path[i + 1], float(step - 1) / steps))
				return cut
		cut.append(path[i + 1])
	return cut


@rpc("authority", "call_local", "reliable")
func _bolt_flies(id: int, path: PackedVector3Array) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive or path.size() < 2 or _is_mine(fighter) and not multiplayer.is_server():
		return
	_start_bolt(fighter, path)


func _start_bolt(fighter: Fighter, path: PackedVector3Array) -> void:
	var length := FlightPath.length(path)
	var seconds := 2.0 * length / BOLT_SPEED
	fighter.statuses.erase(&"bolt")
	fighter.statuses[&"ride"] = seconds + 0.1
	if match_.simulates(fighter):
		fighter.start_ride()
	if fighter.model != null:
		fighter.model.play_gesture(&"ride", seconds + 0.12)
	var effect: Node3D = abilities.EFFECTS[&"bounce_bolt"].instantiate()
	match_.add_child(effect)
	effect.global_position = path[0]
	effect.follow(path, _through_eyes(fighter))
	effect.play(maxf(seconds, 0.05), BOLT_RADIUS)
	_bolts.append({"owner": fighter.id, "life": fighter.life, "path": path, "length": length, "gone": 0.0, "effect": effect,
			"struck": [{}, {}]})
	abilities._sound(&"big_bolt", path[0])


func _fly_bolt(bolt: Dictionary, delta: float) -> void:
	var fighter: Fighter = match_.fighters.get(bolt.owner)
	var mine := fighter != null and match_.simulates(fighter)
	if fighter == null or not fighter.alive or fighter.life != bolt.life or mine and not fighter.is_riding():
		_bolts.erase(bolt)
		bolt.effect.stop()
		return
	var length: float = bolt.length
	var before: float = bolt.gone
	var after := minf(before + BOLT_SPEED * delta, length * 2.0)
	bolt.gone = after
	if before < length:
		_sweep(bolt, 0, before, minf(after, length))
	if before < length and after >= length:
		var wall := FlightPath.along(bolt.path, length)
		abilities._effect(&"orb_burst", wall, Vector3.FORWARD, 0.0, BOLT_RADIUS)
		abilities._sound(&"thunder", wall)
		_rumble(wall, 0.7)
		if _is_mine(fighter):
			local.add_shake(0.9)
			local.push_view(Vector3(3.0, 0.0, 1.0))
	if after > length:
		_sweep(bolt, 1, 2.0 * length - maxf(before, length), 2.0 * length - after)
	var at := FlightPath.along(bolt.path, after if after < length else 2.0 * length - after)
	var way := at - (bolt.effect as Node3D).global_position
	if way.length() > 0.02:
		bolt.effect.global_basis = Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT)
		if Vector2(way.x, way.z).length() > 0.02:
			fighter.ride_yaw = atan2(-way.x, -way.z)
	bolt.effect.global_position = at
	bolt.effect.gone = after
	var feet := at + Vector3.DOWN * BODY_MIDDLE
	fighter.ride_at = feet
	fighter.ride_left = RIDE_SETTLE
	if mine:
		fighter.global_position = feet
		fighter.velocity = way / maxf(delta, 0.001)
	if after >= length * 2.0:
		# The trail fades by itself.
		_bolts.erase(bolt)
		fighter.statuses.erase(&"ride")
		if mine:
			fighter.end_ride()
		if _is_mine(fighter):
			local.release_gesture()
			local.add_shake(0.4)


## Host: hits everyone between two places of the way, once in each direction.
func _sweep(bolt: Dictionary, leg: int, from_distance: float, to_distance: float) -> void:
	var fighter: Fighter = match_.fighters.get(bolt.owner)
	if not multiplayer.is_server() or match_.over or fighter == null:
		return
	var from := FlightPath.along(bolt.path, from_distance)
	var to := FlightPath.along(bolt.path, to_distance)
	abilities.foxi.strike_line(from, to, BOLT_RADIUS, fighter)
	for victim in _others(fighter):
		var near := _distance_to_body(from, to, victim.global_position)
		if bolt.struck[leg].has(victim.id) or victim.is_safe(match_.clock()) \
				or near[0] > BOLT_RADIUS + Melee.BODY_RADIUS or not _sees(near[1], victim.global_position):
			continue
		bolt.struck[leg][victim.id] = true
		if leg == 1 and bolt.struck[0].has(victim.id):
			abilities.combos.short_circuited(fighter, victim)
		match_.hurt(victim, fighter, BOLT_DAMAGE, (to - from).normalized() * 4.0 + Vector3.UP * 2.0, false, "Seken şimşek")
		_slow(victim, BOLT_SLOW)

#endregion


## Chooses for a bot; returns the seconds until its next choice.
func play_bot(bot: Fighter, nearest: float) -> float:
	for victim in _others(bot):
		if is_charged(bot, victim) and abilities.use(bot, 2):
			return 0.6
	for victim in _others(bot):
		if _soaked.get(Vector2i(bot.id, victim.id), 0.0) > match_.clock() \
				and abilities.drak.pick_target(bot, bot.global_position, bot.look_yaw, bot.look_pitch, DASH_RANGE, 10.0) != null \
				and abilities.use(bot, 1):
			return 0.4
	if abilities.drak.pick_target(bot, bot.global_position, bot.look_yaw, bot.look_pitch, 22.0, 9.0) == null:
		# Waits for a clear line.
		return 0.3
	if abilities.use(bot, Abilities.ULTIMATE) or abilities.use(bot, 0):
		return 0.6
	if nearest < DASH_RANGE - 1.0 and abilities.use(bot, 1):
		return 0.5
	abilities.use(bot, 2)
	return randf_range(2.0, 4.0)
