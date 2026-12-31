class_name Combos
extends Node
## Optional rules that reward chains of attacks and abilities, per character.
## The host keeps the state and tells the owner what was earned.

# Windy
const GALE_DASH := 1.3
const HUNT_SECONDS := 7.0
const TEMPEST_SECONDS := 45.0
const TEMPEST_DASH := 1.4
const TEMPEST_DAMAGE := 1.35
# Bulli
const RAGE_CHAIN: Array[float] = [7.5, 10.0]
const ROCKS_FOR_ULTIMATE := 2
# Foxi
const HOOK_CHARGES := 3
const HOOK_POWER := 1.5
const HOOK_COOLDOWN := 2.0
const CHAINED_SECONDS := 4.0
const CHAINED_DAMAGE := 1.3
# Fismo
const IGNITE_COOLDOWN := 4.0
const SLAMS_FOR_ULTIMATE := 5
## Growth of the slam for every hit collected so far.
const SLAM_REACH := 0.15
const SLAM_SPREAD := 5.0
# Morvi
const SHADE_SECONDS := 6.0
# Drak
## Time in which the blood cloud heals after a successful leap.
const BITE_SECONDS := 3.0
const BITE_HEAL := 15
const SCENT_SECONDS := 10.0
# Zappi
## The dash is not renewed again by the same victim for this long.
const CONDUCTOR_PAUSE := 4.0
const ROD_DAMAGE := 46
## Time after both hits of the returning bolt in which a kill counts, and the share of the ultimate it gives.
const CIRCUIT_SECONDS := 5.0
const CIRCUIT_SHARE := 0.5
# Hanz
const EDGE_SECONDS := 6.0
const EDGE_DAMAGE := 1.18
# Shad
## Sharpened blades against somebody caught with the ultimate.
const PREY_SECONDS := 8.0
const PREY_DAMAGE := 1.85

const NEVER := 100000.0

var enabled := true
var abilities: Abilities
var match_: Match:
	get:
		return abilities.match_

## Host: progress by fighter id.
var _progress: Dictionary[int, Dictionary] = {}
var _feed := ComboFeed.new()


func _ready() -> void:
	add_child(_feed)
	match_.fighter_died.connect(_on_died)
	for change: Signal in [match_.fighter_respawned, match_.fighter_transformed]:
		change.connect(func(fighter: Fighter) -> void:
			if multiplayer.is_server():
				_set_count.rpc(fighter.id, _of(fighter).count))


func clear() -> void:
	_progress.clear()
	_feed.clear()
	for fighter: Fighter in match_.fighters.values():
		fighter.hook_charges = 0
		fighter.combo_count = 0


func _of(fighter: Fighter) -> Dictionary:
	var state: Dictionary = _progress.get_or_add(fighter.id, {})
	if state.get("character") != fighter.character:
		state.clear()
		state.merge({"character": fighter.character, "count": 0})
		_reset_life(state)
	return state


## What a death takes away. Hits collected for an ultimate stay, like its points.
func _reset_life(state: Dictionary) -> void:
	state.merge({"marked": {}, "hunted": {}, "hunt_until": 0.0, "rage": 0, "strong_hook": false, "charged": false,
			"conducted": {}, "circuit": {}, "prey": {}}, true)


func cooldown(character: int, slot: int) -> float:
	if enabled and slot == 2:
		if character == 2:
			return HOOK_COOLDOWN
		if character == 3:
			return IGNITE_COOLDOWN
	return Abilities.COOLDOWNS[character][slot]


#region Damage

## Factor for everything this fighter deals.
func damage_scale(attacker: Fighter) -> float:
	return TEMPEST_DAMAGE if attacker.has_status(&"tempest") else 1.0


## Additional factor for a swing of the weapon.
func swing_scale(attacker: Fighter, heavy: bool, victim: Fighter = null) -> float:
	if attacker.has_status(&"sharp"):
		var caught: bool = enabled and victim != null and _of(attacker).prey.get(victim.id, 0.0) > match_.clock()
		return PREY_DAMAGE if caught else ShadKit.SHARP_DAMAGE
	return CHAINED_DAMAGE if heavy and attacker.has_status(&"chained") else 1.0


