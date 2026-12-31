class_name Abilities
extends Node
## Abilities of Windy and Bulli, and the common path for all characters; the others
## have their own kits. The owner checks and starts an ability and
## moves at once; the host validates it, tells everyone and deals the damage.

## Host: an ultimate was accepted.
signal ultimate_used(fighter: Fighter)
## Everywhere: an ability begins.
signal performed(fighter: Fighter, action: int)

enum Action { TORNADO, WALL_BOOST, DASH, BIG_TORNADO, REVEAL, RAGE, ROCK, LEAP, CHARGE,
		DECOY, VANISH, HOOK, SHADOW, ERUPT, SHIELD, IGNITE, BEAM, SLAM,
		PHASE, CROW, FLURRY, SOUL_CROW, SOUL_STEP, LAND,
		CLAWS, POUNCE, CLOUD, FEAST,
		ORB, SPARK, THUNDER, BOUNCE,
		IAI, GUARD, TWIN_CUT, DRAGON, LOWER,
		WHIRL, SHADE, SHARPEN, HUNT, SHADE_STEP }

## Actions for C, Q, E and X per character.
const LOADOUT := [
	[Action.TORNADO, Action.WALL_BOOST, Action.DASH, Action.BIG_TORNADO],
	[Action.REVEAL, Action.RAGE, Action.ROCK, Action.LEAP],
	[Action.DECOY, Action.VANISH, Action.HOOK, Action.SHADOW],
	[Action.ERUPT, Action.SHIELD, Action.IGNITE, Action.BEAM],
	[Action.PHASE, Action.CROW, Action.FLURRY, Action.SOUL_CROW],
	[Action.CLAWS, Action.POUNCE, Action.CLOUD, Action.FEAST],
	[Action.ORB, Action.SPARK, Action.THUNDER, Action.BOUNCE],
	[Action.IAI, Action.GUARD, Action.TWIN_CUT, Action.DRAGON],
	[Action.WHIRL, Action.SHADE, Action.SHARPEN, Action.HUNT],
]
const COOLDOWNS := [[12.0, 6.0, 8.0], [16.0, 18.0, 10.0], [14.0, 16.0, 10.0], [13.0, 16.0, 11.0],
		[12.0, 18.0, 11.0], [11.0, 13.0, 14.0], [12.0, 11.0, 14.0], [10.0, 14.0, 12.0], [12.0, 14.0, 16.0]]
## Second part of an ability that is already running, free of charge, and the
## character it belongs to.
const FOLLOW_UPS := {Action.CHARGE: 1, Action.SLAM: 3, Action.SOUL_STEP: 4, Action.LAND: 4,
		Action.LOWER: 7, Action.SHADE_STEP: 8}
const KEYS: Array[StringName] = [&"ability_c", &"ability_q", &"ability_e", &"ability_x"]
const ULTIMATE := 3

## One ultimate point per 50 damage; a kill is worth two.
const CHARGE_PER_POINT := 50
## Points needed per character.
const ULTIMATE_COST: Array[int] = [6, 6, 5, 6, 6, 7, 6, 6, 6]

# Windy
## Moment on the wall before the push.
const CLING_SECONDS := 0.16
const WALL_BOOST_PUSH := 32.0
const WALL_BOOST_LIFT := 12.5
## A tap gives the short dash; holding for DASH_CHARGE_SECONDS more gives the long one.
const DASH_WINDUP := 0.12
const DASH_CHARGE_SECONDS := 0.8
const DASH_MAX_HOLD := 2.5
const DASH_SPEED := Vector2(28.0, 48.0)
const DASH_SECONDS := Vector2(0.13, 0.30)
const DIZZY_SECONDS := 3.0

# Bulli
const REVEAL_SECONDS := 10.0
const CHARGE_SPEED := 32.0
const CHARGE_SECONDS := 0.65
const CHARGE_REACH := 2.2
const CHARGE_DAMAGE := 35
const MISS_STUN_SECONDS := 0.7
const RAGE_SECONDS := 5.0
## Seconds until a bot does the second half of an ability, or looks again whether it is its turn.
const BOT_FOLLOW_UP := 0.5
const RAGE_DAMAGE := 1.3
const RAGE_SPEED := 1.25
const RAGE_TAKEN := 0.8
const ROCK_DAMAGE := 30
## Poses in which the hands wait for the key to be released.
const DASH_HOLD_POSE := 0.2
const ROCK_HOLD_POSE := 0.66
const LEAP_RANGE := 26.0
const LEAP_WINDUP := 0.2
const LEAP_SECONDS := 0.45
const LEAP_GRAVITY := 50.0
const SLAM_RADIUS := 5.5
const SLAM_DAMAGE := 40
const AIRBORNE_SECONDS := 1.5
const AIRBORNE_GRAVITY := 0.3
const AIRBORNE_LIFT := 7.6

## Third-person body animation: name and seconds.
const GESTURES := {
	Action.TORNADO: [&"cast", 0.5],
	Action.WALL_BOOST: [&"wall", 0.3],
	Action.DASH: [&"crouch", 0.4, DASH_HOLD_POSE],
	Action.BIG_TORNADO: [&"cast_big", 0.8],
	Action.RAGE: [&"roar", 0.7],
	Action.ROCK: [&"lift", 1.05, ROCK_HOLD_POSE],
	Action.CHARGE: [&"charge", 0.65],
	Action.DECOY: [&"decoy", 0.5],
	Action.VANISH: [&"vanish", 0.45],
	Action.HOOK: [&"hook", 0.6, FoxiKit.HOOK_WINDUP],
	Action.ERUPT: [&"erupt", 0.6],
	Action.SHIELD: [&"shield", 0.5],
	Action.IGNITE: [&"ignite", 0.4],
	Action.SLAM: [&"slam", 0.75],
	Action.BEAM: [&"beam", 1.0, 0.7],
	Action.PHASE: [&"phase", 0.4],
	Action.FLURRY: [&"flurry", 0.6],
	Action.SOUL_CROW: [&"soul_crow", 0.8],
	Action.CLAWS: [&"claws", DrakKit.CLAWS_SECONDS],
	Action.CLOUD: [&"cloud", 0.45],
	Action.SPARK: [&"spark", 0.34],
	Action.THUNDER: [&"thunder", 0.5],
	Action.BOUNCE: [&"bounce", 0.75],
	Action.IAI: [&"iai", 0.5],
	Action.GUARD: [&"guard", 0.5, 0.25],
	Action.TWIN_CUT: [&"twin_cut", 0.75],
	Action.DRAGON: [&"dragon", HanzKit.DRAGON_WINDUP + HanzKit.DRAGON_LEAP + HanzKit.DRAGON_CLIMB + 0.35],
	Action.WHIRL: [&"claws", ShadKit.SPIN_SECONDS],
	Action.SHADE: [&"shade", 0.4],
	Action.SHARPEN: [&"sharpen", 0.55],
	Action.HUNT: [&"umbra", 0.9],
}

