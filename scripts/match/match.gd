class_name Match
extends Node3D
## Free-for-all rules and replication. Every player moves their own body; the
## host alone decides hits, health, kills, respawns and the score.

signal registered
signal rejected(reason: String)
signal roster_changed
signal fighter_attacked(fighter: Fighter, heavy: bool)
signal fighter_damaged(victim: Fighter, attacker: Fighter, impulse: Vector3)
signal fighter_died(victim: Fighter, attacker: Fighter)
signal fighter_respawned(fighter: Fighter)
## Weapon race: a living fighter went on as the next character, in the same place.
signal fighter_transformed(fighter: Fighter)
signal match_restarted
signal session_reset
signal shield_changed(fighter: Fighter)
signal health_changed(fighter: Fighter)
## Host: a swing reached its moment of impact.
signal swing_resolved(attacker: Fighter, at: Vector3, aim: Vector3, heavy: bool)
## Host: a swing hurt someone.
signal swing_landed(attacker: Fighter)
## Host: a guard turned the blade away.
signal swing_blocked(attacker: Fighter, victim: Fighter)

enum Contact { NONE, FIGHTER, WALL }
## RACE: every kill turns you into the next character; who has won with all of them wins.
enum Mode { FREE, RACE }

const PROTOCOL := 28
const MAX_PLAYERS := 12
const MAX_NAME_LENGTH := 16
## A silent line is given up between these times; short Wi-Fi gaps must not end the game.
const LINE_PATIENCE_MSEC := Vector2i(15000, 30000)
const INTERMISSION_SECONDS := 7.0
const RESPAWN_SECONDS := 2.0
## Who hit you last gets the kill if you fall within this time.
const FALL_CREDIT_SECONDS := 6.0
const KILL_CHARGE := 100
## Cause of a death without a weapon.
const FELL := "Boşluk"
const SPAWN_PROTECTION := 1.0
## Weapon race: pause after a kill, and the share of the full health it gives back.
const CHANGE_SECONDS := 0.6
const CHANGE_HEALTH := 0.5
const SEND_EVERY_TICKS := 2
## Remote fighters are shown this far in the past to hide network jitter.
const VIEW_DELAY := 0.1
const MAX_REWIND := 0.4
## Allowed gap between where the attacker claims to be and the last known spot.
const MAX_CLAIM_DISTANCE := 2.5
## Nobody and nothing is farther from the middle of a map.
const EDGE_OF_THE_WORLD := 1000.0
const EYE_HEIGHT := 1.6
const SNAPSHOT_STRIDE := 10

const CHARACTERS: Array[CharacterStats] = [
	preload("res://characters/windy.tres"),
	preload("res://characters/bulli.tres"),
	preload("res://characters/foxi.tres"),
	preload("res://characters/fismo.tres"),
	preload("res://characters/morvi.tres"),
	preload("res://characters/drak.tres"),
	preload("res://characters/zappi.tres"),
	preload("res://characters/hanz.tres"),
	preload("res://characters/shad.tres"),
]
const FIGHTER_SCENE := preload("res://scenes/player.tscn")

@export var arena: Arena

var fighters: Dictionary[int, Fighter] = {}
var active := false
## Rules of the match, chosen by the host before it starts.
var kills_to_win := 10
var match_seconds := 480.0
var mode := Mode.FREE
## Weapon race: the characters in the order of this match, the same for everyone.
var race_order := PackedInt32Array()
var time_left := match_seconds
var over := false
## Friends are still joining: no clock and no winner until the host begins.
## How well new bots play.
var bot_level := BotBrain.Level.NORMAL
## Host: bots join until there are so many fighters, and leave for friends. 0 for none.
var fill_to := 0
## Practice: bots neither move nor fight.
var bots_frozen := false
var warmup := false
var winner_name := ""

## Tells whether a swing touches a decoy: (attacker, at, aim, heavy) -> bool.
var decoy_contact: Callable
var decoys: Array[Decoy] = []
var combos: Combos
var referee := Referee.new()
var rewards := Rewards.new()
var parry := Parry.new()
## Whom the last `predict_contact` found.
var predicted: Array[Fighter] = []

var _clock := 0.0
var _view_time := 0.0
var _latest_snapshot := 0.0
var _tick := 0
var _next_bot_id := -1
## Random per launch: lets the host recognise a friend whose connection broke.
var _token := randi() + 1
## Host: scores of friends who lost the connection, by token.
var _lost_scores: Dictionary[int, Vector2i] = {}


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.peer_connected.connect(_be_patient)
	# Same name on every peer, it sends messages.
	referee.name = "Referee"
	referee.match_ = self
	add_child(referee)
	rewards.name = "Rewards"
	rewards.match_ = self
	add_child(rewards)
	parry.name = "Parry"
	parry.match_ = self
	add_child(parry)
	# Guests have nothing to say to each other.
	(multiplayer as SceneMultiplayer).server_relay = false


#region Session

