class_name HorrorPowers
extends RefCounted
## What only one kind of hunter can do. The witch: an arm that shoots out for metres and drags somebody in,
## and a way up through the floor under whoever stands still too long. The mimic: the look of a survivor,
## torn open by its first blow, and arms that take hold of whoever trusts it. The host decides, every copy of the game shows.

const REACH := 20.0
## The warning before the arm shoots out, and the time the hand is on its way.
const REACH_WINDUP := 0.5
const REACH_FLIGHT := 0.45
const REACH_PAUSE := 9.0
const DRAG_SPEED := 12.0
const DRAG_SECONDS := 2.8
## The arm as it is shown: when it breaks for the first time and how far it creeps out during the warning,
## how long it needs to fold in again, and how long after a miss.
const CREEP_FROM := 0.22
const CREEP := 3.2
const HOME_SECONDS := 0.55
const MISS_FALL := 0.24
const MISS_HOME := 1.2
## Seconds somebody has to stand still, seconds between the crack in the floor and the witch.
const STILL_SECONDS := 4.0
const SINK_SECONDS := 1.0
const SINK_REACH := 32.0
const SINK_PAUSE := 24.0
const SINK_CATCH := 1.5
## How long the mimic stays torn open after its last attack.
const BARE_SECONDS := 6.0
## How near the disguised mimic has to be to take hold of somebody, and the wait before it can try again.
const EMBRACE_REACH := 1.5
const EMBRACE_PAUSE := 8.0
## The bit of the flags by which the others know that the mimic wears its skin.
const MASKED := 128

const KEYS := ["", "E: uzun kol  •  Q: yerden çık", "Sağ tık: tut  •  E: kılık değiştir"]
## [before a leap, over a prey, from afar]
const VOICES := [["growl", "roar", "howl"], ["hiss", "shriek", "shriek"], ["gurgle", "squeal", "squeal"]]

var game: Node3D

# Host.
var _due: Dictionary = {}
var _grabs: Dictionary = {}
var _sinks: Dictionary = {}
var _ready_at: Dictionary = {}
var _still: Dictionary = {}

# Own hunter.
var reach_wait := 0.0
var sink_wait := 0.0
var bare_left := 0.0
var embrace_wait := 0.0
## Torn by a miss: for so long the skin does not close, whatever the player wants.
var _torn := 0.0
var _rooted := 0.0
var _note := ""
var _note_left := 0.0
## Who drags the own body along; 0 for nobody.
var dragged_by := 0
var _flight_left := 0.0

# Shown: wolf -> {phase, t, hand, from, at, prey, limb, joints} for arms, wolf -> age for those coming up.
var _arms: Dictionary = {}
var _rising: Dictionary = {}
var _me := 0


func _init(of: Node3D) -> void:
	game = of


func clear() -> void:
	for id: int in _arms.keys():
		_put_away(id)
	for held: Dictionary in [_due, _grabs, _sinks, _ready_at, _still, _arms, _rising]:
		held.clear()
	reach_wait = 0.0
	sink_wait = 0.0
	bare_left = 0.0
	embrace_wait = 0.0
	_torn = 0.0
	_rooted = 0.0
	_note_left = 0.0
	dragged_by = 0


func rename(old: int, new: int) -> void:
	for held: Dictionary in [_ready_at, _still, _arms, _rising]:
		if held.has(old):
			held[new] = held[old]
			held.erase(old)
	for wolf: int in _grabs.keys():
		if wolf == old or _grabs[wolf].prey == old:
			_let_go(wolf)
	drop(old)


## Whatever this hunter was about to do does not happen.
func drop(id: int) -> void:
	if _grabs.has(id):
		_let_go(id)
	_due.erase(id)
	_sinks.erase(id)


#region Own keys

func masked() -> bool:
	return game._kind == HorrorRules.Kind.MIMIC and game._role == HorrorRules.Role.WOLF and bare_left <= 0.0


## The skin splits: it can strike now, and everybody sees what it is.
func bare() -> void:
	bare_left = BARE_SECONDS


func rooted() -> bool:
	return _rooted > 0.0


