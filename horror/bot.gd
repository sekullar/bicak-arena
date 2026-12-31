class_name HorrorBot
extends RefCounted
## The computer player of a hunt alone or in the test room. As the wolf it prowls, follows noises,
## chases along floor, walls and ceiling and pounces; as a survivor it looks for the seals, breaks them, flees
## and gets out through the gate.

const SIGHT := 17.0
const CHASE_SPEED := 7.6
const PROWL_SPEED := 3.2
const POUNCE_RANGE := 8.0
const MEMORY := 7.0
## Until it hears a seal hum, a survivor mostly searches the corridors this near to one.
const SEARCH := 30.0
const SEARCH_SPEED := 3.4
## Between two chains: with patience the breaking stays quiet, in a hurry it rings through the map.
const PATIENT := Vector2(2.7, 4.2)
const HASTY := 0.6

## Dev switches.
var frozen := false
## Who the leap under way is meant for; 0 keeps the aim it has.
var prey := 0
var passive := false

## Where it walks; what is seen may be off to the side, on a wall.
var at := Vector3.ZERO
var mood := "geziyor"

var _path: Array[Vector3] = []
var _goal := Vector3.INF
var _think := 0.0
var _seen := 0.0
var _aim := Vector3.ZERO
var _cling := Vector3.ZERO
var _cling_left := 0.0
var _offset := Vector3.ZERO
var _bare_until := 0.0
## Seconds the mimic goes on playing the friend beside somebody, hoping to get its arms round them.
var _lure := 6.0
var _next_cut := 0.0
## Seconds it has had its prey in its arms.
var _holds := 0.0
## Until when it is still too shaken to go back to work.
var _shaken_until := 0.0


func place(spot: Vector3) -> void:
	at = spot
	_path.clear()
	_goal = Vector3.INF
	_cling = Vector3.ZERO
	_offset = Vector3.ZERO
	_seen = 0.0


## Something was heard there.
func hear(spot: Vector3) -> void:
	if _seen <= 0.0:
		_goal = spot
		_think = 0.0
		mood = "sese gidiyor"


## As the mimic: back into its skin.
func disguise() -> void:
	_bare_until = 0.0


## Sends it up a wall for a few seconds.
func climb() -> void:
	_cling_left = 4.0