func _be_patient(id: int) -> void:
	var network := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	# Clients also hear about each other, but only have a line to the host.
	if network != null and (multiplayer.is_server() or id == 1):
		network.get_peer(id).set_timeout(32, LINE_PATIENCE_MSEC.x, LINE_PATIENCE_MSEC.y)


## Starts the match on the host. `bots` opponents are added for practice.
func start_host(player_name: String, character: int, bots := 0, map := 0, wait_for_friends := false) -> void:
	_reset_session()
	warmup = wait_for_friends
	_draw_order()
	arena.load_map(map)
	active = true
	_admit(1, player_name, character)
	add_bots(bots)
	registered.emit()


func add_bots(count: int) -> void:
	for i in count:
		var names := fighters.values().map(func(fighter: Fighter) -> String: return fighter.player_name)
		var number := 1
		while "Bot %d" % number in names:
			number += 1
		var bot := _admit(_next_bot_id, "Bot %d" % number, (number - 1) % CHARACTERS.size())
		bot.brain = BotBrain.new()
		bot.brain.level = bot_level
		_next_bot_id -= 1


## Host: every friend takes the place of a bot, and gives it back when leaving.
func _fill_up() -> void:
	if fill_to <= 0:
		return
	var bots: Array[Fighter] = []
	bots.assign(fighters.values().filter(func(fighter: Fighter) -> bool: return fighter.brain != null))
	var wanted := maxi(fill_to - people(), 0)
	add_bots(maxi(wanted - bots.size(), 0))
	# The last ones in the ranking go first.
	bots.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.kills < b.kills)
	for i in maxi(bots.size() - wanted, 0):
		_remove_fighter.rpc(bots[i].id)


func _draw_order() -> void:
	if mode != Mode.RACE:
		return
	kills_to_win = CHARACTERS.size()
	var order := range(CHARACTERS.size())
	order.shuffle()
	race_order = PackedInt32Array(order)


## Character of a fighter with that many kills in the weapon race.
func race_character(kills: int) -> int:
	return race_order[clampi(kills, 0, race_order.size() - 1)]


## Takes all bots out and returns how many there were.
func remove_bots() -> int:
	var count := 0
	for fighter: Fighter in fighters.values():
		if fighter.brain != null:
			_remove_fighter.rpc(fighter.id)
			count += 1
	return count


## Host: everyone is here, the real match starts from zero.
func begin() -> void:
	if active and multiplayer.is_server() and warmup:
		_restart_match()


## Asks the host to let us in. `registered` or `rejected` follows.
func join(player_name: String, character: int) -> void:
	_reset_session()
	_register.rpc_id(1, PROTOCOL, player_name, character, _token)


func stop() -> void:
	_reset_session()


func local_fighter() -> Fighter:
	return fighters.get(multiplayer.get_unique_id()) if active else null


## True for the own fighter while it has no body of its own in the picture.
func through_eyes(fighter: Fighter) -> bool:
	return fighter != null and fighter == local_fighter() and fighter.visual == null


## Everybody who is not a bot. Works on every peer: only bots have negative numbers.
func people() -> int:
	return fighters.keys().filter(func(id: int) -> bool: return id > 0).size()


## Fighters sorted by score, best first.
func ranking() -> Array[Fighter]:
	var list: Array[Fighter] = []
	list.assign(fighters.values())
	list.sort_custom(func(a: Fighter, b: Fighter) -> bool:
		if a.kills != b.kills:
			return a.kills > b.kills
		if a.deaths != b.deaths:
			return a.deaths < b.deaths
		return a.id > b.id)
	return list


func _reset_session() -> void:
	for fighter: Fighter in fighters.values():
		fighter.free()
	fighters.clear()
	_lost_scores.clear()
	active = false
	over = false
	warmup = false
	bots_frozen = false
	time_left = match_seconds
	_clock = 0.0
	_view_time = 0.0
	_latest_snapshot = 0.0
	_next_bot_id = -1
	session_reset.emit()


func _admit(id: int, player_name: String, character: int, score := Vector2i.ZERO) -> Fighter:
	var spawn := _pick_spawn()
	var clean := clean_name(player_name)
	if clean.is_empty():
		clean = "Oyuncu"
	clean = _unique_name(clean)
	var index := race_character(score.x) if mode == Mode.RACE else clampi(character, 0, CHARACTERS.size() - 1)
	_sync_fighter.rpc(id, clean, index, CHARACTERS[index].max_health, true, score.x, score.y, 1, spawn)
	var fighter := fighters[id]
	fighter.protected_until = _clock + SPAWN_PROTECTION
	return fighter


