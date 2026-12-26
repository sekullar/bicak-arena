class_name FoxiKit
extends AbilityKit
## Decoy (C), vanish (Q), chain hook (E, held to aim) and shadow dance (X).

const SMOKE_SECONDS := 1.6
const MARK_SECONDS := 3.0

const VANISH_SECONDS := 3.0
const VANISH_SPEED := 1.15
const AMBUSH_DAMAGE := 1.4
## The heavy attack out of invisibility: from any side, and into the back.
const AMBUSH_HEAVY := 1.5
const AMBUSH_HEAVY_BEHIND := 1.8
## Bots only notice a vanished Foxi this close.
const VANISH_NOTICE := 3.5

const HOOK_WINDUP := 0.2
const HOOK_MAX_HOLD := 4.0
const HOOK_RANGE := 26.0
const HOOK_SPEED := 75.0
const HOOK_WIDTH := 0.55
const HOOK_DAMAGE := 20
const HOOK_PULL_SPEED := 36.0

const SHADOW_RANGE := 25.0
const SHADOW_ANGLE := 55.0
const SHADOW_TARGETS := 4
const SHADOW_WINDUP := 0.6
const SHADOW_GAP := 0.18
const SHADOW_DAMAGE := 45

var decoys: Array[Decoy] = []
var _next_decoy := 1
## Flying and pulling chains: {fighter, victim, point, age, travel, pulled, effect}.
var _chains: Array[Dictionary] = []
## Host: running ultimates: {fighter, victims, left}.
var _dances: Array[Dictionary] = []


func _ready() -> void:
	match_.fighter_attacked.connect(_on_attacked)
	match_.swing_resolved.connect(_on_swing)
	match_.decoy_contact = _touches_decoy
	match_.decoys = decoys


func clear() -> void:
	for decoy in decoys:
		decoy.queue_free()
	decoys.clear()
	for chain: Dictionary in _chains.duplicate():
		_drop_chain(chain)
		if is_instance_valid(chain.effect):
			chain.effect.queue_free()
	_dances.clear()


func can_use(me: Fighter, action: int) -> bool:
	return action != Abilities.Action.SHADOW \
			or not shadow_targets(me, me.global_position, me.look_yaw, me.look_pitch).is_empty()


func begin(me: Fighter, action: int, hold: bool) -> void:
	match action:
		Abilities.Action.DECOY:
			if _is_mine(me):
				local.play_gesture(&"decoy", 0.5)
		Abilities.Action.VANISH:
			if _is_mine(me):
				local.play_gesture(&"vanish", 0.45)
		Abilities.Action.HOOK:
			me.statuses[&"aim"] = HOOK_WINDUP + HOOK_MAX_HOLD + 1.0
			abilities.queue(me, action, HOOK_WINDUP, hold, HOOK_MAX_HOLD)
			if _is_mine(me):
				local.play_gesture(&"hook", 0.6, [], HOOK_WINDUP)
		Abilities.Action.SHADOW:
			if _is_mine(me):
				local.play_gesture(&"shadow", 0.8)


func finish(me: Fighter, _action: int) -> void:
	me.statuses.erase(&"aim")
	if _is_mine(me):
		local.release_gesture()
		local.push_view(Vector3(-1.0, 0.0, 0.6))
	if me.brain != null:
		_throw_hook(me, me.global_position, me.look_yaw, me.look_pitch)
	else:
		_request_hook.rpc_id(1, me.global_position, me.look_yaw, me.look_pitch)


