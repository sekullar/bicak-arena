class_name ShadKit
extends AbilityKit
## Living shadow. A blade whirl that goes on as long as it hits (C), a shadow to jump to or to fight through (Q),
## sharpened blades (E) and an attack together with three shadows (X).

const CHARACTER := 8

const SPIN_SECONDS := 0.45
const SPIN_RADIUS := 3.0
const SPIN_DAMAGE := 15.0
## Each further whirl of a chain is this much stronger.
const SPIN_GROWTH := 1.1
## Time for the second whirl after the first one hit.
const CHAIN_SECONDS := 4.0
## The third whirl starts by itself this long after the second one.
const THIRD_DELAY := 0.4

const SHADE_RANGE := 18.0
const SHADE_SECONDS := 6.0
const SHADE_FLIGHT := 0.14
## A kill counts for the shadow this long after jumping to it.
const STEP_SECONDS := 3.0

const SHARP_SECONDS := 7.0
const SHARP_DAMAGE := 1.65

const HUNT_RANGE := 22.0
const HUNT_ANGLE := 12.0
const HUNT_WINDUP := 0.35
const HUNT_SPEED := 44.0
const HUNT_LONGEST := 0.95
const HUNT_REACH := 2.4
## Shad and his three shadows cut once each.
const HUNT_CUTS := 4
const HUNT_GAP := 0.11
const HUNT_DAMAGE := 18
const SIDES: Array[Vector3] = [Vector3(-1.7, 0.0, -0.9), Vector3(1.7, 0.0, -0.9), Vector3(0.0, 0.0, 1.6)]

const SHADE_SPIN_CAUSE := "Gölge girdabı"

## Host: running whirls {fighter, at, left, struck, stage}; `at` is null while the whirl follows him.
var _spins: Array[Dictionary] = []
## Host: open chains by fighter id: seconds left for the second whirl.
var _chains: Dictionary[int, float] = {}
## Host: third whirls on their way {fighter, left}.
var _thirds: Array[Dictionary] = []
## Every peer: standing shadows by fighter id {at, from, left, figure}.
var _shades: Dictionary[int, Dictionary] = {}
## Host: until when a kill counts for the shadow.
var _stepped_until: Dictionary[int, float] = {}
## Host: hunts {fighter, victim, left, stage, cuts}.
var _hunts: Array[Dictionary] = []
## Every peer: the three companions of a hunter by fighter id {victim, figures, running}.
var _packs: Dictionary[int, Dictionary] = {}


func clear() -> void:
	_spins.clear()
	_chains.clear()
	_thirds.clear()
	_stepped_until.clear()
	_hunts.clear()
	for id: int in _shades.keys():
		_drop_shade(id, false)
	for id: int in _packs.keys():
		_drop_pack(id)


func forget(fighter: Fighter) -> void:
	_chains.erase(fighter.id)
	if _shades.has(fighter.id):
		_drop_shade(fighter.id, true)


func replace(me: Fighter, action: int) -> int:
	return Abilities.Action.SHADE_STEP if action == Abilities.Action.SHADE and _shades.has(me.id) else action


func can_use(me: Fighter, action: int) -> bool:
	return validate(me, action, me.global_position, me.look_yaw, me.look_pitch, 0.0)


func validate(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float, slack := 4.0) -> bool:
	match action:
		Abilities.Action.SHADE:
			return shade_spot(at, yaw, pitch) != null
		Abilities.Action.SHADE_STEP:
			return _shades.has(fighter.id)
		Abilities.Action.HUNT:
			return _prey(fighter, at, yaw, pitch, slack) != null
	return true


func _prey(fighter: Fighter, at: Vector3, yaw: float, pitch: float, slack := 0.0) -> Fighter:
	return abilities.drak.pick_target(fighter, at, yaw, pitch, HUNT_RANGE + slack, HUNT_ANGLE + slack * 2.0)


