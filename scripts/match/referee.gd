class_name Referee
extends Node
## Enforces the rules against players whose game was tampered with, and carries out what the host decides about
## someone. Everything is judged on the host: whatever a client claims, it only gets what the rules allow.
## `Abilities` and `Match` report requests that an untouched game never sends.

## Host: this player broke the rules several times in a row.
signal caught(fighter: Fighter)
## Everyone: a player was turned into a donkey, or back.
signal cursed(fighter: Fighter)

## So many broken rules within MEMORY seconds are no accident. One alone can come from a slow computer.
const STRIKES := 3
const MEMORY := 10.0
## For so long the host ignores a player who was caught.
const HOLD := 1.5
## A punishment without a decision of the host ends by itself.
const DONKEY_SECONDS := 40.0
const WARN_PAUSE := 20.0
## Ground a player may cover at once, and what is added to that every second. Far above anything the characters do.
const LEEWAY := 55.0
const PACE := 26.0
## Late packets from before a jump by the host are no offence.
const STALE_SECONDS := 0.6
const BRAY_PAUSE := 1.6
## Without ground below: longer than any jump or fall.
const AIR_SECONDS := 6.0
const GROUND_REACH := 3.5
const LOOK_DOWN_EVERY := 0.25
## Messages of one player in a second. An honest game sends about 35, more only after a gap in the line.
const MOST_MESSAGES := 200
const FLOOD := 500
## A line without a player is cut after this time, it would take the place of a friend.
const HELLO_SECONDS := 8.0
## Time for the reason to arrive before the line is cut.
const GOODBYE := 0.5

var match_: Match
## Dev mode has no limits.
var lenient: Callable
## Players who are caught become donkeys for a while.
var auto_donkey := true
## Until the game is closed: address -> name.
var bans: Dictionary[String, String] = {}

## By fighter id: see `_record`.
var _records: Dictionary[int, Dictionary] = {}
## Donkeys by address, so that leaving does not help: end on the clock of the computer in seconds.
var _sentences: Dictionary[String, float] = {}


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_line)
	match_.session_reset.connect(func() -> void:
		_records.clear()
		_sentences.clear())


func _on_line(id: int) -> void:
	if not multiplayer.is_server():
		return
	get_tree().create_timer(HELLO_SECONDS).timeout.connect(func() -> void:
		if match_.active and multiplayer.is_server() and id in multiplayer.get_peers() and not match_.fighters.has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id))


## Host: false for messages beyond what a game sends.
func hears(fighter: Fighter) -> bool:
	var record := _record(fighter)
	var second := floori(_now())
	if record.second != second:
		record.second = second
		record.heard = 0
	record.heard += 1
	if record.heard >= FLOOD and record.heard % 100 == 0:
		report(fighter)
	return record.heard <= MOST_MESSAGES


## Host: counts the time without ground below. Standing on an edge is ground.
func _watch_height(fighter: Fighter, delta: float) -> void:
	var record := _record(fighter)
	record.looked += delta
	if record.looked < LOOK_DOWN_EVERY:
		return
	var free: bool = not fighter.alive or fighter.is_unstoppable() or fighter.is_disabled() or fighter.has_status(&"crow") \
			or fighter.has_status(&"caught") or fighter.has_status(&"phase") or (lenient.is_valid() and lenient.call())
	record.air = 0.0 if free or _has_ground(fighter.global_position) else record.air + record.looked
	record.looked = 0.0
	if record.air > AIR_SECONDS:
		record.air = AIR_SECONDS - 1.0
		report(fighter)


func _has_ground(feet: Vector3) -> bool:
	var space := match_.get_world_3d().direct_space_state
	for side: Vector2 in [Vector2.ZERO, Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45), Vector2(0.32, 0.32), Vector2(-0.32, 0.32), Vector2(0.32, -0.32), Vector2(-0.32, -0.32)]:
		var from := feet + Vector3(side.x, 0.5, side.y)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (GROUND_REACH + 0.5), Melee.WORLD_MASK)).is_empty():
			return true
	return false


func _physics_process(delta: float) -> void:
	if not match_.active or not multiplayer.is_server():
		return
	for fighter: Fighter in match_.fighters.values():
		if fighter.donkey and _now() > _sentences.get(_key(fighter), INF):
			set_donkey(fighter, false)
		if not match_.simulates(fighter):
			_watch_height(fighter, delta)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _record(fighter: Fighter) -> Dictionary:
	if not _records.has(fighter.id):
		_records[fighter.id] = {"strikes": [], "blocked": 0, "hold": 0.0, "warned": -INF, "leeway": LEEWAY,
				"moved": match_.clock(), "stale": -1.0,
				"second": 0, "heard": 0, "looked": 0.0, "air": 0.0}
	return _records[fighter.id]


## How many forbidden requests of this player were refused.
func blocked(fighter: Fighter) -> int:
	return _records[fighter.id].blocked if _records.has(fighter.id) else 0


func is_held(fighter: Fighter) -> bool:
	return _records.has(fighter.id) and match_.clock() < _records[fighter.id].hold