## Without letters that cannot be seen or that turn the text around.
static func clean_name(wanted: String) -> String:
	var result := ""
	for letter in wanted.left(MAX_NAME_LENGTH * 4):
		var code := letter.unicode_at(0)
		if code >= 0x20 and not (code >= 0x7f and code < 0xa0) and not (code >= 0x300 and code < 0x370) and code not in [0xad, 0x61c, 0x115f, 0x1160, 0x3164, 0xfeff, 0xffa0] \
				and not (code >= 0x200b and code < 0x2010) and not (code >= 0x2028 and code < 0x202f) and not (code >= 0x2060 and code < 0x2070):
			result += letter
	return result.strip_edges().left(MAX_NAME_LENGTH)


func _unique_name(wanted: String) -> String:
	var taken := fighters.values().map(func(fighter: Fighter) -> String: return fighter.player_name)
	var result := wanted
	var number := 2
	while result in taken:
		result = "%s %d" % [wanted.left(MAX_NAME_LENGTH - 3), number]
		number += 1
	return result


func _on_peer_disconnected(id: int) -> void:
	if active and multiplayer.is_server() and fighters.has(id):
		var token: int = fighters[id].get_meta("token", 0)
		if token != 0:
			_lost_scores[token] = Vector2i(fighters[id].kills, fighters[id].deaths)
		_remove_fighter.rpc(id)
		_fill_up()


