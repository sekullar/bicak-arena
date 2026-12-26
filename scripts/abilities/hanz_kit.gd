class_name HanzKit
extends AbilityKit
## Blue samurai. Long dash that cuts whoever is in the way (C), a guard that turns away every blade (Q), two
## flying cuts, first upright and then level (E), and the dragon that throws an enemy into the air (X).

const CHARACTER := 7

const DASH_RANGE := 15.0
const DASH_SPEED := 62.0
## Distance to the line of the dash at which somebody is cut.
const DASH_WIDTH := 1.4
const DASH_DAMAGE := 25
const DASH_EXIT := 0.2

const GUARD_SECONDS := 5.0
const GUARD_SPEED := 0.85
## Share of an ability's damage that still comes through the guard.
const GUARD_TAKEN := 0.7
## A parry stops the attacker for a moment and makes the next hit of Hanz harder.
const PARRY_STAGGER := 0.4
const RIPOSTE_SECONDS := 2.0
const RIPOSTE_DAMAGE := 1.5

const WAVE_RANGE := 20.0
const WAVE_SPEED := 36.0
const WAVE_DAMAGE := 24
const WAVE_MOVING := 0.95
## Moments after the start at which the upright and the level cut leave the blade.
const WAVE_TIMES: Array[float] = [0.16, 0.46]
## Half the length of the cut, and its thickness.
const WAVE_REACH: Array[float] = [1.3, 2.3]
const WAVE_THICKNESS: Array[float] = [0.7, 0.35]

## The dragon breaks through the floor this far from its victim.
const DRAGON_GATE := 4.5
const DRAGON_RANGE := 16.0
const DRAGON_ANGLE := 14.0
const DRAGON_WINDUP := HanzWeapon.DRAGON_WINDUP
const DRAGON_LIFT_DAMAGE := 30
const DRAGON_CUT_DAMAGE := 50
## From the bite to the level cut in the air, and how long the victim is helpless.
const DRAGON_CLIMB := HanzWeapon.DRAGON_CLIMB
## From leaving the ground until the dragon has its victim.
const DRAGON_LEAP := HanzWeapon.DRAGON_LEAP
const DRAGON_HELPLESS := 1.5
const DRAGON_REACH := 7.0

## Host: running dashes by fighter id {left, start, from, struck}.
var _dashes: Dictionary[int, Dictionary] = {}
## Host: cuts that have not left the blade yet {fighter, left, level, damage}.
var _swings: Array[Dictionary] = []
## Every peer: flying cuts {id, owner, at, way, across, gone, level, damage, effect, struck}.
var _waves: Array[Dictionary] = []
var _next_wave := 1
## Host: dragons {fighter, victim, left, stage}: 0 windup, 1 leap, 2 climb.
var _dragons: Array[Dictionary] = []
## Every peer: who climbs after whom {victim, left} by fighter id.
var _climbs: Dictionary[int, Dictionary] = {}
## Every peer: whose sword is held up.
var _guards: Dictionary[int, bool] = {}
## Every peer: shells of light around raised swords.
var _shields: Dictionary[int, Node3D] = {}


func _ready() -> void:
	match_.fighter_attacked.connect(func(fighter: Fighter, _heavy: bool) -> void: _lower_guard(fighter))
	match_.swing_blocked.connect(_on_blocked)


func clear() -> void:
	for wave in _waves:
		if is_instance_valid(wave.effect):
			wave.effect.queue_free()
	_waves.clear()
	_dashes.clear()
	_swings.clear()
	_dragons.clear()
	_climbs.clear()
	for id: int in _shields.keys():
		_drop_shield(id)


func replace(me: Fighter, action: int) -> int:
	return Abilities.Action.LOWER if action == Abilities.Action.GUARD and me.has_status(&"guard") else action


func can_use(me: Fighter, action: int) -> bool:
	return validate(me, action, me.global_position, me.look_yaw, me.look_pitch, 0.0)