const EFFECTS := {
	&"small_tornado": preload("res://art/effects/small_tornado.tscn"),
	&"big_tornado": preload("res://art/effects/big_tornado.tscn"),
	&"dash_burst": preload("res://art/effects/dash_burst.tscn"),
	&"wall_burst": preload("res://art/effects/wall_burst.tscn"),
	&"rock": preload("res://art/effects/rock.tscn"),
	&"rock_shatter": preload("res://art/effects/rock_shatter.tscn"),
	&"charge_trail": preload("res://art/effects/charge_trail.tscn"),
	&"rage_aura": preload("res://art/effects/rage_aura.tscn"),
	&"ground_warning": preload("res://art/effects/ground_warning.tscn"),
	&"ground_scar": preload("res://art/effects/ground_scar.tscn"),
	&"ground_slam": preload("res://art/effects/ground_slam.tscn"),
	&"decoy_burst": preload("res://art/effects/decoy_burst.tscn"),
	&"vanish_puff": preload("res://art/effects/vanish_puff.tscn"),
	&"chain_hook": preload("res://art/effects/chain_hook.tscn"),
	&"shadow_mark": preload("res://art/effects/shadow_mark.tscn"),
	&"shadow_slash": preload("res://art/effects/shadow_slash.tscn"),
	&"lava_burst": preload("res://art/effects/lava_burst.tscn"),
	&"lava_pool": preload("res://art/effects/lava_pool.tscn"),
	&"burning": preload("res://art/effects/burning.tscn"),
	&"fire_shield": preload("res://art/effects/fire_shield.tscn"),
	&"scythe_quake": preload("res://art/effects/scythe_quake.tscn"),
	&"beam_charge": preload("res://art/effects/beam_charge.tscn"),
	&"fire_beam": preload("res://art/effects/fire_beam.tscn"),
	&"feather_burst": preload("res://art/effects/feather_burst.tscn"),
	&"phase_trail": preload("res://art/effects/phase_trail.tscn"),
	&"flurry_tunnel": preload("res://art/effects/flurry_tunnel.tscn"),
	&"crow_cross": preload("res://art/effects/crow_cross.tscn"),
	&"giant_crow": preload("res://art/effects/giant_crow.tscn"),
	&"soul_mark": preload("res://art/effects/soul_mark.tscn"),
	&"claw_circle": preload("res://art/effects/claw_circle.tscn"),
	&"blood_trail": preload("res://art/effects/blood_trail.tscn"),
	&"blood_cloud": preload("res://art/effects/blood_cloud.tscn"),
	&"blood_mark": preload("res://art/effects/blood_mark.tscn"),
	&"blood_drain": preload("res://art/effects/blood_drain.tscn"),
	&"electric_orb": preload("res://art/effects/electric_orb.tscn"),
	&"orb_burst": preload("res://art/effects/orb_burst.tscn"),
	&"spark_trail": preload("res://art/effects/spark_trail.tscn"),
	&"charged": preload("res://art/effects/charged.tscn"),
	&"thunder_mark": preload("res://art/effects/thunder_mark.tscn"),
	&"thunder_strike": preload("res://art/effects/thunder_strike.tscn"),
	&"bounce_bolt": preload("res://art/effects/bounce_bolt.tscn"),
	&"iai_trail": preload("res://art/effects/iai_trail.tscn"),
	&"azure_cut": preload("res://art/effects/azure_cut.tscn"),
	&"parry_flash": preload("res://art/effects/parry_flash.tscn"),
	&"blade_wave": preload("res://art/effects/blade_wave.tscn"),
	&"dragon_charge": preload("res://art/effects/dragon_charge.tscn"),
	&"dragon_gate": preload("res://art/effects/dragon_gate.tscn"),
	&"guard_shield": preload("res://art/effects/guard_shield.tscn"),
	&"dragon": preload("res://art/effects/dragon.tscn"),
	&"shade_whirl": preload("res://art/effects/shade_whirl.tscn"),
	&"shade_burst": preload("res://art/effects/shade_burst.tscn"),
	&"shade_cut": preload("res://art/effects/shade_cut.tscn"),
	&"sharp_aura": preload("res://art/effects/sharp_aura.tscn"),
}

@export var match_: Match
@export var local: LocalPlayer
@export var bar: Control

## No cooldowns and a permanent ultimate for everyone. The host toggles it (F1).
var dev_mode := true

var foxi := FoxiKit.new()
var fismo := FismoKit.new()
var morvi := MorviKit.new()
var drak := DrakKit.new()
var zappi := ZappiKit.new()
var hanz := HanzKit.new()
var shad := ShadKit.new()
var combos := Combos.new()
var _kits: Array[AbilityKit] = [foxi, fismo, morvi, drak, zappi, hanz, shad]

var _whirlwinds: Array[Whirlwind] = []
var _boulders: Array[Boulder] = []
var _next_boulder := 1
## Second half of an ability: {fighter, action, left, target, hold}. It starts after the
## windup `left`, and not before the key is released while `hold` is set.
var _pending: Array[Dictionary] = []
## Host: running bull charges and leaps.
var _charges: Array[Dictionary] = []
var _leaps: Array[Dictionary] = []
var _sent_charge: Dictionary[int, int] = {}
var _bot_wait: Dictionary[int, float] = {}
var _use_gap := 0.0
var _screen := AbilityScreen.new()
var _preview := ThrowPreview.new()
var _ring := ChargeRing.new()
## Slot whose key the local player keeps down.
var _held_slot := -1


func _ready() -> void:
	# Movement modifiers must be ready before anyone moves.
	process_physics_priority = -10
	add_child(_screen)
	add_child(_preview)
	_screen.add_child(_ring)
	# Same names on every peer, the kits send messages.
	foxi.name = "Foxi"
	fismo.name = "Fismo"
	morvi.name = "Morvi"
	drak.name = "Drak"
	zappi.name = "Zappi"
	hanz.name = "Hanz"
	shad.name = "Shad"
	combos.name = "Combos"
	combos.abilities = self
	match_.combos = combos
	match_.parry.abilities = self
	match_.parry.local = local
	add_child(combos)
	for kit in _kits:
		kit.abilities = self
		add_child(kit)
	match_.session_reset.connect(_clear)
	match_.match_restarted.connect(_clear)
	match_.roster_changed.connect(_send_rules)
	match_.fighter_transformed.connect(_forget)
	match_.referee.lenient = func() -> bool: return dev_mode


func _clear() -> void:
	for node: Node in _whirlwinds + _boulders:
		node.queue_free()
	_whirlwinds.clear()
	_boulders.clear()
	_pending.clear()
	_held_slot = -1
	_charges.clear()
	_leaps.clear()
	_sent_charge.clear()
	_bot_wait.clear()
	for kit in _kits:
		kit.clear()
	combos.clear()
	for fighter: Fighter in match_.fighters.values():
		fighter.clear_effects()
		fighter.cooldowns = [0.0, 0.0, 0.0]
		fighter.ability_ready_at = [0.0, 0.0, 0.0]


## What a fighter began as another character ends with the change.
func _forget(fighter: Fighter) -> void:
	for list: Array in [_pending, _charges, _leaps]:
		for item: Dictionary in list.duplicate():
			if is_same(item.fighter, fighter):
				list.erase(item)
	if fighter == match_.local_fighter():
		_held_slot = -1
	for kit in _kits:
		kit.forget(fighter)
	_sound(&"smoke_burst", _seen_position(fighter))
	# Around the own camera it would only cover the picture.
	if not match_.through_eyes(fighter):
		_effect(&"vanish_puff", _seen_position(fighter), Vector3.FORWARD, 0.0, 1.0)


## Host: nothing is under way that would go on without its character.
func is_idle(fighter: Fighter) -> bool:
	return not (_pending + _charges + _leaps).any(func(item: Dictionary) -> bool: return is_same(item.fighter, fighter))


func _unhandled_input(event: InputEvent) -> void:
	var me := match_.local_fighter()
	if me == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	for slot in KEYS.size():
		if event.is_action_pressed(KEYS[slot]):
			if use(me, slot, true):
				_held_slot = slot
			else:
				bar.show_denied(slot)
			return
	if event.is_action_pressed("toggle_dev_mode") and multiplayer.is_server():
		dev_mode = not dev_mode
		_send_rules()