@rpc("any_peer", "reliable")
func _register(protocol: int, player_name: String, character: int, token: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not active or fighters.has(id):
		return
	if protocol != PROTOCOL:
		referee.turn_away(id, "Oyun sürümleri farklı. İkiniz de aynı sürümü kullanın.")
		return
	if referee.is_banned(id):
		referee.turn_away(id, "Oyunu kuran seni yasakladı.")
		return
	# The same friend is back before the old line was given up.
	for other: Fighter in fighters.values():
		# The host and the bots have no token; nobody may pass for them.
		if token != 0 and other.get_meta("token", 0) == token:
			_lost_scores[token] = Vector2i(other.kills, other.deaths)
			_remove_fighter.rpc(other.id)
			if other.id in multiplayer.get_peers():
				multiplayer.multiplayer_peer.disconnect_peer(other.id)
	if fighters.size() >= MAX_PLAYERS:
		referee.turn_away(id, "Oyun dolu.")
		return
	_load_map.rpc_id(id, arena.map_index)
	# Before the own fighter, whose arrival starts the game on the other side.
	_match_state.rpc_id(id, time_left, over, winner_name, warmup, kills_to_win, mode, race_order)
	for other: Fighter in fighters.values():
		_sync_fighter.rpc_id(id, other.id, other.player_name, other.character, other.health,
				other.alive, other.kills, other.deaths, other.life, other.global_position)
	_admit(id, player_name, character, _lost_scores.get(token, Vector2i.ZERO)).set_meta("token", token)
	_lost_scores.erase(token)
	referee.welcome(fighters[id])
	_fill_up()


@rpc("authority", "reliable")
func _load_map(map: int) -> void:
	arena.load_map(map)


## Host: sends a player back to the menu with a reason.
func reject(id: int, reason: String) -> void:
	_reject.rpc_id(id, reason)


@rpc("authority", "reliable")
func _reject(reason: String) -> void:
	rejected.emit(reason)


@rpc("authority", "call_local", "reliable")
func _sync_fighter(id: int, player_name: String, character: int, health: int, alive: bool,
		kills: int, deaths: int, life: int, spawn: Vector3) -> void:
	# A peer that is still registering may already have heard about this one.
	if fighters.has(id):
		fighters[id].free()
	var fighter: Fighter = FIGHTER_SCENE.instantiate()
	fighter.id = id
	fighter.name = "Fighter%d" % id
	fighter.player_name = player_name
	fighter.character = character
	fighter.next_character = character
	fighter.stats = CHARACTERS[character]
	fighter.health = health
	fighter.alive = alive
	fighter.kills = kills
	fighter.deaths = deaths
	fighter.life = life
	fighters[id] = fighter
	add_child(fighter)
	fighter.teleport(spawn)
	fighter.setup_visual(id != multiplayer.get_unique_id())
	if fighter.visual != null and not alive:
		fighter.visual.hide()
	if id == multiplayer.get_unique_id() and not multiplayer.is_server():
		active = true
		registered.emit()
	roster_changed.emit()


## Host only.
func remove_fighter(id: int) -> void:
	_remove_fighter.rpc(id)


@rpc("authority", "call_local", "reliable")
func _remove_fighter(id: int) -> void:
	if not fighters.has(id):
		return
	fighters[id].queue_free()
	fighters.erase(id)
	roster_changed.emit()

#endregion

#region Movement replication

func _physics_process(delta: float) -> void:
	if not active:
		return
	_clock += delta
	_tick += 1
	if not over and not warmup:
		time_left = maxf(time_left - delta, 0.0)
	if multiplayer.is_server():
		_run_bots(delta)
		_run_rules()
	if _tick % SEND_EVERY_TICKS == 0:
		if multiplayer.is_server():
			_send_snapshot()
		else:
			_send_own_state()


func _process(delta: float) -> void:
	if not active:
		return
	var goal := _latest_snapshot - VIEW_DELAY
	_view_time += delta
	var error := goal - _view_time
	if absf(error) > 0.25:
		_view_time = goal
	else:
		_view_time += error * minf(delta * 3.0, 1.0)
	for fighter: Fighter in fighters.values():
		fighter.show_at(_view_time)


func _send_own_state() -> void:
	var me := local_fighter()
	if me != null and me.alive:
		_submit_state.rpc_id(1, me.life, me.global_position, me.velocity, me.look_yaw,
				me.look_pitch, footing(me))


## How somebody moves over the ground: 0 in the air, 1 on foot, 2 sliding.
static func footing(fighter: Fighter) -> int:
	return 2 if fighter.is_sliding() else int(fighter.is_on_floor())


@rpc("any_peer", "unreliable_ordered")
func _submit_state(life: int, at: Vector3, speed: Vector3, yaw: float, pitch: float,
		feet: int) -> void:
	var fighter := sender()
	if fighter == null or not fighter.alive or fighter.life != life:
		return
	if not (is_sane(at) and is_sane(speed) and is_finite(yaw) and is_finite(pitch)):
		return
	if at.length() > Arena.HALF_SIZE * 3.0 or not referee.allows_place(fighter, at):
		return
	fighter.global_position = at
	fighter.velocity = speed.limit_length(90.0)
	fighter.look_yaw = yaw
	fighter.look_pitch = pitch
	fighter.set_meta("footing", clampi(feet, 0, 2))


func _send_snapshot() -> void:
	var ids := PackedInt32Array()
	var data := PackedFloat32Array()
	for fighter: Fighter in fighters.values():
		if not fighter.alive:
			continue
		var simulated_here := fighter.id == 1 or fighter.brain != null
		var feet: int = footing(fighter) if simulated_here else fighter.get_meta("footing", 1)
		var at := fighter.global_position
		var speed := fighter.velocity
		ids.append(fighter.id)
		data.append_array([fighter.life, at.x, at.y, at.z, speed.x, speed.y, speed.z,
				fighter.look_yaw, fighter.look_pitch, feet])
	_snapshot.rpc(_clock, ids, data)


@rpc("authority", "call_local", "unreliable_ordered")
func _snapshot(time: float, ids: PackedInt32Array, data: PackedFloat32Array) -> void:
	_latest_snapshot = time
	for i in ids.size():
		var fighter: Fighter = fighters.get(ids[i])
		var at := i * SNAPSHOT_STRIDE
		if fighter == null or fighter.life != int(data[at]):
			continue
		fighter.record(time, Vector3(data[at + 1], data[at + 2], data[at + 3]),
				Vector3(data[at + 4], data[at + 5], data[at + 6]),
				data[at + 7], data[at + 8], data[at + 9] > 0.5, data[at + 9] > 1.5)

#endregion

#region Combat

## Called by the owner when the swing begins.
func start_attack(heavy: bool) -> void:
	_start_attack.rpc_id(1, heavy)


## Called by the owner at the moment the weapon connects.
func strike(me: Fighter) -> void:
	_strike.rpc_id(1, me.global_position, me.look_yaw, me.look_pitch, _view_time)


## What the local swing connects with right now, for instant feedback. The host
## still decides the damage.
func predict_contact(me: Fighter) -> Contact:
	var aim := Melee.aim_direction(me.look_yaw, me.look_pitch)
	predicted.clear()
	for hit in _find_targets(me, me.global_position, aim, _view_time, me.swing_heavy):
		predicted.append(hit.victim)
	if not predicted.is_empty():
		return Contact.FIGHTER
	if decoy_contact.is_valid() and decoy_contact.call(me, me.global_position, aim, me.swing_heavy):
		return Contact.FIGHTER
	var eye := me.global_position + Vector3.UP * EYE_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			eye, eye + aim * me.stats.weapon.reach_of(me.swing_heavy) * 0.8, Melee.WORLD_MASK)
	var blocked := not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	return Contact.WALL if blocked else Contact.NONE


func request_character(character: int) -> void:
	_request_character.rpc_id(1, character)


@rpc("any_peer", "call_local", "reliable")
func _request_character(character: int) -> void:
	var fighter := sender()
	if fighter != null and mode != Mode.RACE and character >= 0 and character < CHARACTERS.size():
		fighter.next_character = character


@rpc("any_peer", "call_local", "reliable")
func _start_attack(heavy: bool) -> void:
	var fighter := sender()
	if fighter != null:
		_begin_attack(fighter, heavy)


@rpc("any_peer", "call_local", "reliable")
func _strike(at: Vector3, yaw: float, pitch: float, view_time: float) -> void:
	var fighter := sender()
	if fighter == null or not (is_sane(at) and is_finite(yaw) and is_finite(pitch)
			and is_finite(view_time)):
		return
	_resolve_strike(fighter, claimed_place(fighter, at), yaw, pitch, view_time)