func validate(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> bool:
	return action != Abilities.Action.SHADOW or not shadow_targets(fighter, at, yaw, pitch).is_empty()


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	if action == Abilities.Action.SHADOW:
		var ids := PackedInt32Array()
		var victims := shadow_targets(fighter, at, yaw, pitch)
		for victim in victims:
			ids.append(victim.id)
		_dances.append({"fighter": fighter, "victims": victims, "left": SHADOW_WINDUP, "started": false})
		_mark_shadows.rpc(fighter.id, ids)
		return
	var target := Vector3.ZERO
	if action == Abilities.Action.DECOY:
		target.x = _next_decoy
		_next_decoy += 1
	abilities._perform.rpc(fighter.id, action, at, Melee.aim_direction(yaw, 0.0), target)


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, target: Vector3) -> void:
	match action:
		Abilities.Action.DECOY:
			for old: Decoy in decoys.duplicate():
				if old.owner_id == fighter.id:
					_remove_decoy(old)
			var decoy := Decoy.new()
			decoy.id = roundi(target.x)
			decoy.owner_id = fighter.id
			decoy.direction = direction
			match_.add_child(decoy)
			decoy.global_position = origin + Vector3.UP * 0.05
			decoy.rotation.y = atan2(-direction.x, -direction.z)
			decoy.reset_physics_interpolation()
			decoy.dress(fighter)
			decoys.append(decoy)
			abilities._sound(&"smoke", origin)
		Abilities.Action.VANISH:
			fighter.statuses[&"vanished"] = VANISH_SECONDS
			if not _through_eyes(fighter):
				abilities._effect(&"vanish_puff", abilities._seen_position(fighter), direction, 0.0, 1.0)
			abilities._sound(&"smoke", origin)
		Abilities.Action.HOOK:
			if not match_.simulates(fighter):
				fighter.statuses[&"aim"] = HOOK_WINDUP + HOOK_MAX_HOLD + 1.0
			abilities._sound(&"chain_spin", origin)


func modify(fighter: Fighter) -> void:
	if fighter.has_status(&"vanished"):
		fighter.speed_scale *= VANISH_SPEED
	if fighter.has_status(&"aim"):
		fighter.speed_scale *= 0.8
	if fighter.has_status(&"shadow"):
		fighter.speed_scale = 0.0


func tick(delta: float) -> void:
	for decoy: Decoy in decoys.duplicate():
		decoy.advance(delta)
		var source: Fighter = match_.fighters.get(decoy.owner_id)
		if decoy.age >= Decoy.LIFETIME or source == null or not source.alive \
				or decoy.global_position.y < match_.arena.map.kill_height:
			_remove_decoy(decoy)
	for fighter: Fighter in match_.fighters.values():
		if fighter.has_status(&"caught"):
			fighter.statuses.erase(&"vanished")
		_show_vanished(fighter)
	_run_chains(delta)


func host_tick(delta: float) -> void:
	for dance in _dances.duplicate():
		dance.left -= delta
		if dance.left <= 0.0:
			_step_dance(dance)


#region Vanish

func _show_vanished(fighter: Fighter) -> void:
	var on := fighter.has_status(&"vanished")
	if fighter.get_meta("vanished", false) != on:
		fighter.set_meta("vanished", on)
		if not on and fighter.alive and not _through_eyes(fighter):
			abilities._effect(&"vanish_puff", abilities._seen_position(fighter), Vector3.FORWARD, 0.0, 1.0)
	if fighter.model != null:
		fighter.model.set_cloaked(on)
		fighter.tag.visible = not on
	elif _is_mine(fighter):
		local.set_faded(on or fighter.has_status(&"phase"))


static func ambush_scale(heavy: bool, from_behind: bool) -> float:
	if heavy:
		return AMBUSH_HEAVY_BEHIND if from_behind else AMBUSH_HEAVY
	return AMBUSH_DAMAGE if from_behind else 1.0


## A swing ends the disguise; the host remembers it for the damage.
func _on_attacked(fighter: Fighter, _heavy: bool) -> void:
	fighter.ambush = fighter.has_status(&"vanished")
	fighter.statuses.erase(&"vanished")

#endregion

#region Decoy

func _remove_decoy(decoy: Decoy) -> void:
	abilities._effect(&"vanish_puff", decoy.global_position, decoy.direction, 0.0, 1.0)
	decoys.erase(decoy)
	decoy.queue_free()


func _touches_decoy(attacker: Fighter, at: Vector3, aim: Vector3, heavy: bool) -> bool:
	return _decoy_in_swing(attacker, at, aim, heavy) != null


func _decoy_in_swing(attacker: Fighter, at: Vector3, aim: Vector3, heavy: bool) -> Decoy:
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	for decoy in decoys:
		if decoy.owner_id != attacker.id and _sees(eye, decoy.global_position) \
				and Melee.hit_distance(eye, aim, decoy.global_position, attacker.stats.weapon, heavy) < INF:
			return decoy
	return null


func _on_swing(attacker: Fighter, at: Vector3, aim: Vector3, heavy: bool) -> void:
	var decoy := _decoy_in_swing(attacker, at, aim, heavy)
	if decoy != null:
		_pop_decoy.rpc(decoy.id, attacker.id)