func begin(me: Fighter, action: int, _hold: bool) -> void:
	var mine := _is_mine(me)
	match action:
		Abilities.Action.WHIRL:
			_whirl(me)
		Abilities.Action.SHADE:
			if mine:
				local.play_gesture(&"shade", 0.4)
				local.push_view(Vector3(-0.8, 0.0, 0.0))
		Abilities.Action.SHARPEN:
			if mine:
				local.play_gesture(&"sharpen", 0.55)
		Abilities.Action.HUNT:
			me.statuses[&"hunt_windup"] = HUNT_WINDUP + 0.25
			if mine:
				local.play_gesture(&"umbra", 0.9)


func _whirl(fighter: Fighter) -> void:
	fighter.statuses[&"whirl"] = SPIN_SECONDS
	if _is_mine(fighter):
		local.play_gesture(&"claws", SPIN_SECONDS)
		local.push_view(Vector3(-0.8, 0.0, 1.0))


func accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float) -> void:
	match action:
		Abilities.Action.WHIRL:
			var stage := 1 if _chains.has(fighter.id) else 0
			_chains.erase(fighter.id)
			if _shades.has(fighter.id):
				var place: Vector3 = _shades[fighter.id].at
				_spins.append({"fighter": fighter, "at": place, "left": SPIN_SECONDS, "struck": {}, "stage": -1})
				_shade_whirls.rpc(fighter.id)
				# Both whirl at once, but such a double whirl is not renewed.
				stage = -1
			_start_spin(fighter, stage)
			return
		Abilities.Action.SHADE:
			_shade_stands.rpc(fighter.id, at + Vector3.UP * 0.05, shade_spot(at, yaw, pitch), yaw)
			return
		Abilities.Action.SHADE_STEP:
			var place: Vector3 = _shades[fighter.id].at
			fighter.global_position = place
			_stepped_until[fighter.id] = match_.clock() + STEP_SECONDS
			_steps.rpc(fighter.id, place)
			return
		Abilities.Action.HUNT:
			var victim := _prey(fighter, at, yaw, pitch, 4.0)
			_hunts.append({"fighter": fighter, "victim": victim, "left": HUNT_WINDUP, "stage": 0, "cuts": HUNT_CUTS})
			_hunt_starts.rpc(fighter.id, victim.id)
			return
	super(fighter, action, at, yaw, pitch)


func perform(fighter: Fighter, action: int, origin: Vector3, direction: Vector3, _target: Vector3) -> void:
	if action == Abilities.Action.SHARPEN:
		fighter.statuses[&"sharp"] = SHARP_SECONDS
		abilities._attach(&"sharp_aura", fighter, SHARP_SECONDS, 1.0, direction)
		abilities._sound(&"sharpen", origin)


func modify(fighter: Fighter) -> void:
	if fighter.has_status(&"hunt_windup"):
		fighter.speed_scale *= 0.4


func tick(delta: float) -> void:
	for id: int in _shades.keys():
		_run_shade(id, delta)
	for id: int in _packs.keys():
		_run_pack(id, delta)
	var me := match_.local_fighter()
	if me != null and me.character == CHARACTER:
		local.set_burning(me.has_status(&"sharp"))


func host_tick(delta: float) -> void:
	for spin in _spins.duplicate():
		_run_spin(spin, delta)
	for id: int in _chains.keys():
		_chains[id] -= delta
		var owner_: Fighter = match_.fighters.get(id)
		if owner_ == null or not owner_.alive:
			_chains.erase(id)
			continue
		if _chains[id] <= 0.0:
			# The chance was not taken, so the rest of the normal pause follows.
			_chains.erase(id)
			abilities.combos._set_cooldown.rpc(id, 0, Abilities.COOLDOWNS[CHARACTER][0] - CHAIN_SECONDS)
	for third in _thirds.duplicate():
		third.left -= delta
		if third.left <= 0.0:
			_thirds.erase(third)
			var fighter: Fighter = third.fighter if is_instance_valid(third.fighter) else null
			if fighter != null and fighter.alive and not fighter.is_disabled() and not fighter.hands_busy():
				_start_spin(fighter, 2)
	for hunt in _hunts.duplicate():
		_run_hunt(hunt, delta)