func run_wolf(game: Node3D, me: int, delta: float) -> void:
	var entry: Dictionary = game._bodies[me]
	var state: Dictionary = game.rules.players[me]
	_holds = _holds + delta if state.prey != 0 else 0.0
	if _holds >= HorrorTakedown.SPLIT and state.kind == HorrorRules.Kind.MIMIC:
		# The skin has split over its prey: it does not grow back the moment it lets go.
		_bare_until = game.rules.clock + HorrorPowers.BARE_SECONDS
	if frozen or state.prey != 0 or game.rules.clock < state.stunned_until or game.rules.clock < game.bot_delay:
		var hidden: bool = state.kind == HorrorRules.Kind.MIMIC and game.rules.clock >= _bare_until
		entry.flags = HorrorPowers.MASKED | game.LIGHT if hidden else 0
		return
	if game._pounces.has(me):
		_fly(game, me, entry, delta)
		return
	if game.powers.busy(me):
		entry.flags = 0
		return
	var kind: int = game.rules.kind_of(me)
	# The mimic walks about as one of them until somebody is close enough.
	var masked: bool = kind == HorrorRules.Kind.MIMIC and game.rules.clock >= _bare_until
	if not masked:
		# Two times out of three it tries it as a friend.
		_lure = 6.0 if randf() < 0.67 else 0.0
	var target := 0
	var near := SIGHT
	for id: int in game._bodies:
		if game.rules.is_wolf(id) or game.rules.state_of(id) != HorrorRules.State.UP:
			continue
		var gap: float = game._flat_gap(me, id)
		if gap < near and game._sees(me, id):
			near = gap
			target = id
	_seen = maxf(_seen - delta, 0.0)
	_cling_left -= delta
	if target != 0 and not passive:
		if _seen <= 0.0:
			mood = "kovalıyor"
			game._howl(me)
		_seen = MEMORY
		_goal = game._bodies[target].pos
		_think = minf(_think, 0.15)
		if masked and near < 3.4:
			_lure -= delta
			if _lure <= 0.0 or not game.powers.ready(me, "embrace"):
				_bare_until = game.rules.clock + HorrorPowers.BARE_SECONDS
				entry.flags = 0
				return
			if near < 1.3:
				var to: Vector3 = game._bodies[target].pos - entry.pos
				entry.yaw = atan2(-to.x, -to.z)
				entry.flags = HorrorPowers.MASKED | game.LIGHT
				game.powers.act(me, "embrace")
				if state.prey == 0:
					_bare_until = game.rules.clock + HorrorPowers.BARE_SECONDS
				return
		if kind == HorrorRules.Kind.MIMIC and not masked and near < 7.0:
			_bare_until = game.rules.clock + HorrorPowers.BARE_SECONDS
		if kind == HorrorRules.Kind.WITCH and near > 3.5 and near < 15.0 and game.powers.ready(me, "reach"):
			var line: Vector3 = game._bodies[target].pos - entry.pos
			entry.yaw = atan2(-line.x, -line.z)
			game.powers.act(me, "reach")
			return
		# The leap when it is ready; in between, the claws.
		var beast := kind == HorrorRules.Kind.WOLF
		if not masked and near < 1.9 and (not beast or game.rules.clock < game._pounce_ready.get(me, 0.0)) \
				and game.rules.clock >= game._claw_ready.get(me, 0.0):
			var reach: Vector3 = game._bodies[target].pos - entry.pos
			entry.yaw = atan2(-reach.x, -reach.z)
			game._claw(me)
		if beast and near < POUNCE_RANGE and game.rules.clock >= game._pounce_ready.get(me, 0.0):
			var way: Vector3 = game._bodies[target].pos + Vector3.UP * 0.6 - (entry.pos + Vector3.UP * 0.6)
			_aim = way.normalized()
			prey = target
			entry.yaw = atan2(-way.x, -way.z)
			game._leap(me)
			return
		# Now and then it takes to the wall while closing in.
		if beast and _cling_left < -3.0 and randf() < delta * 0.7:
			_cling_left = randf_range(1.2, 3.0)
	elif kind == HorrorRules.Kind.WITCH and not passive and game.powers.ready(me, "sink") and randf() < delta * 0.35 \
			and game.powers._standing_still(me) != 0:
		game.powers.act(me, "sink")
		return
	mood = "kovalıyor" if _seen > 0.0 else mood
	if kind != HorrorRules.Kind.WOLF:
		_cling_left = minf(_cling_left, 0.0)
	if masked:
		mood = "insan kılığında"
	var chase: float = [CHASE_SPEED, 6.9, 7.4][kind]
	_walk(game, entry, chase if _seen > 0.0 and not masked else PROWL_SPEED, delta)
	if masked:
		entry.flags = HorrorPowers.MASKED | game.LIGHT


func run_survivor(game: Node3D, me: int, delta: float) -> void:
	# Only the wolf holds on to walls: nothing of an earlier turn as one may stay.
	_cling = Vector3.ZERO
	_cling_left = 0.0
	var entry: Dictionary = game._bodies[me]
	if game.rules.state_of(me) != HorrorRules.State.UP or frozen or game.powers.grabbed(me):
		entry.flags = 0
		return
	var fleeing := false
	for id: int in game._bodies:
		# From one that looks like a friend it does not run.
		if game.rules.is_wolf(id) and game._bodies[id].flags & HorrorPowers.MASKED == 0 and game._flat_gap(me, id) < 11.0 and game._sees(me, id) and not passive:
			fleeing = true
			if _think <= 0.0 or _goal == Vector3.INF:
				_think = 2.0
				var from: Vector3 = game._bodies[id].pos
				var spots := HorrorMap.places(".")
				spots.shuffle()
				for spot: Vector3 in spots.slice(0, 8):
					if _goal == Vector3.INF or spot.distance_to(from) > _goal.distance_to(from):
						_goal = spot
				_path = game._way(at, _goal)
	if fleeing:
		_shaken_until = game.rules.clock + 3.0
	# In the test room it only strolls: there nobody wants the hunt to end by itself.
	elif not game._test and game.rules.clock >= _shaken_until and _work(game, me, entry, delta):
		return
	mood = "kaçıyor" if fleeing else "geziyor"
	_walk(game, entry, 5.3 if fleeing else (1.8 if game._test else SEARCH_SPEED), delta)
	entry.flags = (game.SPRINT if fleeing else 0) | game.LIGHT