## Host: `fighter` asked for something an untouched game does not ask for. It was refused already.
func report(fighter: Fighter) -> void:
	if match_.simulates(fighter):
		return
	var record := _record(fighter)
	var now := match_.clock()
	record.blocked += 1
	record.strikes = record.strikes.filter(func(at: float) -> bool: return now - at < MEMORY)
	record.strikes.append(now)
	if record.strikes.size() < STRIKES:
		return
	record.strikes.clear()
	record.hold = now + HOLD
	_send_back(fighter)
	if now - record.warned > WARN_PAUSE:
		record.warned = now
		print("REFEREE %s broke the rules, %d requests refused" % [fighter.player_name, record.blocked])
		_warn.call_deferred(fighter.id)
	if auto_donkey and not fighter.donkey:
		set_donkey(fighter, true, DONKEY_SECONDS)


func _warn(id: int) -> void:
	if match_.fighters.has(id):
		caught.emit(match_.fighters[id])


## Host: false when nobody can be at `at` already.
func allows_place(fighter: Fighter, at: Vector3) -> bool:
	var record := _record(fighter)
	var now := match_.clock()
	if now < record.hold:
		record.moved = now
		return false
	record.leeway = minf(record.leeway + (now - record.moved) * PACE, LEEWAY)
	record.moved = now
	if fighter.is_unstoppable() or (lenient.is_valid() and lenient.call()):
		record.leeway = LEEWAY
		return true
	var way := Vector2(at.x - fighter.global_position.x, at.z - fighter.global_position.z).length()
	if way <= record.leeway:
		record.leeway -= way
		record.stale = -1.0
		return true
	if record.stale < 0.0:
		record.stale = now
	elif now - record.stale > STALE_SECONDS:
		record.stale = -1.0
		_send_back(fighter)
		report(fighter)
	return false


func _send_back(fighter: Fighter) -> void:
	if fighter.id in multiplayer.get_peers():
		_set_back.rpc_id(fighter.id, fighter.global_position)


@rpc("authority", "reliable")
func _set_back(at: Vector3) -> void:
	var me := match_.local_fighter()
	if me != null and me.alive:
		me.teleport(at)

#region Decisions of the host

func address_of(fighter: Fighter) -> String:
	var network := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if network == null or fighter.id not in multiplayer.get_peers():
		return ""
	return network.get_peer(fighter.id).get_remote_address()


## Round trip in milliseconds, or -1 without a line.
func ping_of(fighter: Fighter) -> int:
	var network := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if network == null or fighter.id not in multiplayer.get_peers():
		return -1
	return roundi(network.get_peer(fighter.id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func _key(fighter: Fighter) -> String:
	var address := address_of(fighter)
	return address if not address.is_empty() else str(fighter.id)


func set_donkey(fighter: Fighter, on: bool, seconds := INF) -> void:
	if not multiplayer.is_server():
		return
	if on:
		_sentences[_key(fighter)] = _now() + seconds
	else:
		_sentences.erase(_key(fighter))
	if fighter.donkey != on:
		_curse.rpc(fighter.id, on, false)


## Host: tells a newcomer about the donkeys, and those about the newcomer who left as one.
func welcome(fighter: Fighter) -> void:
	for other: Fighter in match_.fighters.values():
		if other.donkey and fighter.id in multiplayer.get_peers():
			_curse.rpc_id(fighter.id, other.id, true, true)
	if _sentences.has(_key(fighter)):
		_curse.rpc(fighter.id, true, false)


## `known` ones were donkeys before this peer came.
@rpc("authority", "call_local", "reliable")
func _curse(id: int, on: bool, known: bool) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or fighter.donkey == on:
		return
	fighter.donkey = on
	match_.change_body(fighter)
	if not known:
		CombatEffects.play_at(match_, &"bray" if on else &"smoke_burst", match_.seen_position(fighter))
		cursed.emit(fighter)


## Host: a donkey wants to strike. All it has is its voice.
func bray(fighter: Fighter) -> void:
	if fighter.alive and match_.clock() >= fighter.attack_ready_at - 0.2:
		fighter.attack_ready_at = match_.clock() + BRAY_PAUSE
		_brays.rpc(fighter.id)


@rpc("authority", "call_local", "reliable")
func _brays(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	if fighter.model != null:
		fighter.model.play_attack(false)
	CombatEffects.play_at(match_, &"bray", match_.seen_position(fighter) + Vector3.UP)


func kick(fighter: Fighter) -> void:
	_expel(fighter, "Oyunu kuran seni oyundan attı.")


## Nobody from the same address gets in again before the game of the host was closed.
func ban(fighter: Fighter) -> void:
	var address := address_of(fighter)
	if not address.is_empty():
		bans[address] = fighter.player_name
	for other: Fighter in match_.fighters.values():
		if other != fighter and not address.is_empty() and address_of(other) == address:
			_expel(other, "Oyunu kuran seni yasakladı.")
	_expel(fighter, "Oyunu kuran seni yasakladı.")


func pardon(address: String) -> void:
	bans.erase(address)


func _expel(fighter: Fighter, reason: String) -> void:
	if not multiplayer.is_server() or fighter.id == 1:
		return
	var id := fighter.id
	_records.erase(id)
	if id in multiplayer.get_peers():
		turn_away(id, reason)
	match_.remove_fighter(id)


## Host: gives the reason, then cuts the line.
func turn_away(id: int, reason: String) -> void:
	match_.reject(id, reason)
	get_tree().create_timer(GOODBYE).timeout.connect(func() -> void:
		if multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server() and id in multiplayer.get_peers():
			multiplayer.multiplayer_peer.disconnect_peer(id))


func is_banned(id: int) -> bool:
	var network := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	return network != null and bans.has(network.get_peer(id).get_remote_address())

#endregion