func validate(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float, slack := 4.0) -> bool:
	if action == Abilities.Action.LOWER and not fighter.has_status(&"guard") and not match_.simulates(fighter):
		return false
	return action != Abilities.Action.DRAGON or _prey(fighter, at, yaw, pitch, slack) != null


func _prey(fighter: Fighter, at: Vector3, yaw: float, pitch: float, slack := 0.0) -> Fighter:
	return abilities.drak.pick_target(fighter, at, yaw, pitch, DRAGON_RANGE + slack, DRAGON_ANGLE + slack * 2.0)


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	if action != Abilities.Action.GUARD:
		_lower_guard(me)
	match action:
		Abilities.Action.IAI:
			var course := Melee.aim_direction(me.look_yaw, me.look_pitch)
			if me.is_on_floor() and course.y < 0.0:
				course = Vector3(course.x, 0.0, course.z).normalized()
			me.statuses[&"iai"] = DASH_RANGE / DASH_SPEED
			me.force_move(course * DASH_SPEED, DASH_RANGE / DASH_SPEED, DASH_EXIT)
			if mine:
				local.play_gesture(&"iai", 0.55)
				local.push_view(Vector3(-1.4, 0.0, 1.0))
				local.add_shake(0.4)
		Abilities.Action.GUARD:
			me.statuses[&"guard"] = GUARD_SECONDS
			_guards[me.id] = true
			if mine:
				local.play_gesture(&"guard", 0.5, [], 0.25)
		Abilities.Action.TWIN_CUT:
			me.statuses[&"twin_cut"] = WAVE_TIMES[1] + 0.14
			if mine:
				local.play_gesture(&"twin_cut", 0.75)
		Abilities.Action.DRAGON:
			me.statuses[&"dragon"] = DRAGON_WINDUP + DRAGON_LEAP + DRAGON_CLIMB + 0.4
			if mine:
				local.play_gesture(&"dragon", DRAGON_WINDUP + DRAGON_LEAP + DRAGON_CLIMB + 0.35)


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	match action:
		Abilities.Action.IAI:
			_dashes[fighter.id] = {"left": DASH_RANGE / DASH_SPEED + (0.05 if match_.simulates(fighter) else 0.16),
					"start": at, "from": at, "struck": {}}
		Abilities.Action.TWIN_CUT:
			var damage := WAVE_DAMAGE * abilities.combos.cut_scale(fighter)
			for level in 2:
				_swings.append({"fighter": fighter, "left": WAVE_TIMES[level], "level": level == 1, "damage": roundi(damage)})
		Abilities.Action.DRAGON:
			var victim := _prey(fighter, at, yaw, pitch, 4.0)
			_dragons.append({"fighter": fighter, "victim": victim, "left": DRAGON_WINDUP, "stage": 0})
	super(fighter, action, at, yaw, pitch)


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, _target: Vector3) -> void:
	var elsewhere := not match_.simulates(fighter)
	if action != Abilities.Action.GUARD:
		_lower_guard(fighter)
	match action:
		Abilities.Action.IAI:
			if elsewhere:
				fighter.statuses[&"iai"] = DASH_RANGE / DASH_SPEED
			abilities._attach(&"iai_trail", fighter, DASH_RANGE / DASH_SPEED + 0.12, 1.0, direction)
			abilities._sound(&"iai", origin)
		Abilities.Action.GUARD:
			fighter.statuses[&"guard"] = GUARD_SECONDS
			_guards[fighter.id] = true
			_drop_shield(fighter.id)
			_shields[fighter.id] = abilities._attach(&"guard_shield", fighter, GUARD_SECONDS, 1.0, direction)
			abilities._sound(&"guard_up", origin)
		Abilities.Action.TWIN_CUT:
			if elsewhere:
				fighter.statuses[&"twin_cut"] = WAVE_TIMES[1] + 0.14
		Abilities.Action.DRAGON:
			fighter.statuses[&"dragon"] = DRAGON_WINDUP + DRAGON_LEAP + DRAGON_CLIMB + 0.4
			abilities._attach(&"dragon_charge", fighter, DRAGON_WINDUP, 1.0, direction)
			abilities._sound(&"dragon_call", origin)