## A survivor's errand: the seals, then the gate. False while it has nothing better to do than to look round.
func _work(game: Node3D, me: int, entry: Dictionary, delta: float) -> bool:
	if game.rules.clock < game.bot_delay:
		# The wheel is still turning.
		entry.flags = game.LIGHT
		return true
	if game.rules.phase != HorrorRules.Phase.HUNT:
		return _get_out(game, entry, delta)
	var seal := -1
	for i: int in game.rules.seals.size():
		if game.rules.seals[i].chains > 0 and (seal < 0 or at.distance_to(game._seal_at(i)) < at.distance_to(game._seal_at(seal))):
			seal = i
	if seal < 0:
		return false
	var spot: Vector3 = game._seal_at(seal)
	var way := Vector3(spot.x - at.x, 0.0, spot.z - at.z)
	if way.length() < 1.7:
		mood = "mühür kırıyor"
		_goal = Vector3.INF
		_path.clear()
		entry.yaw = atan2(-way.x, -way.z)
		entry.flags = game.LIGHT
		if game.rules.clock >= _next_cut and game.rules.can_cut(me, seal):
			game._stab(me)
			_next_cut = game.rules.clock + (HASTY if _hunter_near(game, me) else randf_range(PATIENT.x, PATIENT.y))
		return true
	if way.length() < HorrorMap.HUM_REACH:
		mood = "mühre gidiyor"
		_head_for(game, Vector3(spot.x, 0.0, spot.z))
	else:
		mood = "mühür arıyor"
		if _goal == Vector3.INF:
			var near := HorrorMap.places(".").filter(func(cell: Vector3) -> bool: return cell.distance_to(spot) < SEARCH)
			_head_for(game, near.pick_random() if not near.is_empty() and randf() < 0.6 else HorrorMap.places(".").pick_random())
	_walk(game, entry, SEARCH_SPEED, delta)
	entry.flags = game.LIGHT
	return true


## Waits before the gate and leaves as soon as it is open.
func _get_out(game: Node3D, entry: Dictionary, delta: float) -> bool:
	var gate: Vector3 = HorrorMap.places("G")[0]
	var before := gate + Vector3.FORWARD * HorrorMap.CELL
	var open: bool = game.rules.phase == HorrorRules.Phase.OPEN
	mood = "çıkışa koşuyor" if open else "kapıyı bekliyor"
	if at.distance_to(before) < 0.6 or open and at.z > before.z - 0.6 and absf(at.x - gate.x) < 0.8:
		_path.clear()
		entry.flags = game.LIGHT
		if open:
			# The cells of the gate are walls to the way finder.
			at = at.move_toward(HorrorMap.places("E")[0], 5.3 * delta)
			entry.pos = at
			entry.yaw = PI
			entry.flags = game.LIGHT | game.SPRINT
		return true
	_head_for(game, before)
	_walk(game, entry, 5.3, delta)
	entry.flags = game.LIGHT | game.SPRINT
	return true


func _head_for(game: Node3D, spot: Vector3) -> void:
	if _goal != spot:
		_goal = spot
		_path = game._way(at, spot)
		_think = 2.5


func _hunter_near(game: Node3D, me: int) -> bool:
	for id: int in game._bodies:
		if game.rules.is_wolf(id) and game._bodies[id].flags & HorrorPowers.MASKED == 0 and game._flat_gap(me, id) < 25.0:
			return true
	return false


