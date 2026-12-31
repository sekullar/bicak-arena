class_name Rewards
extends Node
## What a kill brings, what kind of hit it was, and who is ready for the next match. The host decides everything;
## an attacker hears about the style of the own hits.

## The local player landed a hit with style. `styles` holds one or more of `Style`.
signal styled(styles: int)
## The local player killed somebody and is faster for a while.
signal rushed
## Players who want the next match now, of all people in the game.
signal votes_changed(ready: int, needed: int)

enum Style { AIR = 1, SLIDE = 2, BEHIND = 4 }

const HEALTH := 20
## For whoever ends a series of so many kills.
const SHUTDOWN_HEALTH := 40
const SHUTDOWN_SERIES := MatchStory.SHUTDOWN_STREAK
const RUSH_SECONDS := 2.0
const RUSH_SPEED := 1.15
## Heals with every hit already.
const DRAK := 5
## Everybody hops all the time: only a blow from this far above the victim counts as one from the air.
const AIR_HEIGHT := 0.8
## How well the push has to agree with the view of the victim to come from behind.
const BEHIND := 0.5

var match_: Match

## Host: kills since the last death by fighter id.
var _series: Dictionary[int, int] = {}
## Host: hits by fighter id and style.
var _styles: Dictionary[int, Dictionary] = {}
## Host: who does not want to wait for the next match.
var _votes: Dictionary[int, bool] = {}


func _ready() -> void:
	match_.match_restarted.connect(_clear)
	match_.session_reset.connect(_clear)
	match_.roster_changed.connect(_recount)


func _clear() -> void:
	_series.clear()
	_styles.clear()
	_votes.clear()
	votes_changed.emit(0, 0)

#region Kills

## Host: called for every death, `attacker` is null when nobody did it.
func killed(victim: Fighter, attacker: Fighter) -> void:
	var ended: int = _series.get(victim.id, 0)
	_series.erase(victim.id)
	if attacker == null or attacker == victim:
		return
	_series[attacker.id] = _series.get(attacker.id, 0) + 1
	if not attacker.alive:
		return
	# In the weapon race the change of the character gives health.
	if attacker.character != DRAK and match_.mode != Match.Mode.RACE:
		match_.mend(attacker, SHUTDOWN_HEALTH if ended >= SHUTDOWN_SERIES else HEALTH)
	_rush.rpc(attacker.id)


@rpc("authority", "call_local", "reliable")
func _rush(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	fighter.statuses[&"rush"] = RUSH_SECONDS
	if fighter == match_.local_fighter():
		rushed.emit()

#endregion

#region Style

## Host: what is special about a hit from `at` on somebody at `feet`, pushed along `push`.
func judge(attacker: Fighter, victim: Fighter, at: Vector3, feet: Vector3, push: Vector3) -> int:
	var styles := 0
	var ground: int = Match.footing(attacker) if match_.simulates(attacker) else attacker.get_meta("footing", 1)
	if ground == 2:
		styles |= Style.SLIDE
	elif ground == 0 and at.y - feet.y > AIR_HEIGHT:
		styles |= Style.AIR
	if push.dot(Melee.aim_direction(victim.look_yaw, 0.0)) > BEHIND:
		styles |= Style.BEHIND
	return styles


## Host: counts the hit and tells the attacker.
func praise(attacker: Fighter, styles: int) -> void:
	if styles == 0:
		return
	var counts: Dictionary = _styles.get_or_add(attacker.id, {})
	for style: int in Style.values():
		if styles & style:
			counts[style] = counts.get(style, 0) + 1
	if attacker.brain != null:
		return
	if attacker.id == multiplayer.get_unique_id():
		styled.emit(styles)
	elif attacker.id in multiplayer.get_peers():
		_praised.rpc_id(attacker.id, styles)


## Host: hits of this style in this match.
func count_of(id: int, style: Style) -> int:
	return _styles.get(id, {}).get(style, 0)


@rpc("authority", "reliable")
func _praised(styles: int) -> void:
	styled.emit(styles)

#endregion

#region Next match

## The local player does not want to look at the results any longer.
func vote() -> void:
	if match_.active and match_.over:
		_vote.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _vote() -> void:
	var fighter := match_.sender()
	if fighter != null and match_.over and not _votes.has(fighter.id):
		_votes[fighter.id] = true
		_count_votes.rpc(_voted(), match_.people())


@rpc("authority", "call_local", "reliable")
func _count_votes(voted: int, needed: int) -> void:
	votes_changed.emit(voted, needed)


## Somebody came or left while the others wait.
func _recount() -> void:
	if match_.active and match_.over and multiplayer.is_server() and not _votes.is_empty():
		_count_votes.rpc(_voted(), match_.people())


func _voted() -> int:
	return _votes.keys().filter(func(id: int) -> bool: return match_.fighters.has(id)).size()


## Host: nobody wants to wait. Somebody who leaves is not waited for either.
func everybody_ready() -> bool:
	return _voted() > 0 and _voted() >= match_.people()

#endregion