#region Using

func _kit_of(fighter: Fighter) -> AbilityKit:
	return _kits[fighter.character - 2] if fighter.character >= 2 else null


## Runs `AbilityKit.finish` after `left` seconds and once the key is released.
func queue(me: Fighter, action: int, left: float, hold: bool, longest: float) -> void:
	_pending.append({"fighter": me, "action": action, "left": left, "target": Vector3.ZERO, "hold": hold,
			"longest": longest})


## Starts the ability in `slot` for a fighter simulated on this peer. With `hold`
## a chargeable ability waits for `release`.
func use(me: Fighter, slot: int, hold := false) -> bool:
	if match_.over or not me.alive or me.donkey or me.is_disabled() or me.is_forced() or match_.parry.holds_back(me):
		return false
	var kit := _kit_of(me)
	var free := dev_mode and me.brain == null
	if me.brain == null and _use_gap > 0.0:
		return false
	var action: Action = LOADOUT[me.character][slot]
	if kit != null:
		action = kit.replace(me, action) as Action
	# Only the crow may be ended while it flies.
	if me.hands_busy() and action != Action.LAND:
		return false
	if action == Action.REVEAL and me.charge_ready and me.has_status(&"reveal"):
		action = Action.CHARGE
	elif action == Action.IGNITE and me.has_status(&"ignited"):
		action = Action.SLAM
	elif action in FOLLOW_UPS:
		pass
	elif slot == ULTIMATE:
		if not free and me.ultimate_charge < ULTIMATE_COST[me.character] * CHARGE_PER_POINT:
			return false
	elif not free and me.cooldowns[slot] > 0.0 and not (action == Action.HOOK and combos.spends_hook(me)):
		return false

	if kit != null and not kit.can_use(me, action):
		return false
	var target := Vector3.ZERO
	match action:
		Action.DASH:
			if not me.is_on_floor():
				return false
		Action.LEAP:
			var landing: Variant = _landing_point(me)
			if landing == null:
				return false
			target = landing
		Action.WALL_BOOST:
			var wall := me.find_boost_wall()
			if wall.is_empty():
				return false
			target = wall.normal
	if slot != ULTIMATE and action not in FOLLOW_UPS and not (action == Action.HOOK and combos.spends_hook(me)):
		me.cooldowns[slot] = combos.cooldown(me.character, slot)
	if me.brain == null:
		_use_gap = 0.25
	if kit != null:
		kit.begin(me, action, hold)
	else:
		_move_owner(me, action, target, hold)
	if me.brain != null:
		_accept(me, action, me.global_position, me.look_yaw, me.look_pitch, target)
	else:
		_request.rpc_id(1, action, me.global_position, me.look_yaw, me.look_pitch, target)
	return true


## The part of an ability that moves its user, on the peer that owns the body.
func _move_owner(me: Fighter, action: Action, target: Vector3, hold: bool) -> void:
	var mine := me == match_.local_fighter()
	var forward := Melee.aim_direction(me.look_yaw, 0.0)
	var right := forward.cross(Vector3.UP)
	match action:
		Action.TORNADO:
			if mine:
				local.play_gesture(&"cast", 0.5)
		Action.BIG_TORNADO:
			if mine:
				local.play_gesture(&"cast_big", 0.8)
		Action.WALL_BOOST:
			me.statuses[&"cling"] = CLING_SECONDS
			me.force_move(Vector3.ZERO, CLING_SECONDS + 0.1, 0.0)
			_pending.append({"fighter": me, "action": action, "left": CLING_SECONDS, "target": target})
			if mine:
				# Both palms on the wall, wherever it is.
				var touch := me.global_position + Vector3.UP * 1.5 - target * 0.5
				var along := target.cross(Vector3.UP) * 0.3
				if along.dot(right) < 0.0:
					along = -along
				local.play_gesture(&"wall", CLING_SECONDS + 0.2, [touch - along, touch + along])
				local.push_view(Vector3(-0.8, 0.0, 0.0))
		Action.RAGE:
			if mine:
				local.play_gesture(&"roar", 0.7)
				local.add_shake(0.6)
		Action.ROCK:
			me.statuses[&"lift"] = Boulder.LIFT_SECONDS + Boulder.MAX_CARRY + 1.0
			_pending.append({"fighter": me, "action": action, "left": Boulder.LIFT_SECONDS, "target": target, "hold": hold})
			if mine:
				var hole := me.global_position + forward * 1.25
				local.play_gesture(&"lift", 1.05, [hole - right * 0.55, hole + right * 0.55], ROCK_HOLD_POSE)
				local.add_shake(0.5)
		Action.DASH:
			me.statuses[&"crouch"] = DASH_WINDUP + DASH_MAX_HOLD + 1.0
			_pending.append({"fighter": me, "action": action, "left": DASH_WINDUP, "target": target, "hold": hold})
			if mine:
				var start := me.global_position + forward * 1.0
				local.play_gesture(&"crouch", 0.36, [start - right * 0.38, start + right * 0.38], DASH_HOLD_POSE)
		Action.CHARGE:
			var aim := Melee.aim_direction(me.look_yaw, clampf(me.look_pitch, -0.35, 0.4))
			me.charge_ready = false
			me.force_move(aim * CHARGE_SPEED, CHARGE_SECONDS, 0.25)
			if mine:
				local.play_gesture(&"charge", CHARGE_SECONDS)
		Action.REVEAL:
			me.charge_ready = true
		Action.LEAP:
			me.statuses[&"leap"] = LEAP_WINDUP + LEAP_SECONDS
			_pending.append({"fighter": me, "action": action, "left": LEAP_WINDUP, "target": target})


## The key of a held ability was let go.
func release(me: Fighter) -> void:
	for item in _pending:
		if item.fighter == me:
			item.hold = false


## 0 to 1 while a dash is being charged, otherwise -1.
func _dash_power(me: Fighter) -> float:
	for item in _pending:
		if is_same(item.fighter, me) and item.action == Action.DASH:
			return clampf(-item.left / DASH_CHARGE_SECONDS, 0.0, 1.0)
	return -1.0


func _run_pending(delta: float) -> void:
	if _held_slot >= 0 and not Input.is_action_pressed(KEYS[_held_slot]):
		_held_slot = -1
		if match_.local_fighter() != null:
			release(match_.local_fighter())
	for item in _pending.duplicate():
		if not is_instance_valid(item.fighter) or not item.fighter.alive or item.fighter.is_disabled():
			_pending.erase(item)
			continue
		item.left -= delta
		if item.left > 0.0:
			continue
		var longest: float = item.longest if item.has("longest") else Boulder.MAX_CARRY if item.action == Action.ROCK else DASH_MAX_HOLD
		if item.get("hold", false) and item.left > -longest:
			continue
		var power := _dash_power(item.fighter)
		_pending.erase(item)
		var me: Fighter = item.fighter
		if _kit_of(me) != null:
			_kit_of(me).finish(me, item.action)
		elif item.action == Action.ROCK:
			var target := _aim_point(me, 90.0)
			var origin := _throw_origin(me)
			me.statuses.erase(&"lift")
			if me.brain != null:
				_throw_rock(me, origin, target)
			else:
				_request_throw.rpc_id(1, origin, target)
			if me == match_.local_fighter():
				local.release_gesture()
				local.add_shake(0.6)
				local.push_view(Vector3(-2.2, 0.0, 0.0))
		elif item.action == Action.WALL_BOOST:
			me.boost_off_wall(item.target, WALL_BOOST_PUSH, WALL_BOOST_LIFT)
			if me == match_.local_fighter():
				local.push_view(Vector3(1.6, 0.0, 0.0))
		elif item.action == Action.DASH:
			var aim := Melee.aim_direction(me.look_yaw, clampf(me.look_pitch, -0.2, 0.35))
			me.statuses.erase(&"crouch")
			me.force_move(aim * lerpf(DASH_SPEED.x, DASH_SPEED.y, power),
					lerpf(DASH_SECONDS.x, DASH_SECONDS.y, power) * combos.dash_scale(me, power), lerpf(0.55, 0.45, power))
			if me.brain != null:
				_dashed.rpc(me.id, aim, power)
				combos.dashed(me)
			else:
				_request_dash.rpc_id(1, aim, power)
			if me == match_.local_fighter():
				local.release_gesture()
				local.push_view(Vector3(lerpf(-0.8, -2.0, power), 0.0, 0.0))
		else:
			var course: Vector3 = (item.target - me.global_position) / LEAP_SECONDS
			course.y += LEAP_GRAVITY * LEAP_SECONDS * 0.5
			me.force_move(course, LEAP_SECONDS, 0.0, LEAP_GRAVITY)