func press(key: int) -> void:
	if key == KEY_E and game._kind == HorrorRules.Kind.MIMIC and _torn > 0.0:
		_say("Derin henüz kapanmadı")
	elif key == KEY_E and game._kind == HorrorRules.Kind.MIMIC:
		bare_left = 0.0 if bare_left > 0.0 else BARE_SECONDS
	elif key == KEY_E and game._kind == HorrorRules.Kind.WITCH and reach_wait <= 0.0:
		reach_wait = REACH_PAUSE
		_rooted = REACH_WINDUP + REACH_FLIGHT + 0.25
		game._act.rpc_id(1, "reach", 0)
	elif key == KEY_Q and game._kind == HorrorRules.Kind.WITCH and sink_wait <= 0.0:
		sink_wait = SINK_PAUSE
		game._act.rpc_id(1, "sink", 0)


## Takes hold of the one in front, who thinks it is a friend. With nobody there its skin splits.
func embrace() -> void:
	if embrace_wait > 0.0:
		_say("Tekrar tutmak için %d sn" % ceili(embrace_wait))
		return
	embrace_wait = EMBRACE_PAUSE
	# Committed until the host has answered: no other key in between.
	_rooted = maxf(_rooted, 0.35)
	game._act.rpc_id(1, "embrace", 0)


func _say(text: String) -> void:
	_note = text
	_note_left = 2.0


## Before the own body moves.
func tick(delta: float) -> void:
	reach_wait = maxf(reach_wait - delta, 0.0)
	sink_wait = maxf(sink_wait - delta, 0.0)
	_rooted = maxf(_rooted - delta, 0.0)
	_flight_left = maxf(_flight_left - delta, 0.0)
	_note_left = maxf(_note_left - delta, 0.0)
	bare_left = maxf(bare_left - delta, 0.0)
	embrace_wait = maxf(embrace_wait - delta, 0.0)
	_torn = maxf(_torn - delta, 0.0)


## The own body is pulled over the floor by the arm. True while it is.
func drag(body: CharacterBody3D) -> bool:
	if dragged_by == 0 or not game._bodies.has(dragged_by):
		dragged_by = 0
		return false
	# The hand is still on its way.
	if _flight_left > 0.0:
		return false
	var way: Vector3 = game._bodies[dragged_by].pos - body.global_position
	way.y = 0.0
	# In jerks, as joint after joint folds; on the whole just as fast.
	var jerk := 0.55 + 0.707 * absf(sin(Time.get_ticks_msec() / 1000.0 * 13.0))
	body.velocity = way.normalized() * DRAG_SPEED * jerk if way.length() > 0.9 else Vector3.ZERO
	# Over the furniture, not caught on it.
	var mask := body.collision_mask
	body.collision_mask = 1
	body.move_and_slide()
	body.collision_mask = mask
	return true


func told() -> String:
	if game.takedown.mine():
		return ""
	if _note_left > 0.0:
		return _note
	var text: String = KEYS[game._kind]
	if game._kind == HorrorRules.Kind.WITCH:
		text = "E: uzun kol%s  •  Q: yerden çık%s" % [_wait_text(reach_wait), _wait_text(sink_wait)]
	elif game._kind == HorrorRules.Kind.MIMIC:
		if not masked():
			text = "CANAVARSIN  %d sn%s" % [ceili(bare_left), "" if _torn > 0.0 else "  •  E: insana dön"]
		elif embrace_wait <= 0.0 and at_arms_length(_me) != 0:
			text = "SAĞ TIK: TUT, BIRAKMA"
		else:
			text = "İNSAN KILIĞINDASIN  •  Sağ tık: tut%s  •  E: derini yırt" % _wait_text(embrace_wait)
	return text


static func _wait_text(left: float) -> String:
	return " (%d)" % ceili(left) if left > 0.0 else ""

#endregion

#region Host

func ready(id: int, what: String) -> bool:
	return game.rules.clock >= _ready_at.get([id, what], 0.0)


## Rooted by its own arm or on its way through the floor.
func busy(id: int) -> bool:
	return _due.has(id) or _grabs.has(id) or _sinks.has(id)


func grabbed(id: int) -> bool:
	return _grabs.values().any(func(grab: Dictionary) -> bool: return grab.prey == id)