func modify(fighter: Fighter) -> void:
	if fighter.has_status(&"guard"):
		fighter.speed_scale *= GUARD_SPEED
	if fighter.has_status(&"twin_cut"):
		fighter.speed_scale *= WAVE_MOVING
	if fighter.has_status(&"dragon"):
		fighter.speed_scale *= 0.5


func tick(delta: float) -> void:
	for wave in _waves.duplicate():
		_fly_wave(wave, delta)
	for id: int in _climbs.keys():
		_climb(id, delta)
	for id: int in _guards.keys():
		var fighter: Fighter = match_.fighters.get(id)
		if fighter == null or not fighter.has_status(&"guard"):
			# However it ended, the sword goes back to its place.
			_guards.erase(id)
			_drop_shield(id)
			if fighter != null and fighter.model != null:
				fighter.model.release_gesture()
			elif fighter != null and _is_mine(fighter):
				local.release_gesture()


func host_tick(delta: float) -> void:
	for id: int in _dashes.keys():
		_run_dash(id, delta)
	for swing in _swings.duplicate():
		swing.left -= delta
		var fighter: Fighter = swing.fighter if is_instance_valid(swing.fighter) else null
		if fighter == null or not fighter.alive or fighter.is_disabled():
			_swings.erase(swing)
		elif swing.left <= 0.0:
			_swings.erase(swing)
			var eye := fighter.global_position + Vector3.UP * (Match.EYE_HEIGHT - 0.25)
			_wave_flies.rpc(fighter.id, _next_wave, eye, fighter.look_yaw, fighter.look_pitch, swing.level, swing.damage)
			_next_wave += 1
	for dragon in _dragons.duplicate():
		dragon.left -= delta
		if dragon.left <= 0.0:
			_run_dragon(dragon)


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
				_dash_cuts.rpc(victim.id, (to - from).normalized())
				match_.hurt(victim, fighter, DASH_DAMAGE, (to - from).normalized() * 2.0 + Vector3.UP, true, "Hanz atılması")
				abilities.combos.drew_blood(fighter)
				break


@rpc("authority", "call_local", "reliable")
func _dash_cuts(victim_id: int, course: Vector3) -> void:
	var victim: Fighter = match_.fighters.get(victim_id)
	if victim != null:
		abilities._effect(&"azure_cut", abilities._seen_position(victim), course, 0.0, 1.3)

#endregion

#region Guard

## Attacking, using another ability or pressing Q again ends it.
func _lower_guard(fighter: Fighter) -> void:
	if not fighter.has_status(&"guard"):
		return
	fighter.statuses.erase(&"guard")


func _drop_shield(id: int) -> void:
	if _shields.has(id) and is_instance_valid(_shields[id]):
		_shields[id].stop()
	_shields.erase(id)


## Host: a blade met the raised sword.
func _on_blocked(attacker: Fighter, victim: Fighter) -> void:
	_parried.rpc(victim.id, attacker.id)
	abilities._set_status.rpc(attacker.id, &"stun", PARRY_STAGGER)
	abilities._set_status.rpc(victim.id, &"riposte", RIPOSTE_SECONDS)


## Host: factor for a hit that is about to land; uses the riposte up. Swings never get here through a guard.
func hurt_scale(victim: Fighter, attacker: Fighter) -> float:
	var scale := GUARD_TAKEN if victim.has_status(&"guard") else 1.0
	if attacker.has_status(&"riposte") and attacker != victim:
		scale *= RIPOSTE_DAMAGE
		_end_riposte.rpc(attacker.id)
	return scale


@rpc("authority", "call_local", "reliable")
func _end_riposte(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"riposte")