## Where the carried rock starts its flight: overhead, unless a ceiling is in the way.
func _throw_origin(me: Fighter) -> Vector3:
	var eye := me.global_position + Vector3.UP * Match.EYE_HEIGHT
	var view := Basis.from_euler(Vector3(me.look_pitch, me.look_yaw, 0.0))
	var origin := eye + view * Vector3(0.0, 1.95, -1.6)
	if _ray(eye, origin).is_empty():
		return origin
	return eye + view * Vector3(0.0, 0.0, -0.6)


func _aim_point(me: Fighter, reach: float) -> Vector3:
	var eye := me.global_position + Vector3.UP * Match.EYE_HEIGHT
	var end := eye + Melee.aim_direction(me.look_yaw, me.look_pitch) * reach
	var hit := _ray(eye, end)
	if not hit.is_empty():
		end = hit.position
	# A fighter under the crosshair is the target, not the wall behind.
	var nearest := eye.distance_to(end)
	for other: Fighter in match_.fighters.values():
		if other == me or not other.alive:
			continue
		var low := _seen_position(other) + Vector3.UP * 0.4
		var near := Geometry3D.get_closest_points_between_segments(eye, end, low, low + Vector3.UP * 1.0)
		if near[0].distance_to(near[1]) < Melee.BODY_RADIUS + 0.35 and eye.distance_to(near[1]) < nearest:
			nearest = eye.distance_to(near[1])
			end = near[1]
	return end


## Floor under the crosshair within leap range, or null.
func _landing_point(me: Fighter) -> Variant:
	var eye := me.global_position + Vector3.UP * Match.EYE_HEIGHT
	var aim := Melee.aim_direction(me.look_yaw, me.look_pitch)
	var hit := _ray(eye, eye + aim * LEAP_RANGE)
	var above := eye + aim * LEAP_RANGE
	if not hit.is_empty():
		if hit.normal.y > 0.7:
			return hit.position
		above = hit.position + hit.normal * 0.9
	var floor_hit := _ray(above + Vector3.UP * 0.2, above + Vector3.DOWN * 40.0)
	return null if floor_hit.is_empty() else floor_hit.position


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, Melee.WORLD_MASK)
	return match_.get_world_3d().direct_space_state.intersect_ray(query)

#endregion

#region Host

@rpc("any_peer", "call_local", "reliable")
func _request(action: int, at: Vector3, yaw: float, pitch: float, target: Vector3) -> void:
	var fighter := match_.sender()
	if fighter == null or not (Match.is_sane(at) and Match.is_sane(target) and is_finite(yaw) and is_finite(pitch)):
		return
	at = match_.claimed_place(fighter, at)
	_accept(fighter, action, at, yaw, pitch, target)


func _accept(fighter: Fighter, action: int, at: Vector3, yaw: float, pitch: float, target: Vector3) -> void:
	if match_.over or not fighter.alive or fighter.donkey or fighter.is_disabled() or match_.referee.is_held(fighter) \
			or match_.parry.forbids_attack(fighter):
		return
	var free := dev_mode and fighter.brain == null
	var kit := _kit_of(fighter)
	if kit != null and not kit.validate(fighter, action, at, yaw, pitch):
		return
	if action in FOLLOW_UPS:
		if fighter.character != FOLLOW_UPS[action] or (action == Action.CHARGE and not fighter.has_status(&"reveal")):
			return
		if action == Action.CHARGE and not match_.simulates(fighter):
			# One charge for each reveal.
			if not fighter.charge_ready:
				match_.referee.report(fighter)
				return
			fighter.charge_ready = false
	else:
		var slot: int = LOADOUT[fighter.character].find(action)
		if slot < 0:
			return
		if slot == ULTIMATE:
			if not free and fighter.ultimate_charge < ULTIMATE_COST[fighter.character] * CHARGE_PER_POINT:
				match_.referee.report(fighter)
				return
			fighter.ultimate_charge = 0
			ultimate_used.emit(fighter)
		elif action == Action.HOOK and combos.spends_hook(fighter):
			combos.hook_started(fighter)
		else:
			# A little slack for packets that arrive bunched up.
			if not free and match_.clock() < fighter.ability_ready_at[slot] - 0.2:
				if match_.clock() < fighter.ability_ready_at[slot] - 1.0:
					match_.referee.report(fighter)
				return
			fighter.ability_ready_at[slot] = match_.clock() + combos.cooldown(fighter.character, slot)
	fighter.protected_until = 0.0

	if action == Action.REVEAL:
		fighter.charge_ready = true
	elif action == Action.RAGE:
		combos.rage_started(fighter)
	if kit != null:
		kit.accept(fighter, action, at, yaw, pitch)
		return
	var flat := Melee.aim_direction(yaw, 0.0)
	if action == Action.WALL_BOOST:
		target = target.normalized()
	match action:
		Action.TORNADO, Action.BIG_TORNADO:
			# Travel until just before the first wall.
			var chest := at + Vector3.UP * 1.2
			var wall := _ray(chest, chest + flat * 60.0)
			var room := 60.0 if wall.is_empty() else maxf(chest.distance_to(wall.position) - 1.0, 0.0)
			_perform.rpc(fighter.id, action, at, flat, Vector3(room, 0.0, 0.0))
		Action.ROCK:
			_perform.rpc(fighter.id, action, _rock_source(at, flat), flat, Vector3(_next_boulder, 0.0, 0.0))
			_next_boulder += 1
		Action.LEAP:
			if at.distance_to(target) > LEAP_RANGE + 6.0:
				return
			_leaps.append({"fighter": fighter, "left": LEAP_WINDUP + LEAP_SECONDS + 0.03, "target": target})
			_perform.rpc(fighter.id, action, at, flat, target)
		Action.CHARGE:
			_charges.append({"fighter": fighter, "left": CHARGE_SECONDS + 0.12, "direction": flat})
			_perform.rpc(fighter.id, action, at, flat, target)
		_:
			_perform.rpc(fighter.id, action, at, flat, target)


## Ground in front of the thrower.
func _rock_source(at: Vector3, forward: Vector3) -> Vector3:
	var above := at + forward * 1.25 + Vector3.UP
	var hit := _ray(above, above + Vector3.DOWN * 12.0)
	return at + forward * 1.25 if hit.is_empty() else hit.position