## Host: other abilities burst decoys as well.
func strike_area(center: Vector3, radius: float, attacker: Fighter) -> void:
	for decoy: Decoy in decoys.duplicate():
		if decoy.owner_id != attacker.id and decoy.global_position.distance_to(center) < radius:
			_pop_decoy.rpc(decoy.id, attacker.id)


## Host: same for a flying rock or a beam. Returns true when one was hit.
func strike_line(from: Vector3, to: Vector3, radius: float, attacker: Fighter) -> bool:
	for decoy: Decoy in decoys.duplicate():
		var low := decoy.global_position + Vector3.UP * 0.4
		var near := Geometry3D.get_closest_points_between_segments(from, to, low, low + Vector3.UP)
		if decoy.owner_id != attacker.id and near[0].distance_to(near[1]) < radius + Melee.BODY_RADIUS:
			_pop_decoy.rpc(decoy.id, attacker.id)
			return true
	return false


@rpc("authority", "call_local", "reliable")
func _pop_decoy(decoy_id: int, attacker_id: int) -> void:
	for decoy in decoys:
		if decoy.id != decoy_id:
			continue
		abilities._effect(&"decoy_burst", decoy.global_position, decoy.direction, 0.0, 1.6)
		abilities._sound(&"smoke_burst", decoy.global_position)
		var fooled: Fighter = match_.fighters.get(attacker_id)
		if fooled != null and fooled.alive:
			fooled.statuses[&"smoked"] = SMOKE_SECONDS
			fooled.statuses[&"marked"] = MARK_SECONDS
			fooled.marked_by = decoy.owner_id
		decoys.erase(decoy)
		decoy.queue_free()
		return

#endregion

#region Hook

## First thing on the way of the hook: {point, normal, victim}; empty when out of range.
func trace_hook(me: Fighter, at: Vector3, yaw: float, pitch: float) -> Dictionary:
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var end := eye + Melee.aim_direction(yaw, pitch) * HOOK_RANGE
	var wall := abilities._ray(eye, end)
	var result := {}
	if not wall.is_empty():
		end = wall.position
		result = {"point": end, "normal": wall.normal, "victim": null}
	var nearest := eye.distance_to(end)
	for other in _others(me):
		if other.has_status(&"phase"):
			continue
		var low := abilities._seen_position(other) + Vector3.UP * 0.4
		var near := Geometry3D.get_closest_points_between_segments(eye, end, low, low + Vector3.UP)
		if near[0].distance_to(near[1]) < HOOK_WIDTH + Melee.BODY_RADIUS and eye.distance_to(near[0]) < nearest:
			nearest = eye.distance_to(near[0])
			result = {"point": near[1], "normal": (eye - near[1]).normalized(), "victim": other}
	return result


@rpc("any_peer", "call_local", "reliable")
func _request_hook(at: Vector3, yaw: float, pitch: float) -> void:
	var fighter := _sender()
	if fighter == null or fighter.character != 2 or not fighter.alive or fighter.is_disabled() \
			or not (at.is_finite() and is_finite(yaw) and is_finite(pitch)):
		return
	if at.distance_to(fighter.global_position) > Match.MAX_CLAIM_DISTANCE:
		at = fighter.global_position
	# One throw for each hook that was accepted.
	if match_.simulates(fighter) or fighter.has_status(&"aim"):
		_throw_hook(fighter, at, yaw, pitch)


func _throw_hook(fighter: Fighter, at: Vector3, yaw: float, pitch: float) -> void:
	var damage := abilities.combos.hook_damage(fighter)
	var hit := trace_hook(fighter, at, yaw, pitch)
	if hit.is_empty():
		var end := at + Vector3.UP * Match.EYE_HEIGHT + Melee.aim_direction(yaw, pitch) * HOOK_RANGE
		_hook_flies.rpc(fighter.id, 0, end, false)
	else:
		_hook_flies.rpc(fighter.id, hit.victim.id if hit.victim != null else 0, hit.point, true)
	if not _chains.is_empty() and is_same(_chains.back().fighter, fighter):
		_chains.back().damage = damage