## A blade was turned away. The one who struck feels it as well.
@rpc("authority", "call_local", "reliable")
func _parried(id: int, attacker_id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var attacker: Fighter = match_.fighters.get(attacker_id)
	if fighter == null or attacker == null:
		return
	var toward := abilities._seen_position(attacker) - abilities._seen_position(fighter)
	toward.y = 0.0
	toward = toward.normalized()
	if fighter.model != null:
		fighter.model.parry()
	if _shields.has(id) and is_instance_valid(_shields[id]):
		_shields[id].flash(toward + Vector3.UP * 0.25)
	abilities._effect(&"parry_flash", abilities._seen_position(fighter) + toward * 0.75 + Vector3.UP * 1.2, toward, 0.0, 1.0)
	abilities._sound(&"parry", abilities._seen_position(fighter))
	if _is_mine(fighter):
		local.parry()
		local.add_shake(0.55)
		local.push_view(Vector3(0.8, 0.0, randf_range(-1.4, 1.4)))
	elif _is_mine(attacker):
		local.add_shake(0.6)
		local.push_view(Vector3(2.2, 0.0, randf_range(-1.6, 1.6)))

#endregion

#region Flying cuts

@rpc("authority", "call_local", "reliable")
func _wave_flies(owner_id: int, wave_id: int, eye: Vector3, yaw: float, pitch: float, level: bool, damage: int) -> void:
	var fighter: Fighter = match_.fighters.get(owner_id)
	if fighter == null:
		return
	var view := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var effect: Node3D = abilities.EFFECTS[&"blade_wave"].instantiate()
	match_.add_child(effect)
	effect.global_transform = Transform3D(view * Basis(Vector3.BACK, 0.0 if level else PI * 0.5), eye)
	effect.play(WAVE_RANGE / WAVE_SPEED, WAVE_REACH[int(level)])
	_waves.append({"id": wave_id, "owner": owner_id, "at": eye, "way": -view.z, "across": view.x if level else view.y, "gone": 0.0,
			"level": level, "damage": damage, "effect": effect, "struck": {}})
	abilities._sound(&"blade_wave", eye)
	if _is_mine(fighter):
		local.add_shake(0.5)
		local.push_view(Vector3(0.0, 1.6, 1.0) if level else Vector3(-2.0, 0.0, 0.0))


func _fly_wave(wave: Dictionary, delta: float) -> void:
	var from: Vector3 = wave.at
	var step := minf(WAVE_SPEED * delta, WAVE_RANGE - wave.gone)
	var to: Vector3 = from + wave.way * step
	wave.gone += step
	var wall := abilities._ray(from, to)
	if not wall.is_empty():
		to = wall.position
	wave.at = to
	if is_instance_valid(wave.effect):
		wave.effect.global_position = to
	var fighter: Fighter = match_.fighters.get(wave.owner)
	if multiplayer.is_server() and fighter != null and not match_.over:
		abilities.foxi.strike_line(from, to, 0.8, fighter)
		for victim in _others(fighter):
			if not wave.struck.has(victim.id) and not victim.is_safe(match_.clock()) and _wave_touches(wave, from, to, victim.global_position) \
					and _sees(from, victim.global_position):
				wave.struck[victim.id] = true
				_dash_cuts.rpc(victim.id, wave.way)
				match_.hurt(victim, fighter, wave.damage, Vector3(wave.way.x, 0.2, wave.way.z) * 3.0, true,
						"Yatay kesik" if wave.level else "Dikey kesik")
	if not wall.is_empty():
		abilities._effect(&"parry_flash", to - wave.way * 0.2, wave.way, 0.0, 1.3)
	if not wall.is_empty() or wave.gone >= WAVE_RANGE - 0.01:
		_waves.erase(wave)
		if is_instance_valid(wave.effect):
			wave.effect.stop()


## The cut is a flat bar across the way; the body is judged at three heights.
func _wave_touches(wave: Dictionary, from: Vector3, to: Vector3, feet: Vector3) -> bool:
	var way: Vector3 = wave.way
	var across: Vector3 = wave.across
	var thin := way.cross(across)
	for height in Melee.BODY_HEIGHTS:
		var off := feet + Vector3.UP * height - from
		var along := off.dot(way)
		if along > -Melee.BODY_RADIUS and along < from.distance_to(to) + Melee.BODY_RADIUS \
				and absf(off.dot(across)) < WAVE_REACH[int(wave.level)] + Melee.BODY_RADIUS \
				and absf(off.dot(thin)) < WAVE_THICKNESS[int(wave.level)] + Melee.BODY_RADIUS:
			return true
	return false

#endregion

#region Dragon

func _run_dragon(dragon: Dictionary) -> void:
	var fighter: Fighter = dragon.fighter if is_instance_valid(dragon.fighter) else null
	var victim: Fighter = dragon.victim if is_instance_valid(dragon.victim) else null
	if fighter == null or not fighter.alive:
		_dragons.erase(dragon)
		return
	if dragon.stage == 0:
		# Whoever reached cover during the windup escapes, and the ultimate is kept.
		if victim == null or not victim.alive or victim.is_safe(match_.clock()) \
				or fighter.global_position.distance_to(victim.global_position) > DRAGON_RANGE + 6.0 \
				or not _sees(fighter.global_position + Vector3.UP * Match.EYE_HEIGHT, victim.global_position):
			_dragon_fails(dragon)
			return
		dragon.stage = 1
		dragon.left = DRAGON_LEAP
		_dragon_breaks.rpc(fighter.id, victim.id, _gate(fighter, victim))
		return
	if dragon.stage == 1:
		if victim == null or not victim.alive or victim.is_safe(match_.clock()):
			_dragon_fails(dragon)
			return
		dragon.stage = 2
		dragon.left = DRAGON_CLIMB
		_dragon_bites.rpc(fighter.id, victim.id)
		match_.hurt(victim, fighter, DRAGON_LIFT_DAMAGE, Vector3.UP * 0.5, false, "Mavi ejderha")
		if victim.alive:
			abilities._set_status.rpc(victim.id, &"airborne", DRAGON_HELPLESS)
		return
	_dragons.erase(dragon)
	var reached := victim != null and victim.alive and not victim.is_safe(match_.clock()) \
			and fighter.global_position.distance_to(victim.global_position) < DRAGON_REACH
	_dragon_cuts.rpc(fighter.id, victim.id if reached else 0)
	if not reached:
		return
	var toward := victim.global_position - fighter.global_position
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Melee.aim_direction(fighter.look_yaw, 0.0)
	match_.hurt(victim, fighter, DRAGON_CUT_DAMAGE, toward * 10.0 + Vector3.UP * 2.0, false, "Mavi ejderha")
	if victim.alive:
		abilities.combos.dragon_survived(fighter)


## Nobody was reached, so the ultimate is kept.
func _dragon_fails(dragon: Dictionary) -> void:
	var fighter: Fighter = dragon.fighter
	_dragons.erase(dragon)
	fighter.ultimate_charge = Abilities.ULTIMATE_COST[fighter.character] * Abilities.CHARGE_PER_POINT
	_dragon_ends.rpc(fighter.id)


## Floor between the two, a little aside so that the attacker sees the leap.
func _gate(fighter: Fighter, victim: Fighter) -> Vector3:
	var back := fighter.global_position - victim.global_position
	back.y = 0.0
	var far := back.length()
	back = back.normalized() if far > 0.1 else -Melee.aim_direction(fighter.look_yaw, 0.0)
	var wanted := victim.global_position + back * clampf(far * 0.6, 1.6, DRAGON_GATE) + back.cross(Vector3.UP) * 1.6
	for spot: Vector3 in [wanted, victim.global_position + back * 1.2, victim.global_position]:
		var ground := abilities._ray(spot + Vector3.UP * 1.0, spot + Vector3.DOWN * 12.0)
		if not ground.is_empty() and ground.normal.y > 0.7 and _sees(ground.position + Vector3.UP, victim.global_position):
			return ground.position
	return victim.global_position


@rpc("authority", "call_local", "reliable")
func _dragon_breaks(id: int, victim_id: int, gate: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or victim == null:
		return
	abilities._effect(&"dragon_gate", gate, Vector3.FORWARD, 0.0, 1.5)
	var effect: Node3D = abilities.EFFECTS[&"dragon"].instantiate()
	match_.add_child(effect)
	effect.global_position = gate
	effect.hunt(victim, DRAGON_LEAP, DRAGON_CLIMB)
	effect.dived.connect(func(at: Vector3) -> void:
		if is_inside_tree():
			abilities._effect(&"dragon_gate", at, Vector3.FORWARD, 0.0, 1.1)
			abilities._sound(&"dragon_dive", at))
	effect.play(DRAGON_LEAP + DRAGON_CLIMB + 1.15, 2.0)
	abilities._sound(&"dragon_roar", gate)
	if _is_mine(fighter) or _is_mine(victim):
		local.add_shake(0.9)
		local.push_view(Vector3(2.0, 0.0, 0.0))


@rpc("authority", "call_local", "reliable")
func _dragon_bites(id: int, victim_id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or victim == null:
		return
	var at := abilities._seen_position(victim)
	_climbs[id] = {"victim": victim_id, "left": DRAGON_CLIMB}
	abilities._effect(&"parry_flash", at + Vector3.UP, at - abilities._seen_position(fighter), 0.0, 1.8)
	abilities._sound(&"dragon_bite", at)
	if _is_mine(fighter) or _is_mine(victim):
		local.add_shake(1.1)
		local.push_view(Vector3(2.4, 0.0, 0.0))


## The body follows its victim through the air. Only the owner moves it.
func _climb(id: int, delta: float) -> void:
	var climb := _climbs[id]
	climb.left -= delta
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(climb.victim)
	if fighter == null or not fighter.alive or climb.left <= 0.0 or not fighter.has_status(&"dragon"):
		_climbs.erase(id)
		if fighter != null and match_.simulates(fighter):
			fighter.stop_forced(0.1)
		return
	if victim == null or not match_.simulates(fighter):
		return
	var prey := abilities._seen_position(victim)
	var away := fighter.global_position - prey
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -Melee.aim_direction(fighter.look_yaw, 0.0)
	var goal := prey + away * 1.9 + Vector3.UP * 0.2
	var course := ((goal - fighter.global_position) / maxf(climb.left * 0.6, 0.06)).limit_length(45.0)
	fighter.force_move(course, 0.05, 0.15)


@rpc("authority", "call_local", "reliable")
func _dragon_cuts(id: int, victim_id: int) -> void:
	_climbs.erase(id)
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	if match_.simulates(fighter):
		fighter.stop_forced(0.1)
	var victim: Fighter = match_.fighters.get(victim_id)
	var at := abilities._seen_position(fighter)
	var facing := Melee.aim_direction(fighter.look_yaw, 0.0)
	if victim != null:
		facing = abilities._seen_position(victim) - at
	abilities._effect(&"azure_cut", at + facing.normalized() * 1.2, facing, 0.0, 2.6)
	abilities._sound(&"dragon_cut", at)
	if _is_mine(fighter) or victim != null and _is_mine(victim):
		local.add_shake(1.2)
		local.push_view(Vector3(0.0, 2.6, 2.2))


@rpc("authority", "call_local", "reliable")
func _dragon_ends(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"dragon")

#endregion


## Chooses for a bot; returns the seconds until its next choice.
func play_bot(bot: Fighter, nearest: float) -> float:
	if bot.has_status(&"guard"):
		return 0.3
	var aimed := abilities.drak.pick_target(bot, bot.global_position, bot.look_yaw, bot.look_pitch, WAVE_RANGE - 2.0, 8.0) != null
	if aimed and bot.has_status(&"edge") and abilities.use(bot, 2):
		return 0.8
	if aimed and abilities.use(bot, Abilities.ULTIMATE):
		return 1.6
	if nearest < 4.0 and randf() < 0.3 and abilities.use(bot, 1):
		return randf_range(1.0, 2.5)
	if aimed and nearest < DASH_RANGE - 2.0 and abilities.use(bot, 0):
		return 0.6
	if aimed and abilities.use(bot, 2):
		return randf_range(1.5, 3.0)
	return 0.3