func _begin_attack(fighter: Fighter, heavy: bool) -> void:
	if fighter.donkey:
		referee.bray(fighter)
		return
	if referee.is_held(fighter):
		return
	# Packets bunch up, so allow a swing to arrive slightly early.
	if over or not fighter.alive or fighter.is_disabled() or _clock < fighter.attack_ready_at - 0.1 or parry.forbids_attack(fighter):
		return
	# Whoever strikes does not hold the weapon up any longer.
	fighter.parry_until = -1.0
	var weapon := fighter.stats.weapon
	fighter.attack_ready_at = maxf(_clock, fighter.attack_ready_at) + weapon.cooldown(heavy)
	fighter.strike_at = _clock + weapon.windup(heavy)
	fighter.strike_heavy = heavy
	fighter.protected_until = 0.0
	_attacked.rpc(fighter.id, heavy)


func _resolve_strike(attacker: Fighter, at: Vector3, yaw: float, pitch: float,
		view_time: float) -> void:
	if over or not attacker.alive or attacker.strike_at < 0.0 \
			or _clock < attacker.strike_at - 0.1 or _clock > attacker.strike_at + 1.0:
		return
	attacker.strike_at = -1.0
	var weapon := attacker.stats.weapon
	var aim := Melee.aim_direction(yaw, pitch)
	# Judge the hit by what the attacker saw on screen.
	var seen_at := clampf(view_time, _clock - MAX_REWIND, _clock)
	var hits := _find_targets(attacker, at, aim, seen_at, attacker.strike_heavy)
	var ambush := attacker.ambush
	attacker.ambush = false
	swing_resolved.emit(attacker, at, aim, attacker.strike_heavy)
	for hit in hits:
		if hit.victim.has_status(&"guard"):
			swing_blocked.emit(attacker, hit.victim)
			continue
		var push: Vector3 = hit.feet - at
		push.y = 0.0
		push = push.normalized() if push.length() > 0.05 else Vector3(aim.x, 0.0, aim.z).normalized()
		var land := _land.bind(attacker, hit.victim, attacker.strike_heavy, ambush, push, rewards.judge(attacker, hit.victim, at, hit.feet, push))
		match parry.takes(attacker, hit.victim, push, land):
			Parry.Verdict.LANDS:
				land.call()
			Parry.Verdict.TURNED:
				# The blade is stopped and reaches nobody behind.
				break


## Host: a blow that nothing turned away. It may have waited for a parry, and things may have changed since.
func _land(attacker: Fighter, victim: Fighter, heavy: bool, ambush: bool, push: Vector3, styles: int) -> void:
	if over or not victim.alive or victim.is_safe(_clock):
		return
	if victim.has_status(&"guard"):
		swing_blocked.emit(attacker, victim)
		return
	var weapon := attacker.stats.weapon
	var force := weapon.knockback(heavy)
	var amount := float(weapon.damage(heavy))
	if attacker.has_status(&"rage"):
		amount *= Abilities.RAGE_DAMAGE
	if ambush:
		var from_behind := push.dot(Melee.aim_direction(victim.look_yaw, 0.0)) > 0.3
		amount *= FoxiKit.ambush_scale(heavy, from_behind)
	if combos != null:
		amount *= combos.swing_scale(attacker, heavy, victim)
	hurt(victim, attacker, roundi(amount),
			push * force + Vector3.UP * force * 0.4, true, "Ağır vuruş" if heavy else "Hızlı vuruş")
	rewards.praise(attacker, styles)
	swing_landed.emit(attacker)
	if combos != null:
		combos.swing_hit(attacker, victim, heavy, ambush)


func _find_targets(attacker: Fighter, at: Vector3, aim: Vector3, seen_at: float,
		heavy: bool) -> Array[Dictionary]:
	var weapon := attacker.stats.weapon
	var eye := at + Vector3.UP * EYE_HEIGHT
	var space := get_world_3d().direct_space_state
	var hits: Array[Dictionary] = []
	for victim: Fighter in fighters.values():
		if victim == attacker or not victim.alive or victim.is_safe(_clock):
			continue
		var state := victim.sample(seen_at)
		var feet: Vector3 = state.position if not state.is_empty() else victim.global_position
		var distance := Melee.hit_distance(eye, aim, feet, weapon, heavy)
		if distance < INF and not Melee.is_blocked(space, eye, feet):
			hits.append({"victim": victim, "distance": distance, "feet": feet})
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	return hits.slice(0, weapon.max_targets)


## Host only. `charges` is false for damage that should not feed the ultimate. The victim reads `cause` when it dies.
func hurt(victim: Fighter, attacker: Fighter, amount: int, impulse: Vector3, charges := true, cause := "") -> void:
	if over or not victim.alive or victim.is_safe(_clock):
		return
	if combos != null:
		amount = roundi(amount * combos.damage_scale(attacker) * combos.abilities.hanz.hurt_scale(victim, attacker))
	if victim.has_status(&"rage"):
		amount = roundi(amount * Abilities.RAGE_TAKEN)
	var absorbed := mini(amount, victim.shield)
	amount = mini(amount - absorbed, victim.health)
	victim.last_attacker = attacker.id
	victim.last_hurt_at = _clock
	victim.last_cause = cause
	attacker.damage_dealt += amount + absorbed
	if charges:
		attacker.ultimate_charge += amount + absorbed
	_damaged.rpc(victim.id, attacker.id, victim.health - amount, victim.shield - absorbed, impulse)
	if victim.health == 0:
		_kill(victim, attacker)