## Host: a swing hurt someone.
func swing_hit(attacker: Fighter, victim: Fighter, heavy: bool, ambush: bool) -> void:
	if not enabled or not attacker.alive:
		return
	match attacker.character:
		0:
			var grounded: bool = attacker.is_on_floor() if match_.simulates(attacker) \
					else int(attacker.get_meta("footing", 1)) > 0
			if not grounded:
				_set_cooldown.rpc(attacker.id, 0, 0.0)
				_tell(attacker, "HAVADA VURUŞ: C hazır")
		2:
			if heavy and ambush:
				_of(attacker).strong_hook = true
				_set_cooldown.rpc(attacker.id, 1, 0.0)
				_set_hooks.rpc(attacker.id, HOOK_CHARGES)
				_tell(attacker, "PUSU: Q hazır, 3 güçlü kanca")
			if heavy and attacker.has_status(&"chained") and not victim.alive:
				_fill_ultimate(attacker)
		4:
			if heavy and attacker.has_status(&"shade"):
				_set_cooldown.rpc(attacker.id, 0, 0.0)
				_tell(attacker, "GÖLGE VURUŞU: C hazır")
				if not victim.alive:
					_fill_ultimate(attacker)

#endregion

#region Windy

## Host: the small tornado hurt someone.
func wind_hit(attacker: Fighter, victim: Fighter) -> void:
	if not enabled or not attacker.alive:
		return
	var marked: Dictionary = _of(attacker).marked
	if marked.is_empty():
		_tell(attacker, "RÜZGÂR ARKANDA: sonraki dash +%30")
	marked[victim.id] = true
	if not attacker.has_status(&"gale"):
		abilities._set_status.rpc(attacker.id, &"gale", NEVER)


## Owner: factor for the length of a dash charged to `power`.
func dash_scale(me: Fighter, power: float) -> float:
	var factor := lerpf(1.0, GALE_DASH, power) if me.has_status(&"gale") else 1.0
	return factor * (TEMPEST_DASH if me.has_status(&"tempest") else 1.0)


## Host: the dash after a tornado hit opens the hunt for its victims.
func dashed(fighter: Fighter) -> void:
	if not enabled:
		return
	var state := _of(fighter)
	if state.marked.is_empty():
		return
	state.hunted = state.marked
	state.marked = {}
	state.hunt_until = match_.clock() + HUNT_SECONDS
	_start_hunt.rpc(fighter.id)