func _run_host(delta: float) -> void:
	for charge in _charges.duplicate():
		_run_charge(charge, delta)
	for leap in _leaps.duplicate():
		leap.left -= delta
		if leap.left <= 0.0:
			_leaps.erase(leap)
			if is_instance_valid(leap.fighter) and leap.fighter.alive:
				_land(leap.fighter, leap.target)
	for boulder: Boulder in _boulders.duplicate():
		var carrier: Fighter = match_.fighters.get(boulder.owner_id)
		if boulder.flying:
			if boulder.age > Boulder.MAX_AGE:
				_shatter.rpc(boulder.id, boulder.global_position)
		elif carrier == null or not carrier.alive or carrier.is_disabled() or boulder.age > Boulder.LIFT_SECONDS + Boulder.MAX_CARRY + 1.5:
			# Dropped.
			_shatter.rpc(boulder.id, boulder.global_position)
	for fighter: Fighter in match_.fighters.values():
		if _sent_charge.get(fighter.id, -1) != fighter.ultimate_charge:
			_sent_charge[fighter.id] = fighter.ultimate_charge
			_sync_charge.rpc(fighter.id, fighter.ultimate_charge)
		if fighter.brain != null and fighter.alive:
			if not match_.bots_frozen:
				_run_bot(fighter, delta)


func _run_charge(charge: Dictionary, delta: float) -> void:
	charge.left -= delta
	if not is_instance_valid(charge.fighter) or not charge.fighter.alive:
		_charges.erase(charge)
		return
	var bull: Fighter = charge.fighter
	for victim: Fighter in match_.fighters.values():
		if victim == bull or not victim.alive or victim.has_status(&"phase"):
			continue
		if victim.global_position.distance_to(bull.global_position) > CHARGE_REACH:
			continue
		if Melee.is_blocked(match_.get_world_3d().direct_space_state,
				bull.global_position + Vector3.UP, victim.global_position):
			continue
		_charges.erase(charge)
		match_.hurt(victim, bull, CHARGE_DAMAGE, charge.direction * 17.0 + Vector3.UP * 7.0, true, "Boğa hücumu")
		_end_charge.rpc(bull.id, true)
		return
	if charge.left <= 0.0:
		_charges.erase(charge)
		_end_charge.rpc(bull.id, false)


func _land(bull: Fighter, target: Vector3) -> void:
	# Something may have stopped the leap early.
	var spot := target if bull.global_position.distance_to(target) < 4.0 else bull.global_position
	_slam.rpc(bull.id, spot)
	foxi.strike_area(spot, SLAM_RADIUS, bull)
	for victim: Fighter in match_.fighters.values():
		if victim == bull or not victim.alive or victim.is_safe(match_.clock()):
			continue
		var offset := victim.global_position - spot
		if absf(offset.y) > 3.0 or Vector2(offset.x, offset.z).length() > SLAM_RADIUS:
			continue
		match_.hurt(victim, bull, SLAM_DAMAGE, Vector3.UP * 0.5, false, "Yere çakma")
		if victim.alive:
			_set_status.rpc(victim.id, &"airborne", AIRBORNE_SECONDS)


## Bots use an ability now and then, on normal cooldowns.
func _run_bot(bot: Fighter, delta: float) -> void:
	var brain := bot.brain if bot.brain != null else local.autopilot
	var wait: float = _bot_wait.get(bot.id, randf_range(3.0, 6.0)) - delta / BotBrain.ABILITY_WAIT[brain.level if brain != null else BotBrain.Level.NORMAL]
	var follow_up := bot.has_status(&"ignited") or bot.has_status(&"crow") or bot.character == 4 and morvi.can_step(bot)
	if follow_up:
		# The second half of an ability is only possible for a short time.
		wait = minf(wait, BOT_FOLLOW_UP)
	_bot_wait[bot.id] = wait
	if wait > 0.0:
		return
	_bot_wait[bot.id] = randf_range(3.5, 7.0)
	if bot.character == 4 and morvi.can_step(bot) and use(bot, 0):
		return
	var nearest := INF
	for other: Fighter in match_.fighters.values():
		if other != bot and other.alive:
			nearest = minf(nearest, bot.global_position.distance_to(other.global_position))
	if nearest > 20.0:
		return
	if bot.has_status(&"crow"):
		_bot_wait[bot.id] = 0.3
		if nearest < 6.0:
			use(bot, 1)
		return
	if bot.has_status(&"ignited"):
		_bot_wait[bot.id] = 0.3
		if nearest < FismoKit.QUAKE_RADIUS - 1.0:
			use(bot, 2)
		return
	if brain != null and brain.is_waiting():
		# Enough others are at this person already.
		_bot_wait[bot.id] = BOT_FOLLOW_UP
		return
	if bot.character == 5:
		# After a bite the cloud heals and carries him away; the claws cost health.
		if bot.has_status(&"bite") and use(bot, 2):
			return
		if use(bot, ULTIMATE):
			return
		if nearest < DrakKit.CLAWS_RADIUS and bot.health > 30:
			use(bot, 0)
		elif drak.bot_may_pounce(bot) and use(bot, 1):
			_bot_wait[bot.id] = 1.2
		elif bot.health < 50 or nearest > DrakKit.POUNCE_RANGE:
			use(bot, 2)
		else:
			# Waits for a clear line.
			_bot_wait[bot.id] = 0.3
		return
	if bot.character == 6:
		_bot_wait[bot.id] = zappi.play_bot(bot, nearest)
		return
	if bot.character == HanzKit.CHARACTER:
		_bot_wait[bot.id] = hanz.play_bot(bot, nearest)
		return
	if bot.character == ShadKit.CHARACTER:
		_bot_wait[bot.id] = shad.play_bot(bot, nearest)
		return
	if use(bot, ULTIMATE) or (bot.character == 1 and bot.charge_ready and use(bot, 0)):
		return
	use(bot, [0, 2, 0, 1].pick_random())


func _send_rules() -> void:
	if match_.active and multiplayer.is_server():
		_set_rules.rpc(dev_mode, combos.enabled, match_.parry.enabled)

#endregion

#region Everyone

@rpc("authority", "call_local", "reliable")
func _set_rules(on: bool, with_combos: bool, with_parry: bool) -> void:
	combos.enabled = with_combos
	match_.parry.enabled = with_parry
	dev_mode = on
	bar.set_dev_mode(on)