func act(id: int, what: String) -> void:
	var rules: HorrorRules = game.rules
	if not rules.is_wolf(id) or rules.kind_of(id) != (HorrorRules.Kind.MIMIC if what == "embrace" else HorrorRules.Kind.WITCH) \
			or busy(id) or not ready(id, what) or rules.clock < rules.players[id].stunned_until or rules.players[id].prey != 0 or rules.phase == HorrorRules.Phase.OVER:
		return
	if what == "embrace":
		_embrace(id)
	elif what == "reach":
		_ready_at[[id, what]] = rules.clock + REACH_PAUSE - 0.2
		_due[id] = rules.clock + REACH_WINDUP
		game._event.rpc("reach", [id])
	elif what == "sink":
		var prey := _standing_still(id)
		if prey == 0:
			game._tell(id, "nobody_still", [])
			return
		_ready_at[[id, what]] = rules.clock + SINK_PAUSE - 0.2
		_sinks[id] = {"at": rules.clock + SINK_SECONDS, "spot": game._bodies[prey].pos, "prey": prey}
		game._event.rpc("sink", [id, game._bodies[prey].pos])


## Face to face: it has them, or everybody sees what it is.
func _embrace(id: int) -> void:
	if game._bodies[id].flags & MASKED == 0:
		game._tell(id, "embrace_off", [])
		return
	_ready_at[[id, "embrace"]] = game.rules.clock + EMBRACE_PAUSE - 0.2
	var prey := at_arms_length(id)
	if prey != 0:
		game.rules.pin(id, prey)
		return
	game.rules.players[id].stunned_until = maxf(game.rules.players[id].stunned_until, game.rules.clock + game.MISS_PAUSE)
	game._event.rpc("embrace_miss", [id])


## The nearest survivor on their feet right in front of a mimic, 0 for nobody.
func at_arms_length(id: int) -> int:
	if not game._bodies.has(id):
		return 0
	var ahead: Vector3 = Basis(Vector3.UP, game._bodies[id].yaw) * Vector3.FORWARD
	var best := 0
	var near := EMBRACE_REACH
	for other: int in game._bodies:
		var entry: Dictionary = game._bodies[other]
		if entry.role != HorrorRules.Role.SURVIVOR or entry.state != HorrorRules.State.UP or game._hosting and not game.rules.can_pin(id, other):
			continue
		var way: Vector3 = entry.pos - game._bodies[id].pos
		var flat := Vector2(way.x, way.z)
		if absf(way.y) < 1.2 and flat.length() < near and flat.normalized().dot(Vector2(ahead.x, ahead.z)) > 0.5 and game._sees(id, other):
			best = other
			near = flat.length()
	return best


## The nearest who has not moved for a while.
func _standing_still(id: int) -> int:
	var best := 0
	var near := SINK_REACH
	for other: int in _still:
		if game._bodies.has(other) and _still[other].seconds >= STILL_SECONDS and game.rules.can_pin(id, other) \
				and game._flat_gap(id, other) < near:
			near = game._flat_gap(id, other)
			best = other
	return best


func run(delta: float) -> void:
	var rules: HorrorRules = game.rules
	for id: int in game._bodies:
		if rules.is_wolf(id):
			continue
		var held: Dictionary = _still.get_or_add(id, {"at": game._bodies[id].pos, "seconds": 0.0})
		held.seconds += delta
		if held.at.distance_to(game._bodies[id].pos) > 0.6 or rules.state_of(id) != HorrorRules.State.UP:
			held.at = game._bodies[id].pos
			held.seconds = 0.0
	for id: int in _due.keys():
		if not game._bodies.has(id) or rules.clock < rules.players[id].stunned_until:
			_due.erase(id)
		elif rules.clock >= _due[id]:
			_due.erase(id)
			_shoot(id)
	for id: int in _grabs.keys():
		_pull(id, delta)
	for id: int in _sinks.keys():
		if not game._bodies.has(id):
			_sinks.erase(id)
		elif rules.clock >= _sinks[id].at:
			_rise(id)