## Host: kills whatever the shield says; the attacker gets the health that was left.
func execute(victim: Fighter, attacker: Fighter, impulse: Vector3, cause := "") -> void:
	if over or not victim.alive or victim.is_safe(_clock):
		return
	victim.last_attacker = attacker.id
	victim.last_hurt_at = _clock
	victim.last_cause = cause
	attacker.damage_dealt += victim.health
	mend(attacker, victim.health)
	_damaged.rpc(victim.id, attacker.id, 0, 0, impulse)
	_kill(victim, attacker)


## Host: gives health, or takes it when `amount` is negative. Never kills.
func mend(fighter: Fighter, amount: int) -> void:
	var health := clampi(fighter.health + amount, 1, fighter.stats.max_health)
	if fighter.alive and health != fighter.health:
		_healed.rpc(fighter.id, health)


## Host: back to full health.
func heal(fighter: Fighter) -> void:
	_healed.rpc(fighter.id, fighter.stats.max_health)


@rpc("authority", "call_local", "reliable")
func _healed(id: int, health: int) -> void:
	var fighter: Fighter = fighters.get(id)
	if fighter != null and fighter.alive:
		fighter.health = health
		health_changed.emit(fighter)


func _kill(victim: Fighter, attacker: Fighter) -> void:
	victim.respawn_at = _clock + RESPAWN_SECONDS
	_died.rpc(victim.id, attacker.id if attacker != null else 0, victim.last_cause)
	rewards.killed(victim, attacker)
	if attacker == null:
		return
	attacker.ultimate_charge += KILL_CHARGE
	if mode == Mode.RACE:
		attacker.next_character = race_character(attacker.kills)
		attacker.change_at = _clock + CHANGE_SECONDS
	if not warmup and attacker.kills >= kills_to_win:
		_end_match()


func _kill_fallen(fighter: Fighter) -> void:
	var attacker: Fighter = null
	if _clock - fighter.last_hurt_at < FALL_CREDIT_SECONDS:
		attacker = fighters.get(fighter.last_attacker)
	_damaged.rpc(fighter.id, fighter.last_attacker, 0, 0, Vector3.ZERO)
	fighter.last_cause = FELL
	_kill(fighter, attacker)


func clock() -> float:
	return _clock


## True when this peer moves the fighter's body.
func simulates(fighter: Fighter) -> bool:
	return fighter.id == multiplayer.get_unique_id() or fighter.brain != null


@rpc("authority", "call_local", "reliable")
func _attacked(id: int, heavy: bool) -> void:
	var fighter: Fighter = fighters.get(id)
	if fighter == null:
		return
	fighter.swing_heavy = heavy
	if fighter.model != null:
		fighter.model.play_attack(heavy)
	fighter_attacked.emit(fighter, heavy)


@rpc("authority", "call_local", "reliable")
func _damaged(victim_id: int, attacker_id: int, health: int, shield: int, impulse: Vector3) -> void:
	var victim: Fighter = fighters.get(victim_id)
	if victim == null:
		return
	victim.health = health
	victim.shield = shield
	# Whoever struck has seen the reaction already.
	if attacker_id != multiplayer.get_unique_id() or impulse == Vector3.ZERO or not victim.has_shown_blow():
		victim.show_blow(impulse)
	if impulse != Vector3.ZERO:
		victim.last_push = impulse
		victim.last_push_at = _clock
	if (victim_id == multiplayer.get_unique_id() or victim.brain != null) and not victim.is_unstoppable() and not victim.has_status(&"phase"):
		victim.velocity += impulse
		if impulse != Vector3.ZERO:
			victim.shove()
	fighter_damaged.emit(victim, fighters.get(attacker_id), impulse)


@rpc("authority", "call_local", "reliable")
func _died(victim_id: int, attacker_id: int, cause: String) -> void:
	var victim: Fighter = fighters.get(victim_id)
	if victim == null:
		return
	victim.alive = false
	victim.death_cause = cause
	victim.clear_effects()
	victim.deaths += 1
	victim.strike_at = -1.0
	if victim.model != null:
		victim.model.play_death(victim.last_push if Feel.on and _clock - victim.last_push_at < 0.3 else Vector3.ZERO)
	var attacker: Fighter = fighters.get(attacker_id)
	if attacker != null:
		attacker.kills += 1
	fighter_died.emit(victim, attacker)
	roster_changed.emit()

#endregion

#region Rules (host)