@rpc("authority", "call_local", "reliable")
func _sync_charge(id: int, charge: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.ultimate_charge = charge


@rpc("authority", "call_local", "reliable")
func _perform(id: int, action: int, origin: Vector3, direction: Vector3, target: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	performed.emit(fighter, action)
	if fighter.model != null and GESTURES.has(action):
		fighter.model.play_gesture.callv(GESTURES[action])
	if _kit_of(fighter) != null:
		_kit_of(fighter).perform(fighter, action, origin, direction, target)
		return
	match action:
		Action.TORNADO, Action.BIG_TORNADO:
			_spawn_whirlwind(fighter, action == Action.BIG_TORNADO, origin, direction, target.x)
		Action.WALL_BOOST:
			fighter.statuses[&"cling"] = CLING_SECONDS
			_sound(&"rock_lift", origin)
			get_tree().create_timer(CLING_SECONDS).timeout.connect(_show_wall_boost.bind(id, target))
		Action.DASH:
			# The owner started earlier and may have finished by now.
			if not match_.simulates(fighter):
				fighter.statuses[&"crouch"] = DASH_WINDUP + DASH_MAX_HOLD + 1.0
		Action.REVEAL:
			fighter.statuses[&"reveal"] = REVEAL_SECONDS
			_sound(&"bull_snort", origin)
		Action.CHARGE:
			_attach(&"charge_trail", fighter, CHARGE_SECONDS, 1.2, direction)
			_sound(&"bull_charge", origin)
		Action.RAGE:
			fighter.statuses[&"rage"] = RAGE_SECONDS
			_attach(&"rage_aura", fighter, RAGE_SECONDS, 1.1, direction)
			_sound(&"bull_rage", origin)
		Action.ROCK:
			_lift_boulder(fighter, origin, roundi(target.x))
		Action.LEAP:
			_effect(&"ground_warning", target + Vector3.UP * 0.03, direction,
					LEAP_WINDUP + LEAP_SECONDS, SLAM_RADIUS)
			# The axe comes down exactly on landing.
			get_tree().create_timer(maxf(LEAP_WINDUP + LEAP_SECONDS - 0.42, 0.01)).timeout.connect(_swing_slam.bind(id))
			_attach(&"charge_trail", fighter, LEAP_WINDUP + LEAP_SECONDS, 1.4, direction)
			_sound(&"bull_charge", origin)


func _swing_slam(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if fighter.model != null:
		fighter.model.play_attack(true)
	elif fighter == match_.local_fighter():
		local.play_slam_swing()


@rpc("any_peer", "call_local", "reliable")
func _request_dash(direction: Vector3, power: float) -> void:
	var fighter := match_.sender()
	if not Match.is_sane(direction) or direction.is_zero_approx() or not is_finite(power):
		return
	direction = direction.normalized()
	if fighter != null and fighter.alive and fighter.character == 0:
		_dash(fighter, direction, clampf(power, 0.0, 1.0))


## Host: the second half of a dash that was accepted, once.
func _dash(fighter: Fighter, direction: Vector3, power: float) -> void:
	if not match_.simulates(fighter) and not fighter.has_status(&"crouch"):
		return
	_dashed.rpc(fighter.id, direction, power)
	combos.dashed(fighter)


@rpc("authority", "call_local", "reliable")
func _dashed(id: int, direction: Vector3, power: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if not match_.simulates(fighter):
		fighter.statuses.erase(&"crouch")
	if fighter.model != null:
		fighter.model.release_gesture()
	var at := _seen_position(fighter)
	_effect(&"dash_burst", at, direction, 0.0, lerpf(0.9, 1.7, power))
	_sound(&"wind_burst", at)


func _show_wall_boost(id: int, normal: Vector3) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null and fighter.alive:
		var at := _seen_position(fighter) + Vector3.UP
		_effect(&"wall_burst", at - normal * 0.4, normal, 0.0, 1.6)
		_sound(&"wind_burst", at)


func _spawn_whirlwind(fighter: Fighter, big: bool, origin: Vector3, direction: Vector3, room: float) -> void:
	# Keep unlimited use in dev mode from flooding the arena.
	var mine := _whirlwinds.filter(func(w: Whirlwind) -> bool: return w.owner_id == fighter.id and w.big == big)
	if mine.size() >= (1 if big else 3):
		_end_whirlwind(mine[0])
	var wind := Whirlwind.new()
	wind.owner_id = fighter.id
	wind.big = big
	wind.direction = direction
	wind.travel = room
	if big:
		wind.speed = 5.0
		wind.lifetime = 5.0
		wind.radius = 7.0
		wind.pull_radius = 9.0
		wind.damage_per_tick = 7
		wind.max_damage = 70
	match_.add_child(wind)
	wind.start(origin + direction * minf(5.0 if big else 1.5, room))
	wind.travel = maxf(room - (5.0 if big else 1.5), 0.0)
	wind.dress(EFFECTS[&"big_tornado" if big else &"small_tornado"].instantiate(), 7.0 if big else 1.8)
	_whirlwinds.append(wind)
	CombatEffects.play_at(wind, &"wind_big" if big else &"wind_small", wind.global_position)


func _end_whirlwind(wind: Whirlwind) -> void:
	_whirlwinds.erase(wind)
	if wind.big and multiplayer.is_server():
		for id in wind.touched:
			var victim: Fighter = match_.fighters.get(id)
			if victim != null and victim.alive and wind.touched[id] > wind.age - 1.5:
				_set_status.rpc(id, &"dizzy", DIZZY_SECONDS)
	wind.queue_free()


func _lift_boulder(fighter: Fighter, source: Vector3, boulder_id: int) -> void:
	if not match_.simulates(fighter):
		fighter.statuses[&"lift"] = Boulder.LIFT_SECONDS + Boulder.MAX_CARRY + 1.0
	var boulder := Boulder.new()
	boulder.id = boulder_id
	boulder.owner_id = fighter.id
	boulder.holder = fighter
	match_.add_child(boulder)
	boulder.start(source)
	boulder.reset_physics_interpolation()
	boulder.effect = EFFECTS[&"rock"].instantiate()
	boulder.add_child(boulder.effect)
	boulder.effect.play(60.0, Boulder.VISUAL_RADIUS)
	boulder.effect.tumble = 0.0
	boulder.effect.set_trail(false)
	_boulders.append(boulder)
	_effect(&"ground_scar", source, Vector3.FORWARD, 3.5, 1.7)
	get_tree().create_timer(Boulder.GRIP_SECONDS).timeout.connect(_break_ground.bind(source))
	_sound(&"rock_lift", source)


func _break_ground(at: Vector3) -> void:
	_effect(&"rock_shatter", at, Vector3.FORWARD, 0.0, 0.7)
	_sound(&"rock_break", at)


## Host: the owner lets go of the rock it holds.
func _throw_rock(fighter: Fighter, origin: Vector3, target: Vector3) -> void:
	for boulder in _boulders:
		if boulder.owner_id == fighter.id and not boulder.flying:
			if origin.distance_to(fighter.global_position) > Match.MAX_CLAIM_DISTANCE + 3.0 \
					or not _ray(fighter.global_position + Vector3.UP, origin).is_empty():
				origin = boulder.global_position
			_throw.rpc(boulder.id, origin, target)
			return


@rpc("any_peer", "call_local", "reliable")
func _request_throw(origin: Vector3, target: Vector3) -> void:
	var fighter := match_.sender()
	if not (Match.is_sane(origin) and Match.is_sane(target)):
		return
	if fighter != null and fighter.alive and not fighter.is_disabled():
		_throw_rock(fighter, origin, target)


@rpc("authority", "call_local", "reliable")
func _throw(boulder_id: int, origin: Vector3, target: Vector3) -> void:
	for boulder in _boulders:
		if boulder.id == boulder_id:
			boulder.throw_at(origin, target)
			var thrower: Fighter = match_.fighters.get(boulder.owner_id)
			if thrower != null and not match_.simulates(thrower):
				thrower.statuses.erase(&"lift")
			if thrower != null and thrower.model != null:
				thrower.model.release_gesture()
			_sound(&"wind_burst", boulder.global_position)


@rpc("authority", "call_local", "reliable")
func _shatter(boulder_id: int, at: Vector3) -> void:
	for boulder in _boulders:
		if boulder.id == boulder_id:
			_boulders.erase(boulder)
			boulder.queue_free()
			break
	_effect(&"rock_shatter", at, Vector3.FORWARD, 0.0, 1.0)
	_sound(&"rock_break", at)


@rpc("authority", "call_local", "reliable")
func _end_charge(id: int, hit: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	if match_.simulates(fighter):
		fighter.stop_forced(0.15)
	if not fighter.has_status(&"rage"):
		fighter.stop_attached()
	if fighter == match_.local_fighter():
		local.add_shake(0.9 if hit else 0.4)
	if not hit:
		fighter.statuses[&"stun"] = MISS_STUN_SECONDS


@rpc("authority", "call_local", "reliable")
func _slam(id: int, at: Vector3) -> void:
	_effect(&"ground_slam", at, Vector3.FORWARD, 0.0, SLAM_RADIUS)
	_sound(&"slam", at)
	var me := match_.local_fighter()
	if me == null:
		return
	var distance := me.global_position.distance_to(at)
	if me.id == id:
		local.land_slam()
	if me.id == id or distance < 20.0:
		local.add_shake(1.0 if me.id == id else 1.0 - distance / 25.0)
		local.push_view(Vector3(-2.2, 0.0, 0.0) * (1.0 - distance / 25.0))


@rpc("authority", "call_local", "reliable")
func _set_status(id: int, status: StringName, seconds: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if fighter.is_unstoppable() and status in [&"airborne", &"stun"]:
		return
	if fighter.has_status(&"phase") and status in [&"airborne", &"stun", &"dizzy", &"slow"]:
		return
	fighter.statuses[status] = seconds
	if fighter.is_disabled():
		# Whatever the hands were doing is interrupted.
		fighter.statuses.erase(&"crouch")
		for pose: StringName in [&"lift", &"aim", &"shadow", &"slam", &"beam", &"phase", &"crow", &"soul_crow",
				&"claws", &"pounce", &"feast", &"spark", &"bolt", &"iai", &"guard", &"twin_cut", &"whirl", &"hunt_windup", &"parry"]:
			fighter.statuses.erase(pose)
		if fighter.model != null:
			fighter.model.release_gesture()
		elif fighter == match_.local_fighter():
			local.cancel_gesture()
		match_.parry.interrupt(fighter)
	if status == &"airborne" and match_.simulates(fighter):
		fighter.stop_forced()
		fighter.velocity = Vector3.UP * AIRBORNE_LIFT


func _physics_process(delta: float) -> void:
	if not match_.active:
		return
	_use_gap -= delta
	for fighter: Fighter in match_.fighters.values():
		for status: StringName in fighter.statuses.keys():
			fighter.statuses[status] -= delta
			if fighter.statuses[status] <= 0.0:
				fighter.statuses.erase(status)
		for slot in 3:
			fighter.cooldowns[slot] = maxf(fighter.cooldowns[slot] - delta, 0.0)
		if match_.simulates(fighter):
			_apply_modifiers(fighter)
	_run_pending(delta)
	_run_whirlwinds(delta)
	_run_boulders(delta)
	for kit in _kits:
		kit.tick(delta)
	if multiplayer.is_server() and not match_.over:
		for kit in _kits:
			kit.host_tick(delta)
		_run_host(delta)
	# Debug autopilot plays with abilities too.
	var me := match_.local_fighter()
	if local.autopilot != null and me != null and me.alive:
		_run_bot(me, delta)


func _apply_modifiers(fighter: Fighter) -> void:
	fighter.speed_scale = RAGE_SPEED if fighter.has_status(&"rage") else 1.0
	fighter.control_scale = 1.0
	fighter.gravity_scale = 1.0
	fighter.drag_rate = 0.0
	fighter.drag_lifts = false
	fighter.jump_locked = fighter.has_status(&"crouch")
	if fighter.has_status(&"crouch") or fighter.has_status(&"leap"):
		fighter.speed_scale = 0.2
	if fighter.has_status(&"lift"):
		fighter.speed_scale *= 0.7 if _is_carrying(fighter) else 0.3
	if fighter.has_status(&"stun"):
		fighter.speed_scale = 0.0
	if fighter.has_status(&"airborne"):
		fighter.gravity_scale = AIRBORNE_GRAVITY
		fighter.control_scale = 0.15
	if fighter.has_status(&"rush"):
		fighter.speed_scale *= Rewards.RUSH_SPEED
	for kit in _kits:
		kit.modify(fighter)


func _run_whirlwinds(delta: float) -> void:
	for wind: Whirlwind in _whirlwinds.duplicate():
		var tick := wind.advance(delta)
		for fighter: Fighter in match_.fighters.values():
			if fighter.id == wind.owner_id or not fighter.alive:
				continue
			if wind.distance_to(_seen_position(fighter)) < wind.radius:
				fighter.statuses[&"caught"] = 0.15
			if match_.simulates(fighter) and not fighter.has_status(&"airborne"):
				wind.drag(fighter)
			if tick and multiplayer.is_server():
				_hurt_by_wind(wind, fighter)
		if wind.is_finished():
			_end_whirlwind(wind)


func _hurt_by_wind(wind: Whirlwind, victim: Fighter) -> void:
	var attacker: Fighter = match_.fighters.get(wind.owner_id)
	if attacker == null or victim.has_status(&"phase") or wind.distance_to(victim.global_position) > wind.radius:
		return
	wind.touched[victim.id] = wind.age
	var amount := mini(wind.damage_per_tick, wind.max_damage - wind.dealt.get(victim.id, 0))
	if amount > 0:
		wind.dealt[victim.id] = wind.dealt.get(victim.id, 0) + amount
		match_.hurt(victim, attacker, amount, Vector3.ZERO, not wind.big, "Kasırga" if wind.big else "Hortum")
		if not wind.big:
			combos.wind_hit(attacker, victim)


func _run_boulders(delta: float) -> void:
	for boulder: Boulder in _boulders.duplicate():
		var before := boulder.advance(delta)
		if not boulder.flying or not multiplayer.is_server():
			continue
		var attacker: Fighter = match_.fighters.get(boulder.owner_id)
		for victim: Fighter in match_.fighters.values():
			if victim.id == boulder.owner_id or not victim.alive or attacker == null or victim.has_status(&"phase"):
				continue
			var low := victim.global_position + Vector3.UP * 0.4
			var points := Geometry3D.get_closest_points_between_segments(
					before, boulder.global_position, low, low + Vector3.UP * 1.0)
			if points[0].distance_to(points[1]) < Boulder.RADIUS + Melee.BODY_RADIUS:
				var push := boulder.velocity.normalized() * 10.0
				_shatter.rpc(boulder.id, points[0])
				match_.hurt(victim, attacker, ROCK_DAMAGE, Vector3(push.x, 4.5, push.z), true, "Kaya")
				combos.rock_hit(attacker)
				break
		if not _boulders.has(boulder):
			continue
		if attacker != null and foxi.strike_line(before, boulder.global_position, Boulder.RADIUS, attacker):
			_shatter.rpc(boulder.id, boulder.global_position)
			continue
		var wall := _ray(before, boulder.global_position)
		if not wall.is_empty():
			_shatter.rpc(boulder.id, wall.position)


func _process(delta: float) -> void:
	var me := match_.local_fighter()
	# Tints belong to the eyes of the fighter, not to the free camera.
	_update_screen(null if local.free_view else me, delta)
	_update_aids(me)
	combos.show_progress(me)
	if me == null:
		return
	_update_reveal(me)
	bar.set_character(me.character)
	for slot in 3:
		var left := 0.0 if dev_mode or (slot == 2 and combos.spends_hook(me)) else me.cooldowns[slot]
		bar.set_slot(slot, left, combos.cooldown(me.character, slot), _is_active(me, slot))
	bar.set_icon_override(0, me.character == 4 and morvi.can_step(me))
	bar.set_icon_override(1, me.character == ShadKit.CHARACTER and me.has_status(&"umbral"))
	var needed := ULTIMATE_COST[me.character]
	var points := mini(me.ultimate_charge / CHARGE_PER_POINT, needed)
	bar.set_ultimate(points, needed, dev_mode or points >= needed)


## The rock is off the ground and only waits to be thrown.
func _is_carrying(me: Fighter) -> bool:
	for item in _pending:
		if is_same(item.fighter, me) and item.action == Action.ROCK:
			return item.left <= 0.0
	return false


## Throw hologram and dash charge of the local player.
func _update_aids(me: Fighter) -> void:
	_ring.power = _dash_power(me) if me != null else -1.0
	if _ring.power >= 0.0:
		local.add_shake(_ring.power * 0.3)
	if me != null and me.alive and me.has_status(&"aim"):
		var hit := foxi.trace_hook(me, me.global_position, me.look_yaw, me.look_pitch)
		var eye := local.camera.global_position
		var end: Vector3 = hit.point if not hit.is_empty() \
				else eye + Melee.aim_direction(me.look_yaw, me.look_pitch) * FoxiKit.HOOK_RANGE
		_preview.display_line(foxi._hand(me), end, hit.get("normal", Vector3.UP), not hit.is_empty(),
				hit.get("victim") != null, eye)
		return
	if me == null or not me.alive or not me.has_status(&"lift"):
		_preview.hide()
		return
	var bodies: Array[Vector3] = []
	for other: Fighter in match_.fighters.values():
		if other != me and other.alive:
			bodies.append(_seen_position(other))
	_preview.display(_throw_origin(me), _aim_point(me, 90.0), bodies, local.camera.global_position)


func _update_screen(me: Fighter, delta: float) -> void:
	if me == null or not me.alive:
		_screen.blend_to(0.0, 0.0, Color.BLACK, delta)
	elif me.has_status(&"reveal"):
		_screen.blend_to(0.85, 0.8, Color(0.05, 0.0, 0.02), delta)
	elif me.has_status(&"rage"):
		_screen.blend_to(0.0, 0.6, Color(0.95, 0.25, 0.05), delta)
	elif me.has_status(&"smoked"):
		_screen.blend_to(0.5, 1.0, Color(0.32, 0.08, 0.45), delta)
	elif me.has_status(&"hunted"):
		_screen.blend_to(0.3, 0.85, Color(0.35, 0.05, 0.5), delta)
	elif me.has_status(&"prey"):
		_screen.blend_to(0.4, 0.95, Color(0.6, 0.0, 0.03), delta)
	elif me.has_status(&"umbra"):
		_screen.blend_to(0.6, 0.9, Color(0.0, 0.10, 0.06), delta)
	elif me.has_status(&"guard"):
		_screen.blend_to(0.0, 0.16, Color(0.08, 0.35, 1.0), delta)
	elif me.has_status(&"phase"):
		_screen.blend_to(0.55, 0.75, Color(0.2, 0.03, 0.4), delta)
	elif me.has_status(&"vanished"):
		_screen.blend_to(0.45, 0.55, Color(0.25, 0.1, 0.45), delta)
	elif me.has_status(&"charged"):
		_screen.blend_to(0.0, 0.7, Color(1.0, 0.82, 0.08), delta)
	elif me.has_status(&"burning"):
		_screen.blend_to(0.0, 0.75, Color(1.0, 0.35, 0.02), delta)
	elif me.has_status(&"blood_cloud"):
		_screen.blend_to(0.0, 0.5, Color(0.7, 0.02, 0.06), delta)
	elif me.shield > 0:
		_screen.blend_to(0.0, 0.4, Color(1.0, 0.62, 0.1), delta)
	elif me.has_status(&"caught") or me.has_status(&"dizzy"):
		_screen.blend_to(0.0, 0.5, Color(0.1, 0.45, 0.5), delta)
	else:
		_screen.blend_to(0.0, 0.0, Color.BLACK, delta)


func _is_active(me: Fighter, slot: int) -> bool:
	if me.character == 1:
		return (slot == 0 and me.charge_ready and me.has_status(&"reveal")) or (slot == 1 and me.has_status(&"rage")) \
				or (slot == 2 and me.has_status(&"lift"))
	if me.character == 2:
		return (slot == 1 and me.has_status(&"vanished")) or (slot == 2 and me.has_status(&"aim"))
	if me.character == 3:
		return (slot == 1 and me.shield > 0) or (slot == 2 and me.has_status(&"ignited"))
	if me.character == 4:
		return (slot == 0 and (me.has_status(&"phase") or me.has_status(&"soul"))) or (slot == 1 and me.has_status(&"crow"))
	if me.character == 5:
		return (slot == 0 and me.has_status(&"claws")) or (slot == 1 and me.has_status(&"pounce")) \
				or (slot == 2 and me.has_status(&"blood_cloud"))
	if me.character == 6:
		return (slot == 1 and me.has_status(&"conductor")) or (slot == 2 and me.has_status(&"rod"))
	if me.character == HanzKit.CHARACTER:
		return (slot == 1 and me.has_status(&"guard")) or (slot == 2 and me.has_status(&"edge"))
	if me.character == ShadKit.CHARACTER:
		return (slot == 0 and me.has_status(&"chain")) or (slot == 1 and me.has_status(&"umbral")) \
				or (slot == 2 and me.has_status(&"sharp"))
	return slot == 2 and me.has_status(&"crouch")


## Red silhouettes: everyone for the Bulli who used it and for a
## Drak who fed from behind, and whoever fell for the
## decoy of the local Foxi.
func _update_reveal(me: Fighter) -> void:
	var all := me.alive and me.has_status(&"reveal")
	for fighter: Fighter in match_.fighters.values():
		if fighter.model == null or fighter == me:
			continue
		var on := all or (fighter.has_status(&"marked") and fighter.marked_by == me.id)
		if not fighter.has_meta("revealed") and not on:
			continue
		if not fighter.has_meta("revealed") or fighter.get_meta("revealed") != [on, fighter.model]:
			fighter.set_meta("revealed", [on, fighter.model])
			fighter.model.set_highlight(on)


func _seen_position(fighter: Fighter) -> Vector3:
	return fighter.visual.global_position if fighter.visual != null else fighter.global_position


func _effect(effect: StringName, at: Vector3, facing: Vector3, duration: float, radius: float) -> Node3D:
	var node: Node3D = EFFECTS[effect].instantiate()
	match_.add_child(node)
	node.global_position = at
	if Vector2(facing.x, facing.z).length() > 0.01:
		node.rotation.y = atan2(-facing.x, -facing.z)
	node.play(duration, radius)
	return node


## An effect that follows a fighter. Own effects trail behind the camera.
func _attach(effect: StringName, fighter: Fighter, duration: float, radius: float, facing: Vector3) -> Node3D:
	var node: Node3D = EFFECTS[effect].instantiate()
	(fighter.visual if fighter.visual != null else fighter as Node3D).add_child(node)
	node.global_rotation.y = atan2(-facing.x, -facing.z)
	node.play(duration, radius)
	fighter.attached.append(node)
	if not match_.through_eyes(fighter):
		return node
	# Keep the view clear in first person.
	if effect == &"charge_trail":
		node.global_position += facing * 2.4 + Vector3.DOWN * 0.55
	spare_view(node)
	return node


## Particles around the own camera would only cover the picture.
func spare_view(node: Node3D) -> void:
	node.set_meta("spare", true)
	for particles in node.find_children("*", "CPUParticles3D", true, false):
		particles.hide()


func _sound(sound: StringName, at: Vector3) -> void:
	CombatEffects.play_at(match_, sound, at)

#endregion