#region Whirl

func _start_spin(fighter: Fighter, stage: int) -> void:
	_spins.append({"fighter": fighter, "at": null, "left": SPIN_SECONDS, "struck": {}, "stage": stage})
	_spin_starts.rpc(fighter.id, stage)


static func spin_damage(stage: int) -> int:
	return roundi(SPIN_DAMAGE * pow(SPIN_GROWTH, maxi(stage, 0)))


@rpc("authority", "call_local", "reliable")
func _spin_starts(id: int, stage: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	# The owner started the first two himself.
	if stage == 2 or not match_.simulates(fighter):
		_whirl(fighter)
	fighter.statuses.erase(&"chain")
	if fighter.model != null:
		fighter.model.play_gesture(&"claws", SPIN_SECONDS)
	abilities._attach(&"shade_whirl", fighter, SPIN_SECONDS, SPIN_RADIUS, Vector3.FORWARD)
	abilities._sound(&"shade_whirl", abilities._seen_position(fighter))
	if _is_mine(fighter):
		local.add_shake(0.35 + 0.25 * maxi(stage, 0))


@rpc("authority", "call_local", "reliable")
func _shade_whirls(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"chain")
	if not _shades.has(id):
		return
	var place: Vector3 = _shades[id].at
	if is_instance_valid(_shades[id].figure):
		_shades[id].figure.model.play_gesture(&"claws", SPIN_SECONDS)
	abilities._effect(&"shade_whirl", place, Vector3.FORWARD, SPIN_SECONDS, SPIN_RADIUS)
	abilities._sound(&"shade_whirl", place)


func _run_spin(spin: Dictionary, delta: float) -> void:
	spin.left -= delta
	var fighter: Fighter = spin.fighter if is_instance_valid(spin.fighter) else null
	var own: bool = spin.at == null
	if fighter == null or own and (not fighter.alive or fighter.is_disabled()):
		_spins.erase(spin)
		return
	var center: Vector3 = fighter.global_position if own else spin.at
	abilities.foxi.strike_area(center, SPIN_RADIUS, fighter)
	for victim in _others(fighter):
		var offset := victim.global_position - center
		if spin.struck.has(victim.id) or victim.is_safe(match_.clock()) or absf(offset.y) > 2.0 \
				or Vector2(offset.x, offset.z).length() > SPIN_RADIUS + Melee.BODY_RADIUS \
				or not _sees(center + Vector3.UP, victim.global_position):
			continue
		if own and spin.stage == 0 and spin.struck.is_empty():
			_chains[fighter.id] = CHAIN_SECONDS
			abilities.combos._set_cooldown.rpc(fighter.id, 0, 0.0)
			abilities._set_status.rpc(fighter.id, &"chain", CHAIN_SECONDS)
		spin.struck[victim.id] = true
		match_.hurt(victim, fighter, spin_damage(spin.stage), Vector3(offset.x, 0.0, offset.z).normalized() * 2.0 + Vector3.UP, true,
				"Bıçak girdabı" if own else SHADE_SPIN_CAUSE)
	if spin.left <= 0.0:
		_spins.erase(spin)
		if spin.stage == 1 and not spin.struck.is_empty():
			_thirds.append({"fighter": fighter, "left": THIRD_DELAY})

#endregion

#region Shadow

## Floor under the crosshair with room to stand, or null.
func shade_spot(at: Vector3, yaw: float, pitch: float) -> Variant:
	var eye := at + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(yaw, pitch)
	var hit := abilities._ray(eye, eye + aim * SHADE_RANGE)
	var above := eye + aim * SHADE_RANGE
	if not hit.is_empty():
		above = hit.position + hit.normal * 0.6
	# Back towards the thrower until there is a floor and room for a body.
	for i in 12:
		var spot := above - aim * i * 0.5
		if (spot - eye).dot(aim) < 0.5:
			break
		var ground := abilities._ray(spot + Vector3.UP * 0.1, spot + Vector3.DOWN * 30.0)
		if ground.is_empty() or ground.normal.y < 0.7:
			continue
		var feet: Vector3 = ground.position + Vector3.UP * 0.03
		if feet.y > match_.arena.map.kill_height + 1.0 and match_.arena.map.keep_inside(feet).distance_to(feet) < 0.01 and _has_room(feet):
			return feet
	return null


func _has_room(feet: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Melee.WORLD_MASK
	query.transform.origin = feet + Vector3.UP * 0.95
	return match_.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


@rpc("authority", "call_local", "reliable")
func _shade_stands(id: int, from: Vector3, at: Vector3, yaw: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	_drop_shade(id, false)
	fighter.statuses[&"umbral"] = SHADE_SECONDS
	if fighter.model != null:
		fighter.model.play_gesture(&"shade", 0.4)
	var figure := ShadeFigure.create(match_, fighter.stats.model_path)
	figure.global_position = from
	figure.rotation.y = yaw
	figure.model.set_motion(14.0, true)
	_shades[id] = {"at": at, "from": from, "left": SHADE_SECONDS, "figure": figure}
	abilities._sound(&"shade_throw", from)


func _run_shade(id: int, delta: float) -> void:
	var shade := _shades[id]
	shade.left -= delta
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive or shade.left <= 0.0:
		_drop_shade(id, true)
		return
	if not is_instance_valid(shade.figure):
		return
	var figure: ShadeFigure = shade.figure
	var flown := clampf((SHADE_SECONDS - shade.left) / SHADE_FLIGHT, 0.0, 1.0)
	if flown < 1.0:
		figure.global_position = (shade.from as Vector3).lerp(shade.at, flown)
	elif not shade.has("landed"):
		shade.landed = true
		figure.global_position = shade.at
		figure.model.set_motion(0.0, true)
		abilities._effect(&"shade_burst", shade.at, Vector3.FORWARD, 0.0, 1.0)


func _drop_shade(id: int, visibly: bool) -> void:
	if not _shades.has(id):
		return
	var shade := _shades[id]
	_shades.erase(id)
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"umbral")
	if visibly:
		abilities._effect(&"shade_burst", shade.at, Vector3.FORWARD, 0.0, 1.0)
	if is_instance_valid(shade.figure):
		shade.figure.queue_free()


@rpc("authority", "call_local", "reliable")
func _steps(id: int, place: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	abilities._effect(&"shade_burst", abilities._seen_position(fighter), Vector3.FORWARD, 0.0, 1.2)
	_drop_shade(id, false)
	fighter.clear_history()
	fighter.statuses[&"stepped"] = STEP_SECONDS
	if match_.simulates(fighter):
		fighter.teleport(place)
	abilities._effect(&"shade_burst", place, Vector3.FORWARD, 0.0, 1.2)
	abilities._sound(&"shade_step", place)
	if _is_mine(fighter):
		local.add_shake(0.45)
		local.push_view(Vector3(-1.2, 0.0, 0.0))


## Host: whether this kill was made through the shadow.
func killed_through_shade(fighter: Fighter, victim: Fighter) -> bool:
	return victim.last_cause == SHADE_SPIN_CAUSE or _stepped_until.get(fighter.id, 0.0) > match_.clock()

#endregion

#region Hunt

@rpc("authority", "call_local", "reliable")
func _hunt_starts(id: int, victim_id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or victim == null:
		return
	fighter.statuses[&"hunt_windup"] = HUNT_WINDUP + 0.25
	if fighter.model != null:
		fighter.model.play_gesture(&"umbra", 0.9)
	victim.statuses[&"hunted"] = HUNT_WINDUP + 0.2
	_drop_pack(id)
	var figures: Array[ShadeFigure] = []
	for i in SIDES.size():
		var figure := ShadeFigure.create(match_, fighter.stats.model_path)
		figure.global_position = abilities._seen_position(fighter)
		figures.append(figure)
	_packs[id] = {"victim": victim_id, "figures": figures, "running": false, "age": 0.0}
	abilities._effect(&"shade_burst", abilities._seen_position(fighter), Vector3.FORWARD, 0.0, 1.8)
	abilities._sound(&"umbra", abilities._seen_position(fighter))


func _run_hunt(hunt: Dictionary, delta: float) -> void:
	hunt.left -= delta
	var fighter: Fighter = hunt.fighter if is_instance_valid(hunt.fighter) else null
	var victim: Fighter = hunt.victim if is_instance_valid(hunt.victim) else null
	if fighter == null or not fighter.alive:
		_hunts.erase(hunt)
		if fighter != null:
			_hunt_ends.rpc(fighter.id)
		return
	var lost := victim == null or not victim.alive
	match hunt.stage:
		0:
			if fighter.is_disabled() or lost or victim.is_safe(match_.clock()):
				_miss(hunt, fighter)
			elif hunt.left <= 0.0:
				if not _sees(fighter.global_position + Vector3.UP * Match.EYE_HEIGHT, victim.global_position):
					_miss(hunt, fighter)
					return
				hunt.stage = 1
				hunt.left = HUNT_LONGEST
				_hunt_runs.rpc(fighter.id)
		1:
			if lost or hunt.left <= 0.0:
				_miss(hunt, fighter)
			elif fighter.global_position.distance_to(victim.global_position) < HUNT_REACH \
					and _sees(fighter.global_position + Vector3.UP, victim.global_position):
				hunt.stage = 2
				hunt.left = 0.0
				var spot := abilities.foxi._spot_behind(victim)
				var facing := victim.global_position - spot
				fighter.global_position = spot
				_hunt_arrives.rpc(fighter.id, spot, atan2(-facing.x, -facing.z))
				abilities.combos.hunted_down(fighter, victim)
		2:
			if hunt.left > 0.0:
				return
			if lost or hunt.cuts <= 0:
				_hunts.erase(hunt)
				_hunt_ends.rpc(fighter.id)
				return
			hunt.left += HUNT_GAP
			hunt.cuts -= 1
			_hunt_cuts.rpc(fighter.id, victim.id, hunt.cuts)
			var away := (victim.global_position - fighter.global_position).normalized()
			match_.hurt(victim, fighter, HUNT_DAMAGE, (away * 4.5 if hunt.cuts == 0 else away * 0.4) + Vector3.UP * 0.5, false, "Gölge avı")


## The victim got away, so the ultimate is kept.
func _miss(hunt: Dictionary, fighter: Fighter) -> void:
	_hunts.erase(hunt)
	fighter.ultimate_charge = Abilities.ULTIMATE_COST[fighter.character] * Abilities.CHARGE_PER_POINT
	_hunt_ends.rpc(fighter.id)


@rpc("authority", "call_local", "reliable")
func _hunt_runs(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not _packs.has(id):
		return
	fighter.statuses.erase(&"hunt_windup")
	fighter.statuses[&"umbra"] = HUNT_LONGEST + 1.0
	_packs[id].running = true
	if fighter.model != null:
		fighter.model.set_shaded(true)
	if _is_mine(fighter):
		local.set_faded(true)
		local.push_view(Vector3(-1.6, 0.0, 0.0))


## The companions run beside the hunter; his owner steers him.
func _run_pack(id: int, delta: float) -> void:
	var pack := _packs[id]
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(pack.victim)
	pack.age += delta
	if fighter == null or not fighter.alive or victim == null or pack.age > 3.0:
		_drop_pack(id)
		return
	if pack.has("arrived"):
		# Hidden until the own camera has left the place where one of them now stands.
		pack.arrived += 1
		for figure: Variant in pack.figures:
			if is_instance_valid(figure):
				figure.visible = pack.arrived > 3
		return
	var prey := abilities._seen_position(victim)
	var at := abilities._seen_position(fighter)
	if pack.running and match_.simulates(fighter):
		var way := prey - fighter.global_position
		fighter.force_move(way.normalized() * minf(HUNT_SPEED, maxf(way.length() - 1.2, 0.0) / delta), 0.05, 0.1)
	var look := prey - at
	look.y = 0.0
	if look.length() < 0.1:
		return
	var turn := Basis.looking_at(look.normalized())
	for i in SIDES.size():
		var figure: ShadeFigure = pack.figures[i]
		if is_instance_valid(figure):
			var goal := at + turn * SIDES[i] * smoothstep(0.0, HUNT_WINDUP * 0.7, pack.age)
			figure.global_position = figure.global_position.lerp(goal, 1.0 - exp(-26.0 * delta))
			figure.face(look)
			figure.model.set_motion(14.0 if pack.running else 0.0, true)


@rpc("authority", "call_local", "reliable")
func _hunt_arrives(id: int, spot: Vector3, yaw: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if match_.simulates(fighter):
		fighter.stop_forced()
		fighter.teleport(spot)
	if _is_mine(fighter):
		local.face(yaw)
	if not _packs.has(id):
		return
	_packs[id].arrived = 0
	var victim: Fighter = match_.fighters.get(_packs[id].victim)
	if victim == null:
		return
	var prey := abilities._seen_position(victim)
	for i in SIDES.size():
		var figure: ShadeFigure = _packs[id].figures[i]
		if is_instance_valid(figure):
			figure.visible = false
			figure.global_position = prey + Basis(Vector3.UP, yaw + TAU * (i + 1) / 4.0) * Vector3(0.0, 0.0, 1.5)
			figure.face(prey - figure.global_position)
			figure.model.set_motion(0.0, true)


@rpc("authority", "call_local", "reliable")
func _hunt_cuts(id: int, victim_id: int, left: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	var victim: Fighter = match_.fighters.get(victim_id)
	if fighter == null or victim == null:
		return
	# The shadows first, the hunter himself last.
	if left > 0 and _packs.has(id) and is_instance_valid(_packs[id].figures[left - 1]):
		_packs[id].figures[left - 1].model.play_attack(false)
	elif _through_eyes(fighter):
		local.play_swing(false)
	elif fighter.model != null:
		fighter.model.play_attack(false)
	var at := abilities._seen_position(victim)
	abilities._effect(&"shade_cut", at, Vector3.FORWARD.rotated(Vector3.UP, TAU * left / 4.0), 0.0, 1.5)
	abilities._sound(&"shadow_cut", at)
	if _is_mine(fighter) or _is_mine(victim):
		local.add_shake(0.8)


@rpc("authority", "call_local", "reliable")
func _hunt_ends(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"umbra")
		fighter.statuses.erase(&"hunt_windup")
		if match_.simulates(fighter):
			fighter.stop_forced(0.1)
	_drop_pack(id)


func _drop_pack(id: int) -> void:
	if not _packs.has(id):
		return
	for figure: Variant in _packs[id].figures:
		if is_instance_valid(figure):
			abilities._effect(&"shade_burst", figure.global_position, Vector3.FORWARD, 0.0, 0.8)
			figure.queue_free()
	_packs.erase(id)
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	fighter.statuses.erase(&"umbra")
	if fighter.model != null:
		fighter.model.set_shaded(false)
	if _is_mine(fighter):
		local.set_faded(false)

#endregion


## Chooses for a bot; returns the seconds until its next choice.
func play_bot(bot: Fighter, nearest: float) -> float:
	if _shades.has(bot.id):
		for victim in _others(bot):
			if _shades[bot.id].at.distance_to(victim.global_position) < SPIN_RADIUS and abilities.use(bot, 0):
				return 0.5
		if nearest > 6.0 and abilities.use(bot, 1):
			return 0.4
		return 0.3
	if nearest < SPIN_RADIUS and abilities.use(bot, 0):
		return 0.5
	var aimed := abilities.drak.pick_target(bot, bot.global_position, bot.look_yaw, bot.look_pitch, HUNT_RANGE - 2.0, 9.0) != null
	if aimed and abilities.use(bot, Abilities.ULTIMATE):
		return 1.5
	if nearest < 5.0 and abilities.use(bot, 2):
		return 0.6
	if aimed and nearest > 5.0 and abilities.use(bot, 1):
		return 0.4
	return 0.3
