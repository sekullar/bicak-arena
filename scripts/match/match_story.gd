class_name MatchStory
extends Node
## Follows the match for what is worth telling: series, revenge and awards. Series are counted
## by every peer from the same deaths; the awards come from the host, which knows the totals.

## Something for the big text. `kind` names the sound, `mine` is true for the player who did it.
signal told(kind: StringName, title: String, note: String, mine: bool)
signal awarded(awards: Array)

## Kills that follow each other within this time belong together.
const CHAIN_SECONDS := 6.0
## Every kill without dying climbs one step, each with its own title and sound (kill1, kill2, ...).
## Further kills stay on the last step.
const STEPS: PackedStringArray = ["", "ÇİFTE!", "ÜÇTE ÜÇ!", "KATLİAM!", "KUDURDU!", "HASTALIKLI!", "EZİP GEÇTİ!",
		"DURDURULAMIYOR!", "HÜKMEDİYOR!", "MEGA KATLİAM!", "İLAH GİBİ!", "CANAVAR!", "YOK ARTIK!"]
const SHUTDOWN_STREAK := 3
const LAST_SECONDS := 60.0
const MAX_AWARDS := 4

@export var match_: Match

var _clock := 0.0
var _first_blood := false
var _last_minute := false
var _was_over := false
## By fighter id: streak, chain, chain_at, nemesis, best_chain, falls, revenges.
var _records: Dictionary[int, Dictionary] = {}


func _ready() -> void:
	match_.fighter_died.connect(_on_died)
	match_.match_restarted.connect(_clear)
	match_.session_reset.connect(_clear)


func _clear() -> void:
	_records.clear()
	_first_blood = false
	_last_minute = false


func record_of(id: int) -> Dictionary:
	return _records.get_or_add(id, {"streak": 0, "chain": 0, "chain_at": -INF, "nemesis": 0,
			"best_chain": 0, "falls": 0, "revenges": 0})


func _process(delta: float) -> void:
	_clock += delta
	if not match_.active or match_.warmup:
		_was_over = false
		return
	if not _last_minute and not match_.over and match_.time_left < LAST_SECONDS and match_.time_left > 1.0:
		_last_minute = true
		told.emit(&"son_dakika", "SON DAKİKA!", "", true)
	if match_.over and not _was_over and multiplayer.is_server():
		_hand_out.rpc(_awards())
	_was_over = match_.over


func _on_died(victim: Fighter, attacker: Fighter) -> void:
	var lost := record_of(victim.id)
	var ended: int = lost.streak
	lost.streak = 0
	lost.chain = 0
	if victim.death_cause == Match.FELL:
		lost.falls += 1
	if attacker == null or attacker == victim:
		return
	var won := record_of(attacker.id)
	won.streak += 1
	won.chain = won.chain + 1 if _clock - won.chain_at < CHAIN_SECONDS else 1
	won.chain_at = _clock
	won.best_chain = maxi(won.best_chain, won.chain)
	var revenge: bool = won.nemesis == victim.id
	if revenge:
		won.nemesis = 0
		won.revenges += 1
	lost.nemesis = attacker.id
	_tell(attacker, victim, won, ended, revenge)


## One headline per kill. The first of a life has no title of its own, but still its sound.
func _tell(attacker: Fighter, victim: Fighter, won: Dictionary, ended: int, revenge: bool) -> void:
	var mine := attacker == match_.local_fighter()
	var news: Array = []
	var step := mini(won.streak, STEPS.size())
	if step >= 2:
		news.append([StringName("kill%d" % step), STEPS[step - 1]])
	if not _first_blood and not match_.warmup:
		_first_blood = true
		news.append([&"ilk_kan", "İLK KAN!"])
	if ended >= SHUTDOWN_STREAK:
		news.append([&"seri_bitti", "SERİ BİTTİ!"])
	if revenge and mine:
		news.append([&"intikam", "İNTİKAM!"])
	if news.is_empty():
		if mine:
			told.emit(&"kill1", "", "", true)
		return
	var note := ""
	if news[0][0] == &"seri_bitti":
		note = "%s, %s adlı oyuncunun %d'lik serisini bitirdi" % [attacker.player_name, victim.player_name, ended]
	elif not mine:
		note = attacker.player_name
	elif news.size() > 1:
		note = news[1][1]
	elif revenge:
		note = victim.player_name
	told.emit(news[0][0], news[0][1], note, mine)


#region Awards

## Each entry: title, name of the winner, reason. Nobody gets two while others have none.
func _awards() -> Array:
	var offers: Array = []
	_offer(offers, "SERİ KATİL", 2, func(f: Fighter) -> int: return record_of(f.id).best_chain, "peş peşe %d")
	_offer(offers, "KOMBOCU", 2, func(f: Fighter) -> int: return f.combos_done, "%d kombo")
	_offer(offers, "YERÇEKİMİ KURBANI", 1, func(f: Fighter) -> int: return record_of(f.id).falls, "%d kez boşluğa düştü")
	_offer(offers, "DAYAKÇI", 1, func(f: Fighter) -> int: return f.damage_dealt, "%d hasar")
	_offer(offers, "KİNCİ", 2, func(f: Fighter) -> int: return record_of(f.id).revenges, "%d intikam")
	_offer(offers, "AKROBAT", 3, func(f: Fighter) -> int:
		return match_.rewards.count_of(f.id, Rewards.Style.AIR) + match_.rewards.count_of(f.id, Rewards.Style.SLIDE), "%d havalı vuruş")
	_offer(offers, "SİNSİ", 3, func(f: Fighter) -> int: return match_.rewards.count_of(f.id, Rewards.Style.BEHIND), "%d kez arkadan")
	_offer(offers, "KUM TORBASI", 3, func(f: Fighter) -> int: return f.deaths, "%d kez öldü")
	var given: Array = []
	var names := {}
	for fresh in [true, false]:
		for offer: Array in offers:
			if given.size() < MAX_AWARDS and not given.has(offer) and names.has(offer[1]) != fresh:
				given.append(offer)
				names[offer[1]] = true
	return given


func _offer(offers: Array, title: String, least: int, count: Callable, reason: String) -> void:
	var best: Fighter = null
	var most := least - 1
	for fighter in match_.ranking():
		var amount: int = count.call(fighter)
		if amount > most:
			most = amount
			best = fighter
	if best != null:
		offers.append([title, best.player_name, reason % most])


@rpc("authority", "call_local", "reliable")
func _hand_out(awards: Array) -> void:
	awarded.emit(awards)

#endregion