@rpc("authority", "call_local", "reliable")
func _hook_flies(id: int, victim_id: int, point: Vector3, bites: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if not match_.simulates(fighter):
		fighter.statuses.erase(&"aim")
	fighter.statuses.erase(&"vanished")
	if fighter.model != null:
		fighter.model.release_gesture()
	var effect: Node3D = abilities.EFFECTS[&"chain_hook"].instantiate()
	match_.add_child(effect)
	effect.play(3.0, 1.0)
	var hand := _hand(fighter)
	effect.stretch(hand, hand)
	_show_hook(fighter, 1)
	_chains.append({"fighter": fighter, "victim": match_.fighters.get(victim_id), "point": point, "bites": bites,
			"age": 0.0, "travel": maxf(hand.distance_to(point) / HOOK_SPEED, 0.05), "pulled": 0.0, "effect": effect})
	abilities._sound(&"chain_throw", hand)


func _hand(fighter: Fighter) -> Vector3:
	if _through_eyes(fighter):
		return local.hook_hand()
	var turn := Basis(Vector3.UP, fighter.visual.rotation.y if fighter.visual != null else fighter.look_yaw)
	return abilities._seen_position(fighter) + turn * Vector3(0.4, 1.2, -0.5)


func _run_chains(delta: float) -> void:
	for chain: Dictionary in _chains.duplicate():
		var fighter: Fighter = chain.fighter if is_instance_valid(chain.fighter) else null
		var victim: Fighter = chain.victim if is_instance_valid(chain.victim) else null
		var before: float = chain.age
		chain.age += delta
		if fighter == null or not fighter.alive or (chain.victim != null and (victim == null or not victim.alive)):
			_drop_chain(chain)
			continue
		var hand := _hand(fighter)
		# There is only one sickle: whoever cuts or aims anew has it in the hand.
		chain.effect.show_head(not _holds_sickle(fighter))
		if victim != null:
			chain.point = abilities._seen_position(victim) + Vector3.UP * 1.1
		if chain.age < chain.travel:
			chain.effect.stretch(hand, hand.lerp(chain.point, chain.age / chain.travel))
			continue
		if before < chain.travel:
			if not chain.bites:
				_drop_chain(chain)
				continue
			_show_hook(fighter, 2)
			_bite(chain, fighter, victim)
		chain.effect.stretch(hand, chain.point)
		if chain.age > chain.travel + chain.pulled:
			_drop_chain(chain)


## The hook has arrived: whoever moves the body starts the pull.
func _bite(chain: Dictionary, fighter: Fighter, victim: Fighter) -> void:
	abilities._sound(&"chain_hit", chain.point)
	if victim == null:
		var way: Vector3 = chain.point - (fighter.global_position + Vector3.UP)
		var room := maxf(way.length() - 1.0, 0.0)
		chain.pulled = room / HOOK_PULL_SPEED
		if match_.simulates(fighter) and not fighter.is_disabled() and chain.pulled > 0.02:
			fighter.force_move(way.normalized() * HOOK_PULL_SPEED, chain.pulled, 0.45)
			if _is_mine(fighter):
				local.push_view(Vector3(1.0, 0.0, 0.0))
		return
	var course := fighter.global_position - victim.global_position
	var distance := maxf(course.length() - 1.7, 0.0)
	chain.pulled = clampf(distance / HOOK_PULL_SPEED, 0.05, 0.6)
	if multiplayer.is_server():
		match_.hurt(victim, fighter, chain.get("damage", HOOK_DAMAGE), course.normalized() * 1.5, true, "Kanca")
		if not victim.alive:
			return
		abilities._set_status.rpc(victim.id, &"stun", chain.pulled + 0.15)
	if match_.simulates(victim) and not victim.is_unstoppable() and not victim.has_status(&"phase"):
		victim.force_move(course.normalized() * distance / chain.pulled + Vector3.UP * 1.5, chain.pulled, 0.1)


func _drop_chain(chain: Dictionary) -> void:
	_chains.erase(chain)
	if is_instance_valid(chain.effect):
		chain.effect.show_head(false)
		chain.effect.stop()
	var fighter: Fighter = chain.fighter if is_instance_valid(chain.fighter) else null
	if fighter != null and not _chains.any(func(other: Dictionary) -> bool: return is_same(other.fighter, fighter)):
		_show_hook(fighter, 0)


func _show_hook(fighter: Fighter, state: int) -> void:
	if _is_mine(fighter):
		local.set_hook(state)
	if fighter.model != null and fighter.model.has_method(&"set_hook"):
		fighter.model.set_hook(state)


func _holds_sickle(fighter: Fighter) -> bool:
	if fighter.has_status(&"aim"):
		return true
	return local.is_swinging() if _through_eyes(fighter) else fighter.model != null and fighter.model._attack_active

#endregion

#region Shadow dance

func shadow_targets(me: Fighter, at: Vector3, yaw: float, pitch: float) -> Array[Fighter]:
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(yaw, pitch)
	var list: Array[Fighter] = []
	for other in _others(me):
		var chest := abilities._seen_position(other) + Vector3.UP
		if eye.distance_to(chest) < SHADOW_RANGE and aim.angle_to(chest - eye) < deg_to_rad(SHADOW_ANGLE) \
				and _sees(eye, chest - Vector3.UP):
			list.append(other)
	list.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		return eye.distance_squared_to(a.global_position) < eye.distance_squared_to(b.global_position))
	return list.slice(0, SHADOW_TARGETS)


