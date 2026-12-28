class_name HorrorRules
extends RefCounted
## The hunt as the host sees it, without any node: who is up, pinned, down or gone, the seals and the gate.
## Everything that happens is put into `events` as [name, arguments...] for the game to show and pass on.

enum Role { SURVIVOR, WOLF }
enum State { UP, PINNED, DOWNED, DEAD, ESCAPED }
enum Phase { HUNT, SIREN, OPEN, OVER }

const CHAINS := 3
const PIN_SECONDS := 2.5
const DOWN_SECONDS := 45.0
const REVIVE_SECONDS := 5.0
## A chain cut sooner than this after the one before rings through the whole map.
const LOUD_WINDOW := 2.5
## One knife swing cannot cut two chains.
const HIT_PAUSE := 0.45
const SIREN_SECONDS := 15.0
const SAFE_AFTER_FREE := 2.0
const STUN_SECONDS := 3.0

var phase := Phase.HUNT
var clock := 0.0
## id -> {role, state, catches, left, revived, safe_until, stunned_until, prey, hunter}
var players: Dictionary = {}
## Per seal: chains left and the time of the last cut.
var seals: Array[Dictionary] = []
var events: Array = []
var survivors_won := false

var _siren_left := 0.0


func _init(roles: Dictionary = {}, seal_count := 4) -> void:
	for id: int in roles:
		players[id] = {"role": roles[id], "state": State.UP, "catches": 0, "left": 0.0, "revived": 0.0,
				"safe_until": 0.0, "stunned_until": 0.0, "prey": 0, "hunter": 0}
	for i in seal_count:
		seals.append({"chains": CHAINS, "last": -100.0})


## Random roles: `wolves` of the players hunt the others.
static func draw_roles(ids: Array, wolves: int, random: RandomNumberGenerator) -> Dictionary:
	var order := ids.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var held: Variant = order[i]
		order[i] = order[j]
		order[j] = held
	wolves = clampi(wolves, 0, maxi(order.size() - 1, 1))
	var roles := {}
	for i in order.size():
		roles[order[i]] = Role.WOLF if i < wolves else Role.SURVIVOR
	return roles


func is_wolf(id: int) -> bool:
	return players.has(id) and players[id].role == Role.WOLF


func state_of(id: int) -> State:
	return players[id].state if players.has(id) else State.DEAD


func seals_left() -> int:
	return seals.filter(func(seal: Dictionary) -> bool: return seal.chains > 0).size()


## How many have to get out for the survivors to win.
func needed() -> int:
	return ceili(_survivors().size() / 2.0)


func can_cut(id: int, seal: int) -> bool:
	return phase == Phase.HUNT and not is_wolf(id) and state_of(id) == State.UP \
			and seal >= 0 and seal < seals.size() and seals[seal].chains > 0 \
			and clock - seals[seal].last >= HIT_PAUSE


func cut(id: int, seal: int) -> void:
	if not can_cut(id, seal):
		return
	var loud: bool = clock - seals[seal].last < LOUD_WINDOW
	seals[seal].chains -= 1
	seals[seal].last = clock
	events.append(["chain", seal, seals[seal].chains, loud])
	if seals[seal].chains == 0 and seals_left() == 0:
		phase = Phase.SIREN
		_siren_left = SIREN_SECONDS
		events.append(["siren"])


func can_pin(wolf: int, survivor: int) -> bool:
	if phase == Phase.OVER or not is_wolf(wolf) or is_wolf(survivor) or not players.has(survivor):
		return false
	var hunter: Dictionary = players[wolf]
	var prey: Dictionary = players[survivor]
	return hunter.state == State.UP and hunter.prey == 0 and clock >= hunter.stunned_until \
			and prey.state == State.UP and clock >= prey.safe_until


func pin(wolf: int, survivor: int) -> void:
	if not can_pin(wolf, survivor):
		return
	players[wolf].prey = survivor
	players[survivor].state = State.PINNED
	players[survivor].hunter = wolf
	players[survivor].left = PIN_SECONDS
	events.append(["pin", survivor, wolf])


## A friend's knife on the wolf.
func strike_wolf(friend: int, wolf: int) -> void:
	if not is_wolf(wolf) or is_wolf(friend) or state_of(friend) != State.UP:
		return
	var survivor: int = players[wolf].prey
	if survivor == 0:
		return
	_release(survivor, wolf)
	players[survivor].state = State.UP
	players[survivor].safe_until = clock + SAFE_AFTER_FREE
	players[wolf].stunned_until = clock + STUN_SECONDS
	events.append(["freed", survivor, wolf, friend])


## Called every step while `helper` holds on to a downed friend.
func revive(helper: int, target: int, delta: float) -> void:
	if phase == Phase.OVER or is_wolf(helper) or state_of(helper) != State.UP or state_of(target) != State.DOWNED:
		return
	players[target].revived += delta
	if players[target].revived >= REVIVE_SECONDS:
		players[target].state = State.UP
		players[target].safe_until = clock + SAFE_AFTER_FREE
		events.append(["revived", target, helper])


func stop_reviving(target: int) -> void:
	if players.has(target):
		players[target].revived = 0.0


func escape(id: int) -> void:
	if phase == Phase.OPEN and not is_wolf(id) and state_of(id) == State.UP:
		players[id].state = State.ESCAPED
		events.append(["escaped", id])
		_check_end()


func leave(id: int) -> void:
	if not players.has(id):
		return
	var player: Dictionary = players[id]
	if player.role == Role.WOLF and player.prey != 0:
		var survivor: int = player.prey
		_release(survivor, id)
		players[survivor].state = State.UP
		events.append(["freed", survivor, id, 0])
	elif player.hunter != 0:
		_release(id, player.hunter)
	players.erase(id)
	_check_end()


func tick(delta: float) -> void:
	if phase == Phase.OVER:
		return
	clock += delta
	if phase == Phase.SIREN:
		_siren_left -= delta
		if _siren_left <= 0.0:
			phase = Phase.OPEN
			events.append(["gate"])
	for id: int in players:
		var player: Dictionary = players[id]
		if player.state == State.PINNED:
			player.left -= delta
			if player.left <= 0.0:
				_maul(id)
		elif player.state == State.DOWNED:
			# Being helped stops the bleeding.
			if player.revived == 0.0:
				player.left -= delta
			if player.left <= 0.0:
				player.state = State.DEAD
				events.append(["dead", id])
	_check_end()


func _maul(id: int) -> void:
	var player: Dictionary = players[id]
	_release(id, player.hunter)
	player.catches += 1
	if player.catches >= 2:
		player.state = State.DEAD
		events.append(["dead", id])
	else:
		player.state = State.DOWNED
		player.left = DOWN_SECONDS
		player.revived = 0.0
		events.append(["downed", id])


func _release(survivor: int, wolf: int) -> void:
	if players.has(survivor):
		players[survivor].hunter = 0
	if players.has(wolf):
		players[wolf].prey = 0


func _survivors() -> Array:
	return players.keys().filter(func(id: int) -> bool: return players[id].role == Role.SURVIVOR)


func _check_end() -> void:
	var survivors := _survivors()
	if phase == Phase.OVER or survivors.is_empty():
		return
	for id: int in survivors:
		if players[id].state == State.UP or players[id].state == State.PINNED:
			return
	phase = Phase.OVER
	var out := survivors.filter(func(id: int) -> bool: return players[id].state == State.ESCAPED).size()
	survivors_won = out >= needed()
	events.append(["over", survivors_won, out, survivors.size()])