@rpc("authority", "call_local", "reliable")
func _start_hunt(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null and fighter.alive:
		fighter.statuses.erase(&"gale")
		fighter.statuses[&"hunt"] = HUNT_SECONDS

#endregion

#region Bulli

func rage_started(fighter: Fighter) -> void:
	_of(fighter).rage = 0


@rpc("authority", "call_local", "reliable")
func _prolong_rage(id: int, seconds: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null or not fighter.alive:
		return
	fighter.statuses[&"rage"] = seconds
	fighter.stop_attached()
	abilities._attach(&"rage_aura", fighter, seconds, 1.1, Vector3.FORWARD)
	abilities._sound(&"bull_rage", abilities._seen_position(fighter))


func rock_hit(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		_collect(fighter, ROCKS_FOR_ULTIMATE)

#endregion

#region Foxi

## Host: a hook was started; charges are spent first.
func spends_hook(fighter: Fighter) -> bool:
	return enabled and fighter.character == 2 and fighter.hook_charges > 0


func hook_started(fighter: Fighter) -> void:
	_set_hooks.rpc(fighter.id, fighter.hook_charges - 1)
	_of(fighter).charged = true


## Host: damage of the hook that is being thrown.
func hook_damage(fighter: Fighter) -> int:
	var state := _of(fighter)
	if state.charged:
		state.charged = false
		abilities._set_status.rpc(fighter.id, &"chained", CHAINED_SECONDS)
	if not enabled or not state.strong_hook:
		return FoxiKit.HOOK_DAMAGE
	state.strong_hook = false
	return roundi(FoxiKit.HOOK_DAMAGE * HOOK_POWER)


@rpc("authority", "call_local", "reliable")
func _set_hooks(id: int, count: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.hook_charges = maxi(count, 0)

#endregion

#region Fismo

func slam_hit(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		_collect(fighter, SLAMS_FOR_ULTIMATE)


## Factor for the reach of the slam.
func quake_reach(fighter: Fighter) -> float:
	return 1.0 + SLAM_REACH * fighter.combo_count if enabled else 1.0


## Degrees added to each side of the slam.
func quake_spread(fighter: Fighter) -> float:
	return SLAM_SPREAD * fighter.combo_count if enabled else 0.0


## Every peer: the shield waits while the hand blast lasts.
func holds_shield(fighter: Fighter) -> bool:
	return enabled and fighter.shield > 0 and fighter.has_status(&"beam") and fighter.has_status(&"shield")

#endregion

#region Morvi

## Host: C was used, as a shadow walk or as a jump to a soul.
func shadow_used(fighter: Fighter) -> void:
	if enabled:
		abilities._set_status.rpc(fighter.id, &"shade", SHADE_SECONDS)


## Host: jumped to the place of a kill with the giant crow.
func soul_taken(fighter: Fighter) -> void:
	if not enabled or not fighter.alive:
		return
	match_.heal(fighter)
	_fill_ultimate(fighter)
	_tell(fighter, "RUH ALINDI: can ve ulti doldu")

#endregion

#region Drak

## Host: the leap reached someone.
func bitten(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		abilities._set_status.rpc(fighter.id, &"bite", BITE_SECONDS)


## Host: true once after every fresh bite.
func take_bite(fighter: Fighter) -> bool:
	if not enabled or not fighter.has_status(&"bite"):
		return false
	_end_bite.rpc(fighter.id)
	_tell(fighter, "KAN BANYOSU: +%d can" % BITE_HEAL)
	return true


@rpc("authority", "call_local", "reliable")
func _end_bite(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"bite")


## Host: the feast hit from behind.
func fed_from_behind(fighter: Fighter) -> void:
	if not enabled or not fighter.alive:
		return
	abilities._set_status.rpc(fighter.id, &"reveal", SCENT_SECONDS)
	_tell(fighter, "KAN KOKUSU: herkes 10 sn görünür")

#endregion

#region Zappi

## Host: the orb slowed someone, so the dash through him comes for free.
func soaked(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		abilities._set_status.rpc(fighter.id, &"conductor", ZappiKit.ORB_SLOW)


## Host: dashed through someone slowed by the own orb.
func conducted(fighter: Fighter, victim: Fighter) -> void:
	var conducted_: Dictionary = _of(fighter).conducted
	if not enabled or not fighter.alive or conducted_.get(victim.id, 0.0) > match_.clock():
		return
	conducted_[victim.id] = match_.clock() + CONDUCTOR_PAUSE
	_set_cooldown.rpc(fighter.id, 1, 0.0)
	_tell(fighter, "İLETKEN: Q hazır")


## Host: the dash charged someone.
func charged(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		abilities._set_status.rpc(fighter.id, &"rod", ZappiKit.CHARGED_SECONDS)


## Host: lightning found a charged victim.
func discharged(fighter: Fighter) -> void:
	_tell(fighter, "PARATONER: %d hasar" % ROD_DAMAGE)


## Host: the bolt hit the same victim on both ways.
func short_circuited(fighter: Fighter, victim: Fighter) -> void:
	_of(fighter).circuit[victim.id] = match_.clock() + CIRCUIT_SECONDS

#endregion

#region Hanz

## Host: the dash hurt someone, which sharpens the next two flying cuts.
func drew_blood(fighter: Fighter) -> void:
	if enabled and fighter.alive and not fighter.has_status(&"edge"):
		_tell(fighter, "KAN TADI: sonraki E +%%%d" % roundi(100.0 * (EDGE_DAMAGE - 1.0)))
	if enabled and fighter.alive:
		abilities._set_status.rpc(fighter.id, &"edge", EDGE_SECONDS)


## Host: factor of the flying cuts; uses the bonus up.
func cut_scale(fighter: Fighter) -> float:
	if not enabled or not fighter.has_status(&"edge"):
		return 1.0
	_end_edge.rpc(fighter.id)
	return EDGE_DAMAGE


@rpc("authority", "call_local", "reliable")
func _end_edge(id: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.statuses.erase(&"edge")


## Host: the victim of the dragon is still alive.
func dragon_survived(fighter: Fighter) -> void:
	if enabled and fighter.alive:
		_set_cooldown.rpc(fighter.id, 0, 0.0)
		_tell(fighter, "YARIM KALAN İŞ: C hazır")

#endregion

#region Shad

## Host: the ultimate reached its victim.
func hunted_down(fighter: Fighter, victim: Fighter) -> void:
	if not enabled:
		return
	_of(fighter).prey[victim.id] = match_.clock() + PREY_SECONDS
	abilities._set_status.rpc(fighter.id, &"caught_prey", PREY_SECONDS)

#endregion

#region Common

func _collect(fighter: Fighter, needed: int) -> void:
	var state := _of(fighter)
	state.count += 1
	if state.count >= needed:
		state.count = 0
		_fill_ultimate(fighter)
	_set_count.rpc(fighter.id, state.count)


func _fill_ultimate(fighter: Fighter) -> void:
	fighter.ultimate_charge = Abilities.ULTIMATE_COST[fighter.character] * Abilities.CHARGE_PER_POINT
	_tell(fighter, "KOMBO: Ulti hazır!")


@rpc("authority", "call_local", "reliable")
func _set_count(id: int, count: int) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter != null:
		fighter.combo_count = count


@rpc("authority", "call_local", "reliable")
func _set_cooldown(id: int, slot: int, seconds: float) -> void:
	var fighter: Fighter = match_.fighters.get(id)
	if fighter == null:
		return
	fighter.cooldowns[slot] = seconds
	if multiplayer.is_server():
		fighter.ability_ready_at[slot] = match_.clock() + seconds


func _on_died(victim: Fighter, attacker: Fighter) -> void:
	victim.hook_charges = 0
	if not multiplayer.is_server():
		return
	_reset_life(_of(victim))
	if not enabled or attacker == null or attacker == victim or not attacker.alive:
		return
	var state := _of(attacker)
	if attacker.character == 0 and state.hunted.has(victim.id) and match_.clock() < state.hunt_until:
		state.hunted = {}
		abilities._set_status.rpc(attacker.id, &"tempest", TEMPEST_SECONDS)
		_tell(attacker, "FIRTINA: 45 sn dash +%40, hasar +%35")
	elif attacker.character == 1 and attacker.has_status(&"rage") and state.rage < RAGE_CHAIN.size():
		_prolong_rage.rpc(attacker.id, RAGE_CHAIN[state.rage])
		state.rage += 1
		if state.rage == RAGE_CHAIN.size():
			match_.heal(attacker)
			_tell(attacker, "KATLİAM: öfke 10 sn, can doldu")
		else:
			_tell(attacker, "ÖFKE UZADI: 7,5 sn")
	elif attacker.character == 6 and state.circuit.get(victim.id, 0.0) > match_.clock():
		state.circuit.erase(victim.id)
		attacker.ultimate_charge += roundi(Abilities.ULTIMATE_COST[6] * Abilities.CHARGE_PER_POINT * CIRCUIT_SHARE)
		_tell(attacker, "KISA DEVRE: ultinin yarısı doldu")
	elif attacker.character == ShadKit.CHARACTER and abilities.shad.killed_through_shade(attacker, victim):
		_set_cooldown.rpc(attacker.id, 0, 0.0)
		_set_cooldown.rpc(attacker.id, 1, 0.0)
		_tell(attacker, "GÖLGEDEN ÖLÜM: Q ve C hazır")


func _tell(fighter: Fighter, text: String) -> void:
	fighter.combos_done += 1
	if fighter.brain != null:
		return
	if fighter.id == multiplayer.get_unique_id():
		_show(text)
	else:
		_show.rpc_id(fighter.id, text)


@rpc("authority", "call_remote", "reliable")
func _show(text: String) -> void:
	_feed.announce(text)


## Line above the ability bar with what the local player has collected.
func show_progress(me: Fighter) -> void:
	var text := ""
	if enabled and me != null and me.alive:
		match me.character:
			0:
				if me.has_status(&"hunt") and not me.has_status(&"tempest"):
					text = "AV: %d sn içinde öldür" % ceili(me.statuses[&"hunt"])
				elif me.has_status(&"gale"):
					text = "Güçlü dash hazır"
				if me.has_status(&"tempest"):
					text = "FIRTINA %d sn" % ceili(me.statuses[&"tempest"]) + ("" if text.is_empty() else "  •  " + text)
			1:
				text = "Kaya isabeti %d/%d" % [me.combo_count, ROCKS_FOR_ULTIMATE]
			2:
				if me.hook_charges > 0:
					text = "Kanca yükü: %d" % me.hook_charges
			3:
				text = "Tırpan isabeti %d/%d" % [me.combo_count, SLAMS_FOR_ULTIMATE]
				if me.combo_count > 0:
					text += "  •  menzil +%%%d" % roundi(100.0 * SLAM_REACH * me.combo_count)
			4:
				if me.has_status(&"soul"):
					text = "C ile cesede ışınlan: can ve ulti dolar"
				elif me.has_status(&"shade"):
					text = "Gölge vuruşu: %d sn içinde sağ tık" % ceili(me.statuses[&"shade"])
			5:
				if me.has_status(&"bite"):
					text = "E: +%d can al ve kaç, %d sn" % [BITE_HEAL, ceili(me.statuses[&"bite"])]
				elif me.has_status(&"reveal"):
					text = "Kan kokusu: %d sn" % ceili(me.statuses[&"reveal"])
			6:
				if me.has_status(&"rod"):
					text = "Paratoner: %d sn içinde Yüklü rakibe E" % ceili(me.statuses[&"rod"])
				elif me.has_status(&"conductor"):
					text = "İletken: %d sn içinde yavaşlayanın içinden Q" % ceili(me.statuses[&"conductor"])
			HanzKit.CHARACTER:
				if me.has_status(&"riposte"):
					text = "Karşılık: sonraki isabet %%%d sert, %d sn" % [roundi(100.0 * (HanzKit.RIPOSTE_DAMAGE - 1.0)), ceili(me.statuses[&"riposte"])]
				elif me.has_status(&"guard"):
					text = "Kılıç duvarı: %d sn  •  Q ile bırak" % ceili(me.statuses[&"guard"])
				elif me.has_status(&"edge"):
					text = "E %%%d sert: %d sn" % [roundi(100.0 * (EDGE_DAMAGE - 1.0)), ceili(me.statuses[&"edge"])]
			ShadKit.CHARACTER:
				if me.has_status(&"umbral"):
					text = "Gölge: %d sn  •  Q ışınlan, C ikiniz vurun" % ceili(me.statuses[&"umbral"])
				elif me.has_status(&"chain"):
					text = "İkinci C: %d sn" % ceili(me.statuses[&"chain"])
				elif me.has_status(&"caught_prey"):
					text = "Av işaretli: E ile +%%%d, %d sn" % [roundi(100.0 * (PREY_DAMAGE - 1.0)), ceili(me.statuses[&"caught_prey"])]
	_feed.set_progress(text)

#endregion