## The arm goes to whoever stands nearest to the middle of where she faces.
func _shoot(id: int) -> void:
	var from: Vector3 = game._bodies[id].pos
	var ahead: Vector3 = Basis(Vector3.UP, game._bodies[id].yaw) * Vector3.FORWARD
	var best := 0
	var score := cos(deg_to_rad(15.0))
	for other: int in game._bodies:
		var way: Vector3 = game._bodies[other].pos - from
		way.y = 0.0
		# From the ceiling, whoever is right beneath her too.
		var fits := 1.0 if way.length() < 1.6 else way.normalized().dot(ahead)
		if other != id and way.length() < REACH and fits > score and game.rules.can_pin(id, other) and not grabbed(other) and game._sees(id, other):
			score = fits
			best = other
	if best != 0:
		_grabs[id] = {"prey": best, "from": game.rules.clock + REACH_FLIGHT, "until": game.rules.clock + DRAG_SECONDS}
		game._event.rpc("grab", [id, best])
		return
	var chest := from + Vector3.UP * 1.1
	var end := chest + ahead * REACH * 0.8
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, end, 1))
	game.rules.players[id].stunned_until = maxf(game.rules.players[id].stunned_until, game.rules.clock + game.MISS_PAUSE)
	game._event.rpc("reach_miss", [id, end if hit.is_empty() else hit.position])


func _pull(id: int, delta: float) -> void:
	var rules: HorrorRules = game.rules
	var grab: Dictionary = _grabs[id]
	var prey: int = grab.prey
	if not game._bodies.has(id) or not game._bodies.has(prey) or rules.state_of(prey) != HorrorRules.State.UP \
			or rules.clock > grab.until or rules.clock < rules.players[id].stunned_until or rules.phase == HorrorRules.Phase.OVER:
		_let_go(id)
		return
	if rules.clock < grab.from:
		return
	if game._solo and prey == game.BOT:
		var way: Vector3 = game._bodies[id].pos - game._bot.at
		way.y = 0.0
		game._bot.place(game._bot.at + way.limit_length(DRAG_SPEED * delta))
		game._bodies[prey].pos = game._bot.at
	if game._flat_gap(id, prey) < 1.5 and rules.can_pin(id, prey):
		_let_go(id)
		rules.pin(id, prey)


func _let_go(id: int) -> void:
	var prey: int = _grabs[id].prey
	_grabs.erase(id)
	game._event.rpc("let_go", [id, prey])


## A friend's knife on the arm or on the witch herself. True when it freed somebody.
func cut(friend: int) -> bool:
	var at := _flat(game._bodies[friend].pos)
	for id: int in _grabs.keys():
		var prey: int = _grabs[id].prey
		if prey == friend or not game._bodies.has(id) or not game._bodies.has(prey):
			continue
		var on := Geometry2D.get_closest_point_to_segment(at, _flat(game._bodies[id].pos), _flat(game._bodies[prey].pos))
		if on.distance_to(at) < 1.9:
			_let_go(id)
			game.rules.players[id].stunned_until = game.rules.clock + HorrorRules.STUN_SECONDS
			game.rules.players[prey].safe_until = game.rules.clock + HorrorRules.SAFE_AFTER_FREE
			game._event.rpc("arm_cut", [id, Vector3(on.x, 1.1, on.y)])
			return true
	return false


func _rise(id: int) -> void:
	var sink: Dictionary = _sinks[id]
	_sinks.erase(id)
	var spot: Vector3 = sink.spot
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	# Right beside where they stood, on the side with the most room.
	var way := Vector3.FORWARD
	var room := 0.0
	for i in 8:
		var try := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8)
		var from := spot + Vector3.UP * 0.6
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + try * 1.6, 1))
		var far := 1.6 if hit.is_empty() else from.distance_to(hit.position)
		if far > room + 0.01:
			room = far
			way = try
	spot += way * clampf(room - 0.5, 0.0, 0.8)
	spot.y = 0.05
	var entry: Dictionary = game._bodies[id]
	entry.pos = spot
	# Her own game still reports the old place for a moment.
	entry["held_until"] = game.rules.clock + 0.5
	if game._solo and id == game.BOT:
		game._bot.place(spot)
	game._event.rpc("rise", [id, spot, atan2(way.x, way.z)])
	if game._bodies.has(sink.prey) and game._flat_gap(id, sink.prey) < SINK_CATCH:
		game.rules.pin(id, sink.prey)


static func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)

#endregion

#region Shown everywhere