func _walk(game: Node3D, entry: Dictionary, speed: float, delta: float) -> void:
	_think -= delta
	if _think <= 0.0 or _path.is_empty():
		_think = 2.5
		if _goal == Vector3.INF:
			_goal = _somewhere(game)
		_path = game._way(at, _goal)
		if _path.is_empty() and at.distance_to(_goal) > HorrorMap.CELL:
			_goal = Vector3.INF
			return
	# The last stretch leads straight to the goal.
	var next: Vector3 = _path[0] if not _path.is_empty() else _goal
	var way := next - at
	way.y = 0.0
	if way.length() < 0.35:
		if _path.is_empty():
			_goal = Vector3.INF
			mood = "geziyor"
		else:
			_path.remove_at(0)
		return
	way = way.normalized()
	at += way * speed * delta
	entry.yaw = atan2(-way.x, -way.z)

	# Up on a side wall of the corridor, if there is one next to the way.
	var cling := Vector3.ZERO
	if _cling_left > 0.0:
		var side := Vector3(-way.z, 0.0, way.x)
		for normal: Vector3 in [side, -side]:
			var probe := at - normal * HorrorMap.CELL * 0.67
			if _wall_at(probe):
				cling = Vector3(roundf(normal.x), 0.0, roundf(normal.z))
				break
	var offset := Vector3.ZERO
	if cling != Vector3.ZERO:
		var cell := _cell_middle(at)
		var across := (at - cell).dot(cling)
		offset = -cling * (HorrorMap.CELL / 2 - HorrorWolfMove.GAP + across) + Vector3.UP * 1.3
	_cling = cling
	_offset = _offset.lerp(offset, 1.0 - exp(-9.0 * delta))
	entry.pos = at + _offset
	entry.flags = HorrorWolfMove.flags_of(_cling) | (game.SPRINT if speed > 4.5 else 0)


## The wolf has a nose: with nothing else to do it often drifts towards its prey.
func _somewhere(game: Node3D) -> Vector3:
	if game.rules.is_wolf(game.BOT) and not passive and randf() < 0.5:
		for id: int in game._bodies:
			if not game.rules.is_wolf(id) and game.rules.state_of(id) == HorrorRules.State.UP:
				var near: Vector3 = game._bodies[id].pos
				# Only roughly: it has to search the last corridors.
				near += Vector3(randf_range(-12.0, 12.0), 0.0, randf_range(-12.0, 12.0))
				var cell := _cell_middle(near)
				if not _wall_at(cell):
					return Vector3(cell.x, 0.0, cell.z)
	return HorrorMap.places(".").pick_random()


## The leap goes where it was aimed, and drops back to the floor.
func _fly(game: Node3D, me: int, entry: Dictionary, delta: float) -> void:
	var window: Vector2 = game._pounces[me]
	if game.rules.clock < window.x:
		# It follows the prey while it gathers and commits for the last moment: that is the chance to dodge.
		if game.rules.clock < window.x - 0.15 and game._bodies.has(prey):
			var way: Vector3 = game._bodies[prey].pos - entry.pos
			_aim = way.normalized()
			entry.yaw = atan2(-way.x, -way.z)
		return
	var step: Vector3 = Vector3(_aim.x, 0.0, _aim.z) * game.POUNCE_SPEED * delta
	if not _wall_at(entry.pos + step * 3.0):
		entry.pos += step
	entry.pos.y = maxf(entry.pos.y - 5.0 * delta, 0.0)
	at = Vector3(entry.pos.x, 0.0, entry.pos.z)
	_offset = Vector3.ZERO
	_path.clear()
	entry.flags = game.SPRINT


static func _cell_middle(spot: Vector3) -> Vector3:
	var width := HorrorMap.plan[0].length()
	var height := HorrorMap.plan.size()
	return HorrorMap.place(clampi(roundi(spot.x / HorrorMap.CELL) + width / 2, 0, width - 1),
			clampi(roundi(spot.z / HorrorMap.CELL) + height / 2, 0, height - 1))


static func _wall_at(spot: Vector3) -> bool:
	var width := HorrorMap.plan[0].length()
	var height := HorrorMap.plan.size()
	var column := roundi(spot.x / HorrorMap.CELL) + width / 2
	var row := roundi(spot.z / HorrorMap.CELL) + height / 2
	return column < 0 or row < 0 or column >= width or row >= height or HorrorMap.plan[row][column] == "#"