func _run_bots(delta: float) -> void:
	var everyone := fighters.values()
	for bot: Fighter in everyone:
		if bot.brain == null or not bot.alive or over:
			continue
		if bots_frozen:
			# Stands still, but can still be pushed, lifted and pulled.
			var still := PlayerCommand.new()
			still.yaw = bot.look_yaw
			still.pitch = bot.look_pitch
			bot.simulate(still, delta)
			bot.weapon_timer.advance(delta)
			continue
		bot.brain.decoys = decoys
		bot.brain.clock = _clock
		bot.brain.parry_on = parry.enabled
		bot.can_slide = Feel.on
		var cmd := bot.brain.think(bot, everyone, delta)
		_keep_bot_on_floor(bot, cmd)
		bot.look_yaw = cmd.yaw
		bot.look_pitch = cmd.pitch
		bot.simulate(cmd, delta)
		if bot.brain.wants_parry:
			parry.press(bot)
		if bot.brain.wants_attack and not bot.is_disabled() and not bot.hands_busy() and not parry.holds_back(bot) and bot.weapon_timer.try_start(bot.stats.weapon, bot.brain.wants_heavy):
			_begin_attack(bot, bot.brain.wants_heavy)
		if bot.weapon_timer.advance(delta):
			_resolve_strike(bot, bot.global_position, cmd.yaw, cmd.pitch, _clock)


## Bots brake or turn away before a drop, and only jump where they can land.
func _keep_bot_on_floor(bot: Fighter, cmd: PlayerCommand) -> void:
	var momentum := Vector3(bot.velocity.x, 0.0, bot.velocity.z)
	if not bot.is_on_floor():
		# Steer back when the flight would end over a drop.
		if not _has_floor(bot.global_position + momentum * 0.35):
			_steer(cmd, _way_to_floor(bot))
		return
	var heading := (Basis(Vector3.UP, cmd.yaw) * Vector3(cmd.move.x, 0.0, -cmd.move.y)).normalized()
	if cmd.jump_pressed and not (_has_floor(bot.global_position + heading * 4.0)
			and _has_floor(bot.global_position + heading * 7.0)):
		cmd.jump_pressed = false
	if _has_floor(bot.global_position + heading * 1.6) and _has_floor(bot.global_position + momentum * 0.3 + heading * 0.8):
		return
	cmd.sprint = false
	cmd.jump_pressed = false
	_steer(cmd, _way_to_floor(bot))


func _way_to_floor(bot: Fighter) -> Vector3:
	var best := Vector3.ZERO
	for i in 8:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		if _has_floor(bot.global_position + direction * 1.5) and _has_floor(bot.global_position + direction * 3.5):
			best += direction
	return best.normalized() if best.length() > 0.1 else Vector3.ZERO


func _steer(cmd: PlayerCommand, direction: Vector3) -> void:
	var inward := Basis(Vector3.UP, cmd.yaw).inverse() * direction
	cmd.move = Vector2(inward.x, -inward.z)


func _has_floor(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 7.0, Melee.WORLD_MASK)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _run_rules() -> void:
	if over:
		time_left -= get_physics_process_delta_time()
		if time_left <= 0.0 or rewards.everybody_ready():
			_restart_match()
		return
	if time_left <= 0.0:
		_end_match()
		return
	for fighter: Fighter in fighters.values():
		if not fighter.alive and _clock >= fighter.respawn_at:
			_respawn(fighter)
		elif fighter.alive and fighter.global_position.y < arena.map.kill_height:
			_kill_fallen(fighter)
		elif mode == Mode.RACE and fighter.alive and fighter.next_character != fighter.character \
				and _clock >= fighter.change_at and _is_idle(fighter):
			var full := CHARACTERS[fighter.next_character].max_health
			var share := float(fighter.health) / fighter.stats.max_health + CHANGE_HEALTH
			_transformed.rpc(fighter.id, fighter.next_character, clampi(roundi(full * share), 1, full))
	# Keep the clients' clocks honest.
	if _tick % 300 == 0:
		_match_state.rpc(time_left, over, winner_name, warmup, kills_to_win, mode, race_order)


## Nobody changes in the middle of a swing or an ability.
func _is_idle(fighter: Fighter) -> bool:
	# A swing whose impact never arrived was broken off.
	return (fighter.strike_at < 0.0 or _clock > fighter.strike_at + 1.0) and not fighter.is_disabled() and not fighter.hands_busy() and not fighter.is_unstoppable() \
			and not fighter.has_status(&"caught") and not fighter.has_status(&"guard") \
			and (combos == null or combos.abilities.is_idle(fighter))


@rpc("authority", "call_local", "reliable")
func _transformed(id: int, character: int, health: int) -> void:
	var fighter: Fighter = fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	fighter.character = character
	fighter.stats = CHARACTERS[character]
	fighter.health = health
	var rush: float = fighter.statuses.get(&"rush", 0.0)
	change_body(fighter)
	if rush > 0.0:
		# The reward for the kill that brought the new character.
		fighter.statuses[&"rush"] = rush