## True when the event was one of these.
func event(what: String, args: Array, me: int) -> bool:
	if what == "nobody_still":
		sink_wait = 1.5
		_say("Yerinde duran kimse yok")
		return true
	if what == "embrace_off":
		embrace_wait = 0.5
		return true
	if what not in ["embrace_miss", "reach", "grab", "reach_miss", "let_go", "arm_cut", "sink", "rise"]:
		return false
	var id: int = args[0]
	if not game._bodies.has(id):
		return true
	var at: Vector3 = game._bodies[id].pos
	match what:
		"embrace_miss":
			game._play_at("swing", at, 14.0, 2.0)
			if id == me:
				bare()
				_torn = BARE_SECONDS
				_say("ISKALADIN! Derin yırtıldı")
				game._play_at("flesh", at, 24.0, 2.0)
				game._play_at("squeal", at, 32.0, -2.0)
				game.punch(0.35)
				if game._claws != null:
					game._claws.swipe(1)
		"reach":
			_arm_of(id)
			game._play_at("creak", at, 26.0, 2.0)
		"grab":
			_shift(id, "shoot").prey = args[1]
			if game._bodies.has(args[1]) and args[1] != me:
				game._play_at("scream", game._bodies[args[1]].pos, 60.0, 2.0)
			if args[1] == me:
				dragged_by = id
				_flight_left = REACH_FLIGHT
				game.punch(0.8)
				game._voice(&"scream", -4.0, true).play()
			if id == me:
				_rooted = DRAG_SECONDS
		"reach_miss":
			_shift(id, "shoot").at = args[1]
			game._play_at("swing", args[1], 18.0, 3.0)
		"let_go":
			if _arms.has(id):
				_shift(id, "home")
			if args[1] == me:
				dragged_by = 0
			if id == me:
				_rooted = 0.25
		"arm_cut":
			game.blood.hit(args[1], Vector3.UP, 1.4)
			game._play_at("splat", args[1], 30.0, 4.0)
			game._play_at("shriek", at, 45.0, 3.0)
		"sink":
			game._play_at("whisper", args[1], 16.0, 7.0)
			game._play_at("creak", args[1], 16.0, -2.0)
			game.blood.rift(args[1], SINK_SECONDS * 0.9, 0.9)
			_rising[id] = {"age": 0.0, "up": false}
			if id == me:
				_rooted = SINK_SECONDS
				game.ui.hud.fade_out(SINK_SECONDS)
		"rise":
			_rising[id] = {"age": 0.0, "up": true}
			game._play_at("shriek", args[1], 40.0, 4.0)
			game._bodies[id].pos = args[1]
			if id == me:
				game._body.teleport(args[1])
				game._cling = Vector3.ZERO
				game._surface = Vector3.UP
				game._yaw = args[2]
				game._pitch = 0.0
				_rooted = 0.3
	return true


func _bleed(prey: int, from: int, strength: float) -> void:
	var at: Vector3 = game._bodies[prey].pos
	game.blood.hit(at + Vector3.UP * 1.15, at - game._bodies[from].pos + Vector3.UP * 0.2, strength)


## Every frame: arms out and in, bodies out of the floor, faces on and off.
func follow(delta: float, me: int) -> void:
	_me = me
	for id: int in _arms.keys():
		if not game._bodies.has(id):
			_put_away(id)
			continue
		_draw_arm(id, delta, me)
	for id: int in _rising.keys():
		var rise: Dictionary = _rising[id]
		rise.age += delta
		var creature: HorrorCreature = game._bodies[id].creature if game._bodies.has(id) else null
		var sunk := 2.3 * (1.0 - ease(clampf(rise.age / 0.32, 0.0, 1.0), 0.4)) if rise.up else 2.3 * smoothstep(0.1, 0.9, rise.age)
		if creature != null:
			creature.sunk = sunk
		if rise.up and rise.age > 0.4:
			_rising.erase(id)
	for id: int in game._bodies:
		var entry: Dictionary = game._bodies[id]
		if entry.get("mask") != null:
			_wear(id, me)


## Whether these are the player's own arms.
func _owns(id: int) -> bool:
	return id == _me and is_instance_valid(game._claws)


func _arm_of(id: int) -> Dictionary:
	if not _arms.has(id):
		var limb := HorrorLongArm.new()
		limb.visible = false
		game.add_child(limb)
		_arms[id] = {"phase": "creep", "t": 0.0, "hand": Vector3.INF, "from": Vector3.INF, "at": Vector3.INF, "prey": 0, "limb": limb, "joints": 0}
	return _arms[id]