@rpc("authority", "call_local", "reliable")
func _mark_shadows(id: int, victim_ids: PackedInt32Array) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	fighter.statuses[&"shadow"] = SHADOW_WINDUP + SHADOW_GAP * victim_ids.size() + 0.3
	if fighter.model != null:
		fighter.model.play_gesture(&"shadow", 0.8)
	abilities._sound(&"shadow_mark", abilities._seen_position(fighter))
	for victim_id in victim_ids:
		var victim: Fighter = match_.fighters.get(victim_id)
		if victim != null and victim.alive:
			victim.statuses[&"hunted"] = SHADOW_WINDUP
			abilities._attach(&"shadow_mark", victim, SHADOW_WINDUP, 1.3, Vector3.FORWARD)


func _step_dance(dance: Dictionary) -> void:
	var fighter: Fighter = dance.fighter if is_instance_valid(dance.fighter) else null
	if fighter == null or not fighter.alive or fighter.is_disabled():
		_dances.erase(dance)
		if fighter != null:
			_end_dance.rpc(fighter.id)
		return
	if not dance.started:
		# Whoever reached cover during the warning is safe.
		dance.started = true
		var eye := fighter.global_position + Vector3.UP * Match.EYE_HEIGHT
		dance.victims = dance.victims.filter(func(victim: Variant) -> bool:
			return is_instance_valid(victim) and victim.alive and _sees(eye, victim.global_position))
		fighter.protected_until = match_.clock() + SHADOW_GAP * dance.victims.size() + 0.25
	while not dance.victims.is_empty():
		var victim: Variant = dance.victims.pop_front()
		if not is_instance_valid(victim) or not victim.alive:
			continue
		var spot := _spot_behind(victim)
		var facing: Vector3 = victim.global_position - spot
		fighter.global_position = spot
		_cut.rpc(fighter.id, victim.id, spot, atan2(-facing.x, -facing.z))
		match_.hurt(victim, fighter, SHADOW_DAMAGE, facing.normalized() * 3.0 + Vector3.UP * 1.5, false, "Gölge dansı")
		dance.left = SHADOW_GAP
		return
	_dances.erase(dance)
	_end_dance.rpc(fighter.id)


## Free standing room next to the victim, preferably at its back.
func _spot_behind(victim: Fighter) -> Vector3:
	var back := -Melee.aim_direction(victim.look_yaw, 0.0)
	var chest := victim.global_position + Vector3.UP * 0.9
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var spot := chest + back.rotated(Vector3.UP, turn) * 1.6
		if not abilities._ray(chest, spot + (spot - chest).normalized() * 0.5).is_empty():
			continue
		var ground := abilities._ray(spot, spot + Vector3.DOWN * 3.5)
		if not ground.is_empty():
			return ground.position + Vector3.UP * 0.03
	return victim.global_position


@rpc("authority", "call_local", "reliable")
func _cut(id: int, victim_id: int, spot: Vector3, yaw: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or not fighter.alive:
		return
	if match_.simulates(fighter):
		fighter.teleport(spot)
	if _is_mine(fighter):
		local.face(yaw)
		local.add_shake(0.8)
		local.play_swing(false)
	if fighter.model != null:
		fighter.model.play_attack(false)
	if victim != null:
		var at := abilities._seen_position(victim)
		abilities._effect(&"shadow_slash", at, Melee.aim_direction(yaw, 0.0), 0.0, 1.5)
		abilities._sound(&"shadow_cut", at)


@rpc("authority", "call_local", "reliable")
func _end_dance(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"shadow")

#endregion