## Where this peer sees the fighter.
func seen_position(fighter: Fighter) -> Vector3:
	return fighter.visual.global_position if fighter.visual != null else fighter.global_position


## Every peer: goes on in another shape, in the same place. Whatever was under way ends.
func change_body(fighter: Fighter) -> void:
	fighter.clear_effects()
	fighter.weapon_timer.reset()
	fighter.attack_ready_at = 0.0
	fighter.strike_at = -1.0
	fighter.cooldowns = [0.0, 0.0, 0.0]
	fighter.ability_ready_at = [0.0, 0.0, 0.0]
	# The body of others only stands where it was last shown.
	var place := fighter.visual.global_transform if fighter.visual != null else fighter.global_transform
	fighter.setup_visual(fighter.id != multiplayer.get_unique_id())
	if fighter.visual != null:
		fighter.visual.global_transform = place
		if not fighter.alive:
			fighter.visual.hide()
	fighter_transformed.emit(fighter)


func _respawn(fighter: Fighter) -> void:
	fighter.attack_ready_at = 0.0
	fighter.strike_at = -1.0
	fighter.protected_until = _clock + SPAWN_PROTECTION
	_respawned.rpc(fighter.id, fighter.next_character, fighter.life + 1, _pick_spawn())


func _end_match() -> void:
	_match_state.rpc(INTERMISSION_SECONDS, true, ranking()[0].player_name, false, kills_to_win, mode, race_order)


func _restart_match() -> void:
	_scores_reset.rpc()
	_lost_scores.clear()
	_draw_order()
	_match_state.rpc(match_seconds, false, "", false, kills_to_win, mode, race_order)
	for fighter: Fighter in fighters.values():
		if mode == Mode.RACE:
			fighter.next_character = race_character(0)
		_respawn(fighter)


## The spawn point farthest from any living fighter.
func _pick_spawn() -> Vector3:
	var best := arena.spawn_points[0]
	var best_distance := -1.0
	var points := arena.spawn_points.duplicate()
	points.shuffle()
	for point in points:
		var nearest := INF
		for fighter: Fighter in fighters.values():
			if fighter.alive:
				nearest = minf(nearest, point.distance_to(fighter.global_position))
		if nearest > best_distance:
			best = point
			best_distance = nearest
	return best


@rpc("authority", "call_local", "reliable")
func _respawned(id: int, character: int, life: int, spawn: Vector3) -> void:
	var fighter: Fighter = fighters.get(id)
	if fighter == null:
		return
	var changed := fighter.character != character
	fighter.character = character
	fighter.stats = CHARACTERS[character]
	fighter.health = fighter.stats.max_health
	fighter.alive = true
	fighter.life = life
	fighter.last_hurt_at = -100.0
	fighter.clear_effects()
	fighter.weapon_timer.reset()
	fighter.clear_history()
	fighter.teleport(spawn)
	if changed:
		fighter.setup_visual(id != multiplayer.get_unique_id())
	elif fighter.model != null:
		fighter.visual.show()
		fighter.visual.global_position = spawn
		fighter.model.reset_pose()
	fighter_respawned.emit(fighter)


@rpc("authority", "call_local", "reliable")
func _match_state(seconds: float, is_over: bool, winner: String, is_warmup: bool, goal: int,
		played: Mode, order: PackedInt32Array) -> void:
	mode = played
	race_order = order
	kills_to_win = goal
	warmup = is_warmup
	time_left = seconds
	over = is_over
	winner_name = winner


@rpc("authority", "call_local", "reliable")
func _scores_reset() -> void:
	for fighter: Fighter in fighters.values():
		fighter.kills = 0
		fighter.deaths = 0
		fighter.ultimate_charge = 0
		fighter.damage_dealt = 0
		fighter.combos_done = 0
	match_restarted.emit()
	roster_changed.emit()

#endregion


## The fighter owned by whoever sent the current RPC, on the host only.
func sender() -> Fighter:
	if not active or not multiplayer.is_server():
		return null
	var id := multiplayer.get_remote_sender_id()
	var fighter: Fighter = fighters.get(1 if id == 0 else id)
	return fighter if fighter != null and (id == 0 or referee.hears(fighter)) else null


## Numbers beyond any map would only break the arithmetic of everyone.
static func is_sane(vector: Vector3) -> bool:
	return vector.is_finite() and vector.abs()[vector.abs().max_axis_index()] < EDGE_OF_THE_WORLD


## Host: where `fighter` says it is while it does something, or its last known place when that cannot be.
func claimed_place(fighter: Fighter, at: Vector3) -> Vector3:
	if at.distance_to(fighter.global_position) > MAX_CLAIM_DISTANCE \
			or Melee.is_blocked(get_world_3d().direct_space_state, fighter.global_position + Vector3.UP * 0.9, at):
		return fighter.global_position
	return at