func _shift(id: int, phase: String) -> Dictionary:
	var arm := _arm_of(id)
	arm.phase = phase
	arm.t = 0.0
	arm.from = arm.hand
	return arm


func _put_away(id: int) -> void:
	if is_instance_valid(_arms[id].limb):
		_arms[id].limb.queue_free()
	_arms.erase(id)
	var creature: HorrorCreature = game._bodies[id].creature if game._bodies.has(id) else null
	for arms: Node3D in [creature, game._claws]:
		if is_instance_valid(arms) and (arms == creature or _owns(id)):
			arms.reach_out = 0.0
			arms.reach_broken = false
			arms.reach_holds = false


## Not one smooth way from 0 to 1 but so many hard thrusts, each a little too far.
static func _thrusts(t: float, count: int) -> float:
	var on := clampf(t, 0.0, 1.0) * count
	var part := on - floorf(on)
	return minf((floorf(on) + smoothstep(0.0, 0.45, part) * (1.0 + 0.18 * sin(part * PI))) / count, 1.0)


func _draw_arm(id: int, delta: float, me: int) -> void:
	var arm: Dictionary = _arms[id]
	arm.t += delta
	var limb: HorrorLongArm = arm.limb
	var creature: HorrorCreature = game._bodies[id].creature
	var own: bool = _owns(id)
	if creature == null and not own:
		_put_away(id)
		return
	var foot: Vector3 = game._body.global_position if own else creature.global_position
	var ahead: Vector3 = Basis(Vector3.UP, game._yaw) * Vector3.FORWARD if own else creature.heading
	# While it gathers, the hand trembles before her at arm's length.
	var rest := foot + ahead * 0.85 + Vector3.UP * 1.3
	var root: Vector3 = game._claws.wrist() if own else creature.joint("hand_R").origin
	if own:
		rest = game._camera.global_transform * Vector3(0.3, -0.12, -0.75)
	if arm.hand == Vector3.INF:
		arm.hand = rest
	if arm.from == Vector3.INF:
		arm.from = rest
	var raised := 1.0
	var tension := 0.0
	var grip := 0.0
	match arm.phase:
		"creep":
			raised = smoothstep(0.0, 0.2, arm.t)
			var far := CREEP
			var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(rest, rest + ahead * (CREEP + 0.3), 1))
			if not hit.is_empty():
				far = maxf(rest.distance_to(hit.position) - 0.3, 0.0)
			arm.hand = rest + ahead * far * _thrusts((arm.t - CREEP_FROM) / (REACH_WINDUP - CREEP_FROM), 2)
			# The host called it off, or its word is late.
			if arm.t > REACH_WINDUP + 0.5:
				_shift(id, "home")
		"shoot":
			if arm.prey != 0:
				arm.at = _held_at(arm.prey, me, root)
			arm.hand = arm.from.lerp(arm.at, _thrusts(arm.t / REACH_FLIGHT, 4))
			if arm.t >= REACH_FLIGHT:
				_shift(id, "hold" if arm.prey != 0 else "fall")
				if arm.prey != 0 and game._bodies.has(arm.prey):
					game._play_at("splat", game._bodies[arm.prey].pos, 26.0, 2.0)
					_bleed(arm.prey, id, 0.8)
		"hold":
			arm.hand = _held_at(arm.prey, me, root)
			grip = clampf(arm.t / 0.28, 0.0, 1.0)
			# A yank, then the joints fold one after the other.
			tension = smoothstep(0.0, 0.12, arm.t) * (1.0 - 0.6 * smoothstep(0.3, 0.8, arm.t))
		"fall":
			# Nobody there: the hand drops, and its nails scrape all the way back.
			var floor_at := Vector3(arm.from.x, foot.y + 0.1, arm.from.z)
			arm.hand = arm.from.lerp(floor_at, ease(clampf(arm.t / MISS_FALL, 0.0, 1.0), 2.2))
			if arm.t >= MISS_FALL:
				_shift(id, "crawl")
				game._play_at("flesh", arm.hand, 18.0, -2.0)
		"crawl":
			var back := _thrusts(arm.t / MISS_HOME, 5)
			var low := Vector3(rest.x, foot.y + 0.1, rest.z)
			arm.hand = arm.from.lerp(low, back).lerp(rest, smoothstep(0.75, 1.0, arm.t / MISS_HOME))
			grip = 0.35 + 0.35 * sin(arm.t * 26.0)
		"home":
			arm.hand = arm.from.lerp(rest, _thrusts(arm.t / HOME_SECONDS, 3))
			raised = 1.0 - smoothstep(0.8, 1.0, arm.t / HOME_SECONDS)
	# Over the prey both hands are needed at once.
	var pinned: bool = arm.phase == "home" and (creature != null and creature.mauling or own and game.takedown.mine())
	if pinned or arm.phase == "crawl" and arm.t >= MISS_HOME or arm.phase == "home" and arm.t >= HOME_SECONDS:
		_put_away(id)
		return
	limb.tension = tension
	limb.grip = grip
	limb.lay(root, arm.hand, delta)
	_crack(arm, root, me)
	if creature != null:
		creature.reach_at = arm.hand
		creature.reach_out = raised
		creature.reach_holds = arm.prey != 0
		creature.reach_broken = limb.visible
	if own:
		game._claws.reach_at = game._camera.to_local(arm.hand)
		game._claws.reach_out = raised
		game._claws.reach_holds = arm.prey != 0
		game._claws.reach_broken = limb.visible


## Everybody who is being drawn in just now: prey -> witch.
func drawn_in() -> Dictionary:
	var held := {}
	for id: int in _arms:
		if _arms[id].phase == "hold":
			held[_arms[id].prey] = id
	return held


## Around the arm of whoever is held, on the side of the witch.
func _held_at(prey: int, me: int, root: Vector3) -> Vector3:
	if not game._bodies.has(prey):
		return _last_seen(prey, root)
	var at: Vector3 = (game._body.global_position if prey == me else game._bodies[prey].shown) + Vector3.UP * 1.15
	var back := root - at
	back.y = 0.0
	# Drawn in, the hand climbs to the neck.
	at.y += 0.26 * (1.0 - smoothstep(1.4, 5.0, back.length()))
	if prey == me:
		# Into the own sight: the hand has it by the collar.
		return at + back.normalized() * 0.5 + Vector3.UP * 0.12
	return at + back.normalized() * 0.16


func _last_seen(prey: int, root: Vector3) -> Vector3:
	for arm: Dictionary in _arms.values():
		if arm.prey == prey:
			return arm.hand
	return root


## Bone cracks whenever a joint comes or goes, and it bleeds there.
func _crack(arm: Dictionary, root: Vector3, me: int) -> void:
	var joints: int = arm.limb.joints
	if joints == arm.joints:
		return
	var grew: bool = joints > arm.joints
	arm.joints = joints
	var now := Time.get_ticks_msec()
	if now - int(arm.get("cracked", 0)) < 70:
		return
	arm["cracked"] = now
	game._play_at("snap", (arm.hand if grew else root) - Vector3.UP, 26.0, 3.0)
	if joints % 2 == 0:
		game.blood.drip(root.lerp(arm.hand, randf_range(0.2, 0.9)), 0.22)
	if arm.prey == me and arm.phase == "hold":
		game.punch(0.12)


## Swaps the two bodies of a mimic, with a burst of what was between them.
func _wear(id: int, me: int) -> void:
	var entry: Dictionary = game._bodies[id]
	var on: bool = game.takedown.wears_mask(id, entry.flags & MASKED != 0)
	if entry.worn == on:
		return
	entry.worn = on
	var old: HorrorCreature = entry.creature
	var new: HorrorCreature = entry.mask if on else entry.true_form
	new.global_position = old.global_position
	new.heading = old.heading
	new.speed = old.speed
	new.snap()
	new.visible = true
	old.visible = false
	entry.creature = new
	var at: Vector3 = game.takedown.stands(id, entry.pos)
	game._play_at("flesh", at, 24.0, 4.0)
	if not on:
		new.cry = 0.0
		game._play_at("squeal", at, 32.0, 2.0)
		game.blood.hit(at + Vector3.UP * 1.2, Vector3.UP, 1.6)

#endregion
