extends Node3D
## The horror mode from menu to result. Every player moves their own body; the host alone runs
## HorrorRules and tells the others what happened.

const PORT := 24557
const TORCH := 26.0
const FIND_PORT := 24558
const VERSION := 14
const MAX_PLAYERS := 8
const QUESTION := "karanlik-muhur?"
## Seals of the test room.
const SEAL_COUNT := 4

## Bits of what a body is doing.
const SPRINT := 1
const CROUCH := 2
const LIGHT := 4

const STRIDE := 11
## Render layer of the own hand and knife.
const HAND_LAYER := 1 << 1
const KNIFE_PAUSE := 0.5
const HUNT_RUNNING := "Av başlamış, bitmesini bekle."
## How long somebody who found their way back cannot be caught.
const BACK_SAFE_SECONDS := 3.0
## Metres between the steps a wolf hears.
const RUN_STRIDE := 2.4
const WALK_STRIDE := 1.9
## The crouch and the held breath before a leap, then the flight.
const POUNCE_GROWL := 0.42
const POUNCE_SECONDS := 0.45
const POUNCE_SPEED := 21.0
const POUNCE_PAUSE := 2.0
## How near a leap has to pass to seize, and how long a missed one leaves the wolf reeling.
const CATCH_REACH := 1.25
## The claw strike: how far it reaches and how soon again.
const CLAW_REACH := 2.2
const CLAW_PAUSE := 1.0
## Seconds of one round of tearing at a pinned prey.
const MAUL_BEAT := 3.0
const MISS_PAUSE := 0.8
## Metres from which the wolf smells somebody running.
const SCENT_REACH := 30.0
## Seconds the own death is seen through the own eyes, and how long the hunt's end waits for one.
const DEATH_SECONDS := 3.0
## Seconds of sprinting a survivor has, and to get all of them back.
const SPRINT_SECONDS := 8.0
const BREATHE_SECONDS := 6.0
const WOLF_RUN := 4.8
const WOLF_SPRINT := 9.2
## [walk, sprint] of each kind of hunter.
const HUNTER_SPEEDS := [[WOLF_RUN, WOLF_SPRINT], [4.4, 7.9], [4.8, 8.8]]
## Eyes above the floor, and how thick the dark is to them.
const HUNTER_EYES := [0.95, 1.72, 1.6]
const HUNTER_FOG := [0.2, 0.022, 0.05]
## What the mist of the higher settings hides, as plain fog; measured with art/preview/horror_sight.tscn.
const MIST_AS_FOG := 0.004
## How long a lost player's place is kept, and how long their game keeps trying.
const REJOIN_SECONDS := 30.0
const SKILL_SECONDS := 2.0
const SKILL_PAUSE := 28.0
## After this long the hunt is at its darkest and the wolf at its fastest.
const DARKEST_SECONDS := 480.0
## The dummy player of a solo hunt.
const BOT := 2

var ui := HorrorUI.new()
var map: HorrorMap
## The map of the next hunt, while it is being built.
var _ground: HorrorMap
var rules: HorrorRules

var _names: Dictionary = {}
var _wolves := 1
var _hosting := false
var _in_hunt := false
var _solo := false

var _camera := Camera3D.new()
var _environment := Environment.new()
## id -> {pos, yaw, flags, state, role, left, revived, creature, torch, shown, step}
var _bodies: Dictionary = {}
var _body: PlayerMotor
var _role := 0
var _yaw := 0.0
var _pitch := 0.0
var _flags := 0
var _light_on := true
var _clock := 0.0
var _phase := 0
var _seals_left := SEAL_COUNT
var _dead_for := -1.0
var _last_death := -10000
var _locked := 0.0
var _cooldown := 0.0
var _claw_wait := 0.0
var _claw_ready: Dictionary = {}
## Strikes under way on the host: wolf -> the moment the claws arrive.
var _claw_due: Dictionary = {}
var _next_hand := 1.0
var _gore := HorrorGore.new()
var powers := HorrorPowers.new(self)
var blood: HorrorBlood
## Which hunter the own body is, and the one every hunter has to be; -1 draws them.
var _kind := 0
var forced_kind := -1
## The view thrown aside by a blow.
var _punch := Vector3.ZERO
var _haunt := HorrorHaunt.new()
## Blows taken so far.
var _hurt := 0
var _last_look := Vector2.ZERO
var _crumb_in := 0.0
var _leap_in := -1.0
var _skill_left := 0.0
var _skill_wait := 0.0
var _using := false
var _watched := 0
var _torch: SpotLight3D
## Shining mist in the torch, in low quality.
var _veil: MeshInstance3D
var _knife: HorrorKnifeHand
var _claws: HorrorWolfArms
var _stride := 0.0
var _eye_dip := 0.0
var _air_time := 0.0
var _stamina := 1.0
var _winded := false
## Where each leaping wolf was a step ago, on the host.
var _swept: Dictionary = {}
## Seconds until a seized friend cries out again.
var _cry_in := 0.0
var _jolt := 0.0
var _heart: AudioStreamPlayer
var _music := HorrorMusic.new()
## Seconds the wolf keeps its voice to itself, and seconds since the own body was seized.
var _vocal_wait := 0.0
var _pinned_for := -1.0
var takedown := HorrorTakedown.new(self)
var _tick := 0
## Ground covered by each body since its last footfall, and where it was.
var _strides: Dictionary = {}

# Host only.
var _pounces: Dictionary = {}
var _holding: Dictionary = {}
var _pounce_ready: Dictionary = {}
var _knife_ready: Dictionary = {}
var _cut_wait: Dictionary = {}
var _bot := HorrorBot.new()
## The computer waits until the wheel has stopped.
var bot_delay := 0.0
var _chosen := PackedInt32Array()
var _howl_wait := 0.0
## Lost players by their key: {id, name, until}.
var _away: Dictionary = {}
var _keys: Dictionary = {}

# Own connection.
var _key := 0
var _address := ""
var _rejoin_left := 0.0
var _retry_in := 0.0

## The test room and its dev panel.
var _test := false
## Everything that a hunt is built from, for as long as this mode is open: read anew for every hunt it would hold up the
## picture for seconds.
var _stock := Stock.new()
## Builds the hunt that the host has begun, until the loading picture stands.
var _due := Callable()
var _dev: HorrorDev
var _cling := Vector3.ZERO
## The wolf's eyes on a surface: the look, the surface it was on a step ago, and the eased tilt of the view.
var _aim := Vector3.FORWARD
var _surface := Vector3.UP
var _tipped := Quaternion.IDENTITY
var _bite_in := 0.0
var _face_light: OmniLight3D
var _breaths: Dictionary = {}

var _find: PacketPeerUDP
var _ask_left := 0.0
var _found: Dictionary = {}


func _ready() -> void:
	add_child(ui)
	var world := WorldEnvironment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color.BLACK
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color(0.45, 0.5, 0.65)
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.014, 0.016, 0.022)
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	world.environment = _environment
	add_child(world)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.near = 0.03
	_camera.fov = 85.0
	add_child(_camera)
	_camera.current = true
	ui.hud.camera = _camera
	Graphics.changed.connect(_follow_quality)
	_follow_quality()
	for part in preparations():
		part.call()
	HorrorSounds.guard(true)
	_heart = _voice(&"heart", -2.0)
	add_child(_music)
	_haunt.game = self
	add_child(_haunt)
	_key = randi()

	ui.host_pressed.connect(_host.bind(false))
	ui.solo_pressed.connect(_host.bind(true))
	ui.join_pressed.connect(_join)
	ui.start_pressed.connect(func(wolves: int) -> void: _cover(start_hunt.bind(wolves)))
	ui.back_pressed.connect(_back)
	ui.lobby_pressed.connect(_return_to_lobby)
	ui.test_pressed.connect(func() -> void:
		HorrorMap.plan = HorrorMap.TEST_PLAN
		_cover(_open_test_room))
	ui.resume_pressed.connect(_pause.bind(false))
	ui.leave_pressed.connect(_drop.bind(""))
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_host_lost)
	multiplayer.peer_connected.connect(func(id: int) -> void:
		print("NET peer %d connected" % id)
		LanDiscovery.be_patient(multiplayer.multiplayer_peer, id))
	multiplayer.peer_disconnected.connect(_on_gone)
	_search()
	# Without a screen nobody waits for a picture.
	if not Passage.hurried:
		_stock.request_all(Passage.WAYS[Passage.HORROR].data)


## Builds a hunt behind the loading picture: its map in parts, so that the bar keeps moving, then all the rest.
func _cover(build: Callable) -> void:
	var works: Array[Callable] = [_lay_ground]
	for i in HorrorMap.PARTS:
		works.append(_build_on)
	works.append(func() -> void:
		build.call()
		# Not used after all.
		_clear_ground())
	Passage.over(Passage.WAYS[Passage.HORROR].title, true, works, _stock)


func _lay_ground() -> void:
	_clear_ground()
	_ground = HorrorMap.new(true)
	add_child(_ground)


func _build_on() -> void:
	if _ground != null:
		_ground.build_part()


func _clear_ground() -> void:
	if _ground != null:
		_ground.queue_free()
		_ground = null


## What would hold up the picture later, in parts. Passage runs them beforehand, and then they have nothing left to do.
static func preparations() -> Array[Callable]:
	return [HorrorSounds.warm_up, func() -> void: HorrorLongArm.new().free(), HorrorBlood.warm_up]


func _exit_tree() -> void:
	_close()
	_stock.clear()
	HorrorSounds.guard(false)
	get_tree().root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	Graphics.display.apply()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The quality setting of the game in this mode. Low goes without the drifting mist and the costly smoothing of edges.
func _follow_quality() -> void:
	var low := Graphics.level == Graphics.LOW
	var screen := get_tree().root
	screen.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if low else Viewport.SCREEN_SPACE_AA_DISABLED
	if low:
		screen.msaa_3d = Viewport.MSAA_DISABLED
	_set_mist()


## Mist and fog of the own eyes. Low must not see farther than high: thicker fog hides what the mist hides there.
func _set_mist() -> void:
	var mist := _role == HorrorRules.Role.SURVIVOR or _kind == HorrorRules.Kind.MIMIC
	var low := Graphics.level == Graphics.LOW
	_environment.fog_density = HUNTER_FOG[_kind] if _role == HorrorRules.Role.WOLF else 0.045
	if mist and low:
		_environment.fog_density += MIST_AS_FOG
	_environment.volumetric_fog_enabled = mist and not low


#region Menu and lobby

func _host(player_name: String, solo: bool) -> void:
	_rejoin_left = 0.0
	_solo = solo
	if solo:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	else:
		var peer := ENetMultiplayerPeer.new()
		if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
			ui.show_menu("Oyun kurulamadı: %d portu kullanımda." % PORT)
			return
		multiplayer.multiplayer_peer = peer
	_hosting = true
	_names = {1: player_name}
	_wolves = 0 if solo else 1
	_stop_search()
	if not solo:
		_find = PacketPeerUDP.new()
		if _find.bind(FIND_PORT) != OK:
			_find = null
	_show_lobby()


func _join(_player_name: String, address: String) -> void:
	_address = address
	_rejoin_left = 0.0
	_connect()


func _connect() -> void:
	var peer := ENetMultiplayerPeer.new()
	if _address.is_empty() or peer.create_client(_address, PORT) != OK:
		ui.show_menu("Adres geçersiz.")
		return
	_stop_search()
	multiplayer.multiplayer_peer = peer
	ui.show_menu("Bağlanılıyor..." if _rejoin_left <= 0.0 else "Bağlantı koptu, geri giriliyor...")


func _on_connected() -> void:
	print("NET connected to ", _address)
	LanDiscovery.be_patient(multiplayer.multiplayer_peer, 1)
	# A rejoin only counts as done when the host lets us back in.
	_hello.rpc_id(1, VERSION, ui.player_name(), _key)


func _on_failed() -> void:
	print("NET connection failed")
	if _rejoin_left > 0.0:
		_close()
		_retry_in = 2.0
	else:
		_drop("Bağlanılamadı.")


## The line dropped: keep knocking for a while before giving up.
func _on_host_lost() -> void:
	print("NET lost the host")
	_close()
	_end_hunt()
	_rejoin_left = REJOIN_SECONDS
	_retry_in = 1.0
	ui.show_menu("Bağlantı koptu, geri giriliyor...")


@rpc("any_peer", "reliable")
func _hello(version: int, player_name: String, key: int) -> void:
	if not _hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if version == VERSION:
		_replace_stale(key, id)
	if version != VERSION:
		_refuse.rpc_id(id, "Oyun sürümleri farklı.")
	elif _in_hunt and _away.has(key):
		_take_back(key, id)
	elif _in_hunt:
		_refuse.rpc_id(id, HUNT_RUNNING)
	else:
		var clean := Match.clean_name(player_name)
		_names[id] = clean if not clean.is_empty() else "Oyuncu"
		_keys[id] = key
		_show_lobby()


## The same player knocking again means their old line is dead, though it has not timed out yet.
func _replace_stale(key: int, id: int) -> void:
	for old: int in _keys.keys():
		if old != id and _keys[old] == key and _names.has(old):
			print("NET %d replaces the silent %d" % [id, old])
			if old in multiplayer.get_peers():
				multiplayer.multiplayer_peer.disconnect_peer(old, true)
			_on_gone(old)
			_keys.erase(old)


## Gives a lost player their body back, mid-hunt.
func _take_back(key: int, id: int) -> void:
	var lost: Dictionary = _away[key]
	_away.erase(key)
	var old: int = lost.id
	print("NET %s is back as %d" % [lost.name, id])
	rules.rename(old, id)
	_names[id] = lost.name
	_keys[id] = key
	# A few seconds to find their feet, not the whole time they were allowed to be away.
	rules.players[id].safe_until = rules.clock + BACK_SAFE_SECONDS
	powers.rename(old, id)
	_renamed.rpc(old, id)
	var chains := PackedInt32Array()
	for seal in rules.seals:
		chains.append(seal.chains)
	_resume.rpc_id(id, rules.players[id].role, _chosen, _bodies[id].pos, chains, rules.phase,
			rules.players[id].kind)


@rpc("authority", "call_local", "reliable")
func _renamed(old: int, id: int) -> void:
	if not _bodies.has(old):
		return
	_bodies[id] = _bodies[old]
	_bodies.erase(old)
	for entry: Dictionary in _bodies.values():
		if entry.with == old:
			entry.with = id
	takedown.rename(old, id)
	if ui.hud.helps.has(old):
		ui.hud.helps[id] = ui.hud.helps[old]
		ui.hud.helps.erase(old)


@rpc("authority", "reliable")
func _resume(role: int, chosen: PackedInt32Array, spot: Vector3, chains: PackedInt32Array, phase: int, kind: int) -> void:
	_rejoin_left = 0.0
	_arrive(_build_running_hunt.bind(role, chosen, spot, chains, phase, kind))


func _build_running_hunt(role: int, chosen: PackedInt32Array, spot: Vector3, chains: PackedInt32Array, phase: int, kind: int) -> void:
	_build_hunt(role, chosen, spot, kind)
	_locked = 0.0
	ui.hud.skip_wheel()
	for i in chains.size():
		map.show_chains(i, chains[i])
	if phase == HorrorRules.Phase.OPEN:
		map.open_gate()


@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	if _rejoin_left > 0.0 and reason == HUNT_RUNNING:
		# The host may not have noticed the old line yet: knock again.
		_close.call_deferred()
		_retry_in = 2.0
	else:
		_drop.call_deferred(reason)


func _show_lobby() -> void:
	if not _hosting:
		return
	_wolves = clampi(_wolves, 0 if _names.size() == 1 else 1, maxi(_names.size() - 1, 1))
	_lobby.rpc(_names.values(), _wolves)


@rpc("authority", "call_local", "reliable")
func _lobby(names: Array, wolves: int) -> void:
	_rejoin_left = 0.0
	var addresses := LanDiscovery.own_addresses()
	_end_hunt()
	ui.show_lobby(names, _hosting, wolves, "?" if addresses.is_empty() else addresses[0])


func _return_to_lobby() -> void:
	_in_hunt = false
	_show_lobby()


func _on_gone(id: int) -> void:
	if not _hosting:
		return
	print("NET peer %d gone" % id)
	if _in_hunt and rules.players.has(id):
		# Their place is kept for a while: they may only have lost the line.
		_away[_keys.get(id, id)] = {"id": id, "name": _names.get(id, "?"), "until": rules.clock + REJOIN_SECONDS}
		rules.players[id].safe_until = rules.clock + REJOIN_SECONDS
		_holding.erase(id)
		_names.erase(id)
		# What a hunter had begun ends with the line.
		rules.let_go(id)
		powers.drop(id)
		_pounces.erase(id)
		_claw_due.erase(id)
	else:
		_names.erase(id)
		# Whoever reads the result keeps reading it.
		if not _in_hunt and not ui.showing_result():
			_show_lobby()


@rpc("authority", "call_local", "reliable")
func _forget(id: int) -> void:
	if _bodies.has(id):
		_free_body(_bodies[id])
		_bodies.erase(id)


func _drop(reason: String) -> void:
	_rejoin_left = 0.0
	_test = false
	HorrorMap.plan = HorrorMap.HUNT_PLAN
	_close()
	_end_hunt()
	ui.show_menu(reason)
	_search()


func _back() -> void:
	if _hosting or multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		_drop("")
		return
	_close()
	Passage.to(Passage.ARENA)


func _close() -> void:
	_stop_search()
	_hosting = false
	_names = {}
	_away = {}
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

#endregion

#region Test room

func _open_test_room() -> void:
	_test = true
	HorrorMap.plan = HorrorMap.TEST_PLAN
	_host(ui.player_name(), true)
	start_hunt(0)


## The test room starts over by itself, but after a death it waits: there is something to look at.
func _restart_test_later() -> void:
	var hunt := rules
	var died := rules.players.values().any(func(p: Dictionary) -> bool: return p.state == HorrorRules.State.DEAD)
	var wolves := 0 if _role == HorrorRules.Role.SURVIVOR else 1
	get_tree().create_timer(9.0 if died else 0.05).timeout.connect(func() -> void:
		if _test and rules == hunt:
			_cover(_restart_test.bind(wolves)))


func _restart_test(wolves: int) -> void:
	_end_hunt()
	start_hunt(wolves)


func _on_dev(what: String) -> void:
	if what.begins_with("sound:"):
		_voice(StringName(what.trim_prefix("sound:")), -4.0, true).play()
		return
	if not _in_hunt:
		return
	var me := 1
	match what:
		"survivor":
			_cover.call_deferred(_restart_test.bind(0))
		"wolf", "witch", "mimic":
			forced_kind = ["wolf", "witch", "mimic"].find(what)
			_cover.call_deferred(_restart_test.bind(1))
		"bot_wolf", "bot_witch", "bot_mimic":
			forced_kind = ["bot_wolf", "bot_witch", "bot_mimic"].find(what)
			_cover.call_deferred(_restart_test.bind(0))
		"bot_reach", "bot_sink":
			if rules.is_wolf(BOT) and rules.kind_of(BOT) == HorrorRules.Kind.WITCH:
				powers._ready_at.clear()
				if powers._still.has(me):
					powers._still[me].seconds = HorrorPowers.STILL_SECONDS
				if what == "bot_reach":
					_on_dev("bot_here")
				powers.act(BOT, what.trim_prefix("bot_"))
		"freeze":
			_bot.frozen = _dev.is_on("freeze")
		"passive":
			_bot.passive = _dev.is_on("passive")
		"slow":
			Engine.time_scale = 0.3 if _dev.is_on("slow") else 1.0
		"heal":
			var mine: Dictionary = rules.players[me]
			if mine.role == HorrorRules.Role.SURVIVOR:
				if mine.hunter != 0:
					rules.players[mine.hunter].prey = 0
				mine.merge({"state": HorrorRules.State.UP, "hunter": 0, "hits": 0}, true)
				_hurt = 0
		"break":
			for i in rules.seals.size():
				rules.seals[i].chains = 0
				map.show_chains(i, 0)
				map.burst(i, true)
			rules.phase = HorrorRules.Phase.SIREN
			rules._siren_left = HorrorRules.SIREN_SECONDS
			_event("siren", [])
		"gate":
			rules.phase = HorrorRules.Phase.OPEN
			map.open_gate()
		"bot_here", "pin_me":
			if not _bodies.has(BOT):
				return
			var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
			var from := _body.global_position + Vector3.UP * 0.9
			var query := PhysicsRayQueryParameters3D.create(from, from + ahead * 5.5, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			var far: float = 5.0 if hit.is_empty() else maxf(from.distance_to(hit.position) - 0.8, 1.0)
			var spot := _body.global_position + ahead * far
			_bot.place(Vector3(spot.x, 0.0, spot.z))
			_bodies[BOT].pos = _bot.at
			_bodies[BOT].shown = _bot.at
			_bodies[BOT].yaw = atan2(ahead.x, ahead.z)
			if what == "pin_me" and rules.is_wolf(BOT) and rules.state_of(me) == HorrorRules.State.UP:
				rules.players[me].safe_until = 0.0
				rules.players[BOT].stunned_until = 0.0
				bot_delay = 0.0
				_bot._aim = -ahead
				_bot.prey = 0
				match rules.kind_of(BOT):
					HorrorRules.Kind.WOLF:
						_leap(BOT)
					HorrorRules.Kind.WITCH:
						powers._ready_at.clear()
						powers.act(BOT, "reach")
					HorrorRules.Kind.MIMIC:
						_bot.place(_body.global_position + ahead * minf(far, 1.3))
						_bot.disguise()
						_bodies[BOT].pos = _bot.at
						_bodies[BOT].flags = HorrorPowers.MASKED | LIGHT
						powers._ready_at.clear()
						powers.act(BOT, "embrace")
		"bigmap":
			HorrorMap.plan = HorrorMap.HUNT_PLAN if _dev.is_on("bigmap") else HorrorMap.TEST_PLAN
			_cover.call_deferred(_restart_test.bind(0 if _role == HorrorRules.Role.SURVIVOR else 1))
		"bot_climb":
			_bot.climb()


## Keeps the switches of the panel true every step.
func _apply_dev() -> void:
	if _dev.is_on("god") and rules.players.has(1):
		rules.players[1].safe_until = rules.clock + 1.0
	if _dev.is_on("endless"):
		_cooldown = minf(_cooldown, 0.3)
		_skill_wait = 0.0
		powers.reach_wait = minf(powers.reach_wait, 1.0)
		powers.sink_wait = minf(powers.sink_wait, 1.0)
		powers.embrace_wait = minf(powers.embrace_wait, 1.0)
		powers._ready_at.clear()
		_pounce_ready.erase(1)


func _show_dev(me: int) -> void:
	var bright := _dev.is_on("bright")
	_set_mist()
	if bright:
		_environment.volumetric_fog_enabled = false
		_environment.fog_enabled = false
		_environment.ambient_light_energy = 1.6
	ui.hud.marks.clear()
	if _dev.is_on("xray"):
		for id: int in _bodies:
			if id != me:
				var entry: Dictionary = _bodies[id]
				var wolf: bool = entry.role == HorrorRules.Role.WOLF
				ui.hud.marks.append({"at": entry.shown + Vector3.UP, "color": Color(1, 0.3, 0.2) if wolf else Color(0.3, 1, 0.4),
						"text": "%s %.0f m" % [HorrorUI.ROLE_NAMES[HorrorUI.face(entry.role, entry.kind)], _body.global_position.distance_to(entry.shown)]})
		for i in map.seals.size():
			ui.hud.marks.append({"at": _seal_at(i) + Vector3.UP * 1.2, "color": Color(1, 0.8, 0.2), "text": "mühür"})
		ui.hud.marks.append({"at": HorrorMap.places("G")[0] + Vector3.UP, "color": Color(0.5, 0.7, 1), "text": "kapı"})
	var bot := "yok"
	if _bodies.has(BOT):
		bot = "%s, %.1f m, %s" % [HorrorUI.ROLE_NAMES[HorrorUI.face(_bodies[BOT].role, _bodies[BOT].kind)], _flat_gap(BOT, me), _bot.mood]
	_dev.info.text = "FPS %d  •  konum %.1f %.1f %.1f  •  tutunma %s\nBot: %s\nSes: %d oynuyor" % [
			Engine.get_frames_per_second(), _body.global_position.x, _body.global_position.y, _body.global_position.z,
			"yok" if _cling == Vector3.ZERO else ("tavan" if _cling == Vector3.DOWN else "duvar"), bot,
			get_children().filter(func(child: Node) -> bool: return child is AudioStreamPlayer3D).size()]

#endregion

#region Finding games

func _search() -> void:
	_stop_search()
	_find = PacketPeerUDP.new()
	if _find.bind(0) != OK:
		_find = null
		return
	_find.set_broadcast_enabled(true)


func _stop_search() -> void:
	if _find != null:
		_find.close()
	_find = null
	_found.clear()
	ui.set_games([])


func _look_around(delta: float) -> void:
	if _find == null:
		return
	if _hosting:
		while _find.get_available_packet_count() > 0:
			if _find.get_packet().get_string_from_utf8() == QUESTION and not _in_hunt:
				_find.set_dest_address(_find.get_packet_ip(), _find.get_packet_port())
				_find.put_packet(JSON.stringify({"game": QUESTION, "name": _names.get(1, "?"),
						"players": _names.size()}).to_utf8_buffer())
		return
	_ask_left -= delta
	if _ask_left <= 0.0:
		_ask_left = 1.0
		var targets := ["255.255.255.255", "127.0.0.1"]
		for address in LanDiscovery.own_addresses():
			targets.append(address.get_basename() + ".255")
		for target: String in targets:
			_find.set_dest_address(target, FIND_PORT)
			_find.put_packet(QUESTION.to_utf8_buffer())
	var fresh := false
	while _find.get_available_packet_count() > 0:
		var info: Variant = JSON.parse_string(_find.get_packet().get_string_from_utf8())
		var address := _find.get_packet_ip()
		if info is Dictionary and info.get("game") == QUESTION and info.get("name") is String and _found.size() < 8:
			fresh = fresh or not _found.has(address)
			_found[address] = {"name": Match.clean_name(info.name), "players": int(info.get("players", 1)), "address": address}
	if fresh:
		ui.set_games(_found.values())

#endregion

#region The hunt begins and ends

## Host: draws the roles and the seals.
func start_hunt(wolves: int) -> void:
	if not _hosting or _in_hunt:
		return
	_wolves = wolves
	_away.clear()
	var random := RandomNumberGenerator.new()
	random.randomize()
	var roles := HorrorRules.draw_roles(_names.keys(), wolves, random)
	# Alone as a survivor: a wandering wolf keeps company.
	if _solo and roles[1] == HorrorRules.Role.SURVIVOR:
		roles[BOT] = HorrorRules.Role.WOLF
	# Alone as the wolf: somebody to jump at.
	elif _solo:
		roles[BOT] = HorrorRules.Role.SURVIVOR
	var only := forced_kind
	if not _test and only < 0 and ui.monster() >= 0:
		only = ui.monster()
	if _test and only < 0:
		only = HorrorRules.Kind.WOLF
	var kinds := HorrorRules.draw_kinds(roles, random, only)
	var seal_count := SEAL_COUNT
	if not _test:
		seal_count = ui.seals() if ui.seals() > 0 else HorrorRules.seals_for(roles.values().count(HorrorRules.Role.SURVIVOR))
	rules = HorrorRules.new(roles, seal_count, kinds)
	rules.lone = _solo and not _test
	for id: int in roles:
		# The wheel is still turning.
		rules.players[id].safe_until = 1.0 if _test else HorrorUI.SPIN_SECONDS + 4.0
	bot_delay = 2.0 if _test else HorrorUI.SPIN_SECONDS + 5.0
	var chosen := HorrorMap.draw_seals(seal_count, random)
	_chosen = chosen
	_in_hunt = true
	_pounces.clear()
	_swept.clear()
	_holding.clear()
	_pounce_ready.clear()
	_knife_ready.clear()
	_claw_ready.clear()
	_claw_due.clear()
	_hurt = 0
	_claw_wait = 0.0
	_cut_wait.clear()
	_howl_wait = 30.0
	var starts := HorrorMap.places("P")
	var wolf_start := HorrorMap.places("W")[0]
	var given := [0, 0]
	for id: int in roles:
		var role: int = roles[id]
		var spot: Vector3 = wolf_start if role == HorrorRules.Role.WOLF else starts[given[0] % starts.size()]
		# Several on one spot must not stick into each other.
		spot += Vector3((given[role] % 3 - 1) * 0.8, 0.05, (given[role] / 3) * 0.8)
		given[role] += 1
		if id == 1:
			_build_hunt(role, chosen, spot, kinds.get(id, 0))
		elif not _solo:
			_begin.rpc_id(id, role, chosen, spot, kinds.get(id, 0))
	for id: int in roles:
		if not _bodies.has(id):
			var start: Vector3 = starts[1 % starts.size()] + Vector3(1.2, 0, 0) if roles[id] == HorrorRules.Role.SURVIVOR else wolf_start
			_add_body(id, roles[id], start, kinds.get(id, 0))
	if _bodies.has(BOT):
		_bot.place(_bodies[BOT].pos)


@rpc("authority", "reliable")
func _begin(role: int, chosen: PackedInt32Array, spot: Vector3, kind := 0) -> void:
	_arrive(_build_hunt.bind(role, chosen, spot, kind))


## The host has begun a hunt: it is built behind the loading picture, unless the host calls it off before that.
func _arrive(build: Callable) -> void:
	_end_hunt()
	_due = build
	_cover(_build_due)


func _build_due() -> void:
	var build := _due
	_due = Callable()
	if build.is_valid():
		build.call()


func _build_hunt(role: int, chosen: PackedInt32Array, spot: Vector3, kind := 0) -> void:
	_end_hunt()
	_in_hunt = true
	_role = role
	_kind = kind
	_punch = Vector3.ZERO
	powers.clear()
	_clock = 0.0
	_phase = 0
	_seals_left = chosen.size()
	_flags = 0
	_light_on = true
	_cooldown = 0.0
	_skill_wait = 0.0
	_skill_left = 0.0
	_leap_in = -1.0
	_using = false
	_watched = 0
	_locked = 0.0 if _test else HorrorUI.SPIN_SECONDS
	_cling = Vector3.ZERO
	_surface = Vector3.UP
	_tipped = Quaternion.IDENTITY
	if _ground != null and _ground.drawn == HorrorMap.plan:
		map = _ground
		map.finish()
		_ground = null
	else:
		map = HorrorMap.new()
		add_child(map)
	map.place_seals(chosen)
	if role == HorrorRules.Role.SURVIVOR:
		map.hum()
	blood = HorrorBlood.new()
	map.add_child(blood)
	_body = PlayerMotor.new()
	_body.stats = CharacterStats.new()
	_body.stats.max_wall_jumps = 1
	_body.stats.wall_boost = 0.0
	_body.stats.wall_lift = 0.0
	_body.collision_layer = 0
	# Furniture stops people; the wolf goes over it.
	_body.collision_mask = 1 if role == HorrorRules.Role.WOLF else 1 | HorrorMap.PROP_LAYER
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	var tall := HorrorWolfMove.HEIGHT if role == HorrorRules.Role.WOLF else 1.7
	capsule.radius = HorrorWolfMove.RADIUS
	capsule.height = tall
	shape.shape = capsule
	shape.position.y = tall / 2
	_body.add_child(shape)
	add_child(_body)
	_body.teleport(spot)
	_yaw = atan2(spot.x, spot.z) if role == HorrorRules.Role.SURVIVOR else 0.0
	_pitch = 0.0
	_add_body(multiplayer.get_unique_id(), role, spot, kind)
	var hunter := role == HorrorRules.Role.WOLF
	if not hunter or kind == HorrorRules.Kind.MIMIC:
		_torch = SpotLight3D.new()
		_torch.spot_range = 19.0
		_torch.spot_angle = 29.0
		_torch.spot_angle_attenuation = 0.9
		_torch.spot_attenuation = 0.7
		_torch.light_energy = TORCH
		_torch.light_volumetric_fog_energy = 0.7
		_torch.light_projector = _lens()
		_torch.light_color = Color(1.0, 0.93, 0.8)
		_torch.shadow_enabled = true
		# The hand is too close to the torch to be lit by it: it has a faint light of its own.
		_torch.light_cull_mask = ~HAND_LAYER
		var glow := OmniLight3D.new()
		glow.light_cull_mask = HAND_LAYER
		glow.omni_range = 1.5
		glow.light_energy = 0.35
		glow.light_color = Color(1.0, 0.9, 0.75)
		glow.position = Vector3(-0.15, 0.25, -0.1)
		_camera.add_child(glow)
		_camera.add_child(_torch)
		_torch.position = Vector3(0.2, -0.2, 0.0)
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE * 0.13
		_veil = MeshInstance3D.new()
		_veil.mesh = sheet
		_veil.material_override = ShaderMaterial.new()
		(_veil.material_override as ShaderMaterial).shader = preload("res://horror/veil.gdshader")
		_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_veil.position = Vector3(0.0, 0.0, -0.1)
		_camera.add_child(_veil)
		_knife = HorrorKnifeHand.new()
		_camera.add_child(_knife)
	takedown.prepare(role, kind)
	if hunter:
		_claws = HorrorWolfArms.new(kind)
		_camera.add_child(_claws)
		_claws.learn(takedown.own_wolf())
		# What little the wolf sees: a dull red around its own nose. The witch sees far and cold.
		var sense := OmniLight3D.new()
		sense.omni_range = [5.0, 11.0, 5.0][kind]
		sense.light_energy = [0.8, 0.55, 0.5][kind]
		sense.light_color = [Color(0.8, 0.35, 0.3), Color(0.55, 0.65, 0.95), Color(0.9, 0.5, 0.45)][kind]
		sense.name = "Sense"
		_camera.add_child(sense)
	_set_mist()
	_environment.volumetric_fog_density = 0.022
	_environment.volumetric_fog_albedo = Color(0.55, 0.6, 0.65)
	_environment.volumetric_fog_length = 24.0
	ui.hud.clear()
	ui.hud.role = role
	ui.hud.spin(HorrorUI.face(role, kind))
	ui.show_game()
	if _test:
		ui.hud.skip_wheel()
		if _dev == null:
			_dev = HorrorDev.new()
			add_child(_dev)
			_dev.action.connect(_on_dev)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The haze in the beam of a torch, for those who carry one.
func _end_hunt() -> void:
	_in_hunt = false
	_due = Callable()
	get_tree().paused = false
	powers.clear()
	takedown.clear()
	blood = null
	_strides.clear()
	if map != null:
		map.queue_free()
		map = null
	if _body != null:
		_body.queue_free()
		_body = null
	for id: int in _bodies:
		_free_body(_bodies[id])
	_bodies.clear()
	for child in _camera.get_children():
		child.queue_free()
	_face_light = null
	_breaths.clear()
	Engine.time_scale = 1.0
	if _dev != null and not _test:
		_dev.queue_free()
		_dev = null
	_torch = null
	_knife = null
	_claws = null
	_stamina = 1.0
	_winded = false
	ui.hud.stamina = 1.0
	ui.hud.helps.clear()
	_dead_for = -1.0
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	_heart.stop()
	_music.stop()
	_pinned_for = -1.0
	_vocal_wait = 0.0
	ui.hud.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _add_body(id: int, role: int, at: Vector3, kind := 0) -> void:
	if _bodies.has(id):
		return
	var entry := {"pos": at, "shown": at, "yaw": 0.0, "flags": 0, "state": 0, "role": role, "left": 0.0,
			"revived": 0.0, "creature": null, "torch": null, "step": 0.0, "kind": kind, "with": 0}
	if id != multiplayer.get_unique_id():
		var creature := HorrorCreature.new(role == HorrorRules.Role.WOLF, kind)
		add_child(creature)
		creature.global_position = at
		entry.creature = creature
		if role == HorrorRules.Role.WOLF and kind == HorrorRules.Kind.MIMIC:
			# Two bodies, one of them seen: it begins as one of the hunted.
			entry.true_form = creature
			creature.visible = false
			creature = HorrorCreature.new(false)
			add_child(creature)
			creature.global_position = at
			entry.mask = creature
			entry.worn = true
			entry.flags = HorrorPowers.MASKED
			entry.creature = creature
		if role == HorrorRules.Role.SURVIVOR or entry.has("mask"):
			var torch := SpotLight3D.new()
			torch.spot_range = 9.0
			torch.spot_angle = 24.0
			torch.light_energy = 2.0
			torch.light_color = Color(1.0, 0.93, 0.8)
			torch.position = Vector3(-0.2, 1.2, -0.55)
			torch.shadow_enabled = true
			torch.distance_fade_enabled = true
			torch.distance_fade_begin = 26.0
			torch.distance_fade_shadow = 14.0
			creature.carry(torch)
			entry.torch = torch
		elif kind == HorrorRules.Kind.WOLF:
			var breath := AudioStreamPlayer3D.new()
			breath.stream = HorrorSounds.get_sound(&"breath")
			breath.max_distance = 7.0
			breath.unit_size = 2.0
			breath.volume_db = -8.0
			breath.position.y = 0.8
			creature.add_child(breath)
			breath.play()
	_bodies[id] = entry


func _free_body(entry: Dictionary) -> void:
	for body: String in ["creature", "true_form", "mask"]:
		if entry.get(body) != null and not entry[body].is_queued_for_deletion():
			entry[body].queue_free()

#endregion

#region Own body

func _unhandled_input(event: InputEvent) -> void:
	if not _in_hunt or _body == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1 and _dev != null:
		_dev.toggle()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _dev.is_open() else Input.MOUSE_MODE_CAPTURED
		return
	if event.is_action_pressed("ui_cancel"):
		_pause(not ui.paused())
		return
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if not ui.paused() and (_dev == null or not _dev.is_open()):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click()
		elif event.button_index == MOUSE_BUTTON_RIGHT and _is_beast():
			_pounce()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_embrace()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and _my_state() != HorrorRules.State.PINNED:
		var turn: Vector2 = event.screen_relative * LocalPlayer.TURN_PER_PIXEL
		if _cling != Vector3.ZERO:
			_turn_on_surface(turn)
		else:
			_yaw = wrapf(_yaw - turn.x, -PI, PI)
			_pitch = clampf(_pitch - turn.y, -1.45, 1.45)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F and _torch != null:
			_light_on = not _light_on
			_voice(&"click", -8.0, true).play()
		elif event.physical_keycode == KEY_Q and _role == HorrorRules.Role.SURVIVOR and _skill_wait <= 0.0 \
				and _my_state() == HorrorRules.State.UP and not ui.hud.spinning():
			_skill_left = SKILL_SECONDS
			_skill_wait = SKILL_PAUSE
			_voice(&"gasp", -4.0, true).play()
		elif event.physical_keycode in [KEY_E, KEY_Q] and _role == HorrorRules.Role.WOLF:
			if _may_act():
				powers.press(event.physical_keycode)
		elif event.physical_keycode == KEY_SPACE and _is_beast() and _locked <= 0.0:
			# Onto the wall in reach, or off it again.
			if _cling != Vector3.ZERO:
				_cling = Vector3.ZERO
				# Letting go keeps the look; only the view levels out.
				_surface = Vector3.UP
				_set_look(_aim)
			else:
				_cling = HorrorWolfMove.find_wall(_body, _yaw)
				if _cling != Vector3.ZERO:
					_body.global_position.y += 0.5


## Whether the own hunter is free to use what only its kind can do.
func _may_act() -> bool:
	var mine: Dictionary = _bodies.get(multiplayer.get_unique_id(), {})
	return _my_state() == HorrorRules.State.UP and _locked <= 0.0 and not ui.hud.spinning() and mine.get("left", 0.0) <= 0.0 \
			and _leap_in < 0.0 and not _body.is_forced() and not powers.rooted() and not takedown.mine()


## Only while it still looks like one of them.
func _embrace() -> void:
	if powers.masked() and _may_act():
		powers.embrace()


func _pause(open: bool) -> void:
	if not _in_hunt:
		return
	ui.show_pause(open, HorrorUI.face(_role, _kind))
	# Alone the hunt really waits.
	get_tree().paused = open and _solo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _click() -> void:
	var state := _my_state()
	if state == HorrorRules.State.DEAD or state == HorrorRules.State.ESCAPED:
		_watched += 1
		return
	if state != HorrorRules.State.UP or ui.hud.spinning():
		return
	if _role == HorrorRules.Role.WOLF:
		if _claw_wait > 0.0 or _leap_in >= 0.0 or _body.is_forced() or powers.rooted() or takedown.mine():
			return
		if powers.masked():
			if not _prey_at_hand():
				# With nobody in reach it only plays its part.
				if _cooldown <= 0.0:
					_cooldown = KNIFE_PAUSE
					_swing()
					_act.rpc_id(1, "fake", 0)
				return
			powers.bare()
		_claw_wait = CLAW_PAUSE
		_next_hand = -_next_hand
		if _claws != null:
			_claws.swipe(_next_hand)
		_play_at("swing", _body.global_position, 8.0, 4.0)
		_act.rpc_id(1, "claw", 0)
	elif _cooldown <= 0.0:
		_cooldown = KNIFE_PAUSE
		_swing()
		_act.rpc_id(1, "knife", 0)


## Only the wolf climbs and leaps.
func _is_beast() -> bool:
	return _role == HorrorRules.Role.WOLF and _kind == HorrorRules.Kind.WOLF


## Somebody the claws would meet.
func _prey_at_hand() -> bool:
	var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		var way: Vector3 = entry.pos - _body.global_position
		if entry.role == HorrorRules.Role.SURVIVOR and entry.state == HorrorRules.State.UP and way.length() < CLAW_REACH + 0.5 \
				and way.normalized().dot(ahead) > 0.3:
			return true
	return false


func _pounce() -> void:
	if _cooldown > 0.0 or not _may_act():
		return
	_cooldown = POUNCE_PAUSE
	_leap_in = POUNCE_GROWL
	_act.rpc_id(1, "pounce", 0)


func _my_state() -> int:
	var mine: Dictionary = _bodies.get(multiplayer.get_unique_id(), {})
	return mine.get("state", HorrorRules.State.UP)


func _physics_process(delta: float) -> void:
	if not _in_hunt:
		return
	_tick += 1
	if _body != null:
		_move(delta)
	if _hosting:
		_run_rules(delta)
		if _in_hunt and _tick % 2 == 0 and not _solo:
			_send_snapshot()
	elif _tick % 2 == 0 and _body != null:
		_report.rpc_id(1, _body.global_position, _yaw, _flags)


func _move(delta: float) -> void:
	_locked = maxf(_locked - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_claw_wait = maxf(_claw_wait - delta, 0.0)
	_skill_wait = maxf(_skill_wait - delta, 0.0)
	_skill_left = maxf(_skill_left - delta, 0.0)
	powers.tick(delta)
	var mine: Dictionary = _bodies.get(multiplayer.get_unique_id(), {})
	var state := _my_state()
	var free := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _locked <= 0.0 and _phase != HorrorRules.Phase.OVER
	var command := PlayerCommand.new()
	command.yaw = _yaw
	command.pitch = _pitch
	if free:
		command.move = Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
				int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S))).limit_length(1.0)
		command.sprint = Input.is_physical_key_pressed(KEY_SHIFT)
	var crouch := free and _role == HorrorRules.Role.SURVIVOR and Input.is_physical_key_pressed(KEY_CTRL)
	var stats := _body.stats
	if _role == HorrorRules.Role.WOLF:
		var hunger := 1.0 + 0.15 * minf(_clock / DARKEST_SECONDS, 1.0)
		stats.run_speed = HUNTER_SPEEDS[_kind][0] * hunger
		stats.sprint_speed = HUNTER_SPEEDS[_kind][1] * hunger
		if powers.masked():
			# No faster than those it walks among.
			stats.run_speed = 3.2
			stats.sprint_speed = 7.0
	else:
		stats.run_speed = 3.2
		stats.sprint_speed = 7.0
		if crouch:
			stats.run_speed = 1.5
			command.sprint = false
		# Breath: it runs out only on a long sprint, and is soon back.
		if command.sprint and command.move.y > 0.0 and not _winded and _skill_left <= 0.0:
			_stamina = maxf(_stamina - delta / SPRINT_SECONDS, 0.0)
			_winded = _stamina <= 0.0
		else:
			_stamina = minf(_stamina + delta / BREATHE_SECONDS, 1.0)
			_winded = _winded and _stamina < 0.3
		if _winded:
			command.sprint = false
		ui.hud.stamina = _stamina
		if _skill_left > 0.0:
			stats.run_speed *= 1.35
			stats.sprint_speed *= 1.35
	if state == HorrorRules.State.DOWNED:
		stats.run_speed = 0.8
		command.sprint = false
	# The wolf stands over its prey, or reels from a knife.
	var held: bool = state == HorrorRules.State.PINNED or mine.get("left", 0.0) > 0.0 and _role == HorrorRules.Role.WOLF
	if held or state == HorrorRules.State.DEAD or state == HorrorRules.State.ESCAPED:
		command.move = Vector2.ZERO
		_body.velocity = Vector3.ZERO
		_body.stop_forced()
	if held and _role == HorrorRules.Role.WOLF:
		_eye_on_prey(delta)
		# Seized from a wall or the ceiling: down to the prey.
		if state == HorrorRules.State.UP and _body.global_position.y > 0.06 and _cling == Vector3.ZERO:
			_body.global_position.y = move_toward(_body.global_position.y, 0.05, 9.0 * delta)
	if powers.rooted():
		command.move = Vector2.ZERO
	if _leap_in >= 0.0:
		# Rooted while it gathers.
		command.move = Vector2.ZERO
		_leap_in -= delta
		if _leap_in < 0.0 and not held:
			_launch()
	var flying := _dev != null and _dev.is_on("fly")
	if flying:
		var up := int(Input.is_physical_key_pressed(KEY_SPACE)) - int(Input.is_physical_key_pressed(KEY_CTRL))
		var way := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3(command.move.x, 0, -command.move.y)
		_body.global_position += (way + Vector3.UP * up) * (14.0 if command.sprint else 6.0) * delta
		_body.velocity = Vector3.ZERO
		crouch = false
		_cling = Vector3.ZERO
	elif state == HorrorRules.State.UP and powers.drag(_body):
		_leap_in = -1.0
	elif _cling != Vector3.ZERO and not held and state == HorrorRules.State.UP:
		_body.velocity = Vector3.ZERO
		_body.rotation.y = _yaw
		_cling = HorrorWolfMove.step(_body, _cling, command.move, _look_dir(),
				stats.sprint_speed if command.sprint else stats.run_speed, delta)
	else:
		_cling = Vector3.ZERO
		_body.simulate(command, delta)
		# Walking into a wall carries the wolf up it.
		if _is_beast() and command.move.y > 0.0 and _body.is_on_wall() \
				and not _body.is_forced() and (Basis(Vector3.UP, _yaw) * Vector3.FORWARD).dot(-_body.get_wall_normal()) > 0.6:
			_cling = HorrorWolfMove.find_wall(_body, _yaw, 0.8)
			if _cling != Vector3.ZERO:
				_body.global_position.y += 0.35
	# A leap that meets a wall takes hold of it.
	if _is_beast() and _cling == Vector3.ZERO and _body.is_forced() and _body.is_on_wall() \
			and _body.global_position.y > 0.15:
		var grip := HorrorWolfMove.find_wall(_body, _yaw, 0.8)
		if grip != Vector3.ZERO:
			_cling = grip
			_body.stop_forced()
			_body.velocity = Vector3.ZERO
	_follow_surface()
	_flags = 0
	if command.sprint and command.move.y > 0.0:
		_flags |= SPRINT
	if crouch:
		_flags |= CROUCH
	if _light_on and _role == HorrorRules.Role.SURVIVOR and state != HorrorRules.State.DEAD:
		_flags |= LIGHT
	if powers.masked():
		_flags |= HorrorPowers.MASKED | (LIGHT if _light_on else 0)
	_flags |= HorrorWolfMove.flags_of(_cling)
	if not mine.is_empty():
		mine.pos = _body.global_position
		mine.yaw = _yaw
		mine.flags = _flags
	var use := free and state == HorrorRules.State.UP and Input.is_physical_key_pressed(KEY_E)
	if use != _using:
		_using = use
		_act.rpc_id(1, "use", int(use))


## Standing over its prey, the wolf looks down at it.
func _eye_on_prey(delta: float) -> void:
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		var to: Vector3 = entry.pos - _body.global_position
		if entry.state == HorrorRules.State.PINNED and Vector2(to.x, to.z).length() < 3.0:
			var blend := 1.0 - exp(-6.0 * delta)
			if Vector2(to.x, to.z).length() > 0.2:
				_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), blend)
			_pitch = lerpf(_pitch, -0.45, blend)
			return


## Where the own eyes point.
func _look_dir() -> Vector3:
	if _cling != Vector3.ZERO:
		return _aim
	return Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3.FORWARD


## Keeps the angles the others and the leap use in step with a look set as a direction.
func _set_look(way: Vector3) -> void:
	_aim = way.normalized()
	if Vector2(_aim.x, _aim.z).length() > 0.05:
		_yaw = atan2(-_aim.x, -_aim.z)
	_pitch = clampf(asin(clampf(_aim.y, -1.0, 1.0)), -1.45, 1.45)


## Taking to another surface carries the eyes over with the body: facing a wall they turn up it, running
## along one they stay ahead and only the world tips.
func _follow_surface() -> void:
	var under := _cling if _cling != Vector3.ZERO else Vector3.UP
	if under.is_equal_approx(_surface):
		return
	var way := _aim if not _surface.is_equal_approx(Vector3.UP) else \
			Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Vector3.FORWARD
	if _surface.dot(under) > -0.9:
		way = Quaternion(_surface, under) * way
	_surface = under
	_set_look(way)


## The mouse on a wall or ceiling: sideways around the surface's own up, up and down away from it.
func _turn_on_surface(turn: Vector2) -> void:
	var up := _cling
	var way := _aim.rotated(up, -turn.x)
	var flat := way - up * way.dot(up)
	if flat.length() < 0.01:
		return
	var lift := clampf(asin(clampf(way.dot(up), -1.0, 1.0)) - turn.y, -1.35, 1.35)
	_set_look(flat.normalized() * cos(lift) + up * sin(lift))


## The leap goes where the wolf looks: along the floor, or down off a wall or the ceiling.
func _launch() -> void:
	var way := _aim if _cling != Vector3.ZERO else \
			Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, clampf(_pitch, -0.35, 0.3)) * Vector3.FORWARD
	var gravity := 6.0
	# A leap roughly at somebody finds them.
	var prey := _leap_target(way)
	if prey != Vector3.INF:
		way = (prey - (_body.global_position + Vector3.UP * HorrorWolfMove.HEIGHT / 2)).normalized()
	if _cling != Vector3.ZERO:
		# Never into the surface it pushes off from.
		if way.dot(_cling) < 0.25:
			way = (way - _cling * way.dot(_cling) + _cling * 0.45).normalized()
		_cling = Vector3.ZERO
		# Pushed off: the eyes stay on the prey while the world levels out.
		_surface = Vector3.UP
		_set_look(way)
	_body.force_move(way * POUNCE_SPEED, POUNCE_SECONDS, 0.25, gravity)


## The survivor nearest to the middle of the view within reach of a leap, or INF.
func _leap_target(look: Vector3) -> Vector3:
	var best := Vector3.INF
	# Only a slight correction: a prey that gets out of the line gets away.
	var score := cos(deg_to_rad(12.0))
	var from := _body.global_position + Vector3.UP * HorrorWolfMove.HEIGHT / 2
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role == HorrorRules.Role.WOLF or entry.state != HorrorRules.State.UP:
			continue
		var at: Vector3 = entry.pos + Vector3.UP * 0.8
		var query := PhysicsRayQueryParameters3D.create(from, at, 1)
		if from.distance_to(at) < 12.0 and look.dot((at - from).normalized()) > score \
				and get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			score = look.dot((at - from).normalized())
			best = at
	return best


@rpc("any_peer", "unreliable_ordered")
func _report(at: Vector3, yaw: float, flags: int) -> void:
	if not _hosting or not _in_hunt:
		return
	var entry: Dictionary = _bodies.get(multiplayer.get_remote_sender_id(), {})
	if entry.is_empty() or not (at.is_finite() and is_finite(yaw)) or at.length() > HorrorMap.reach():
		return
	if rules.clock >= entry.get("held_until", 0.0):
		entry.pos = at
	entry.yaw = yaw
	entry.flags = flags


@rpc("any_peer", "call_local", "reliable")
func _act(kind: String, value: int) -> void:
	if not _hosting or not _in_hunt:
		return
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	if not _bodies.has(id):
		return
	match kind:
		"knife":
			if rules.clock >= _knife_ready.get(id, 0.0) and not rules.is_wolf(id) \
					and not powers.grabbed(id):
				_knife_ready[id] = rules.clock + KNIFE_PAUSE - 0.1
				_stab(id)
		"claw":
			if rules.is_wolf(id) and rules.clock >= _claw_ready.get(id, 0.0) \
					and rules.clock >= rules.players[id].stunned_until and rules.players[id].prey == 0:
				_claw(id)
		"pounce":
			if rules.is_wolf(id) and rules.kind_of(id) == HorrorRules.Kind.WOLF and rules.clock >= _pounce_ready.get(id, 0.0) \
					and rules.clock >= rules.players[id].stunned_until and rules.players[id].prey == 0:
				_leap(id)
		"fake":
			if rules.is_wolf(id) and rules.kind_of(id) == HorrorRules.Kind.MIMIC and rules.players[id].prey == 0:
				_event.rpc("swing", [id])
		"reach", "sink", "embrace":
			powers.act(id, kind)
		"use":
			_holding[id] = value == 1

#endregion

#region Host: what happens

func _run_rules(delta: float) -> void:
	for striker: int in _claw_due.keys():
		if rules.clock >= _claw_due[striker]:
			_claw_due.erase(striker)
			_claw_lands(striker)
	if _dev != null:
		_apply_dev()
	rules.tick(delta)
	powers.run(delta)
	if _solo and _bodies.has(BOT):
		if rules.is_wolf(BOT):
			_bot.run_wolf(self, BOT, delta)
		else:
			_bot.run_survivor(self, BOT, delta)
	for key: int in _away.keys():
		if rules.clock > _away[key].until:
			print("NET gave up on ", _away[key].name)
			var id: int = _away[key].id
			_away.erase(key)
			powers.rename(id, 0)
			rules.leave(id)
			_forget.rpc(id)
	_howl_wait -= delta
	if _howl_wait <= 0.0:
		for id: int in _bodies:
			if rules.is_wolf(id) and rules.state_of(id) == HorrorRules.State.UP and _bodies[id].flags & HorrorPowers.MASKED == 0:
				_howl(id)
				break
	for id: int in _pounces.keys():
		var window: Vector2 = _pounces[id]
		if rules.clock > window.y or not _bodies.has(id):
			_pounces.erase(id)
			_swept.erase(id)
			# It missed: a moment in which its back is open.
			if rules.players.has(id) and rules.players[id].prey == 0:
				rules.players[id].stunned_until = maxf(rules.players[id].stunned_until, rules.clock + MISS_PAUSE)
		elif rules.clock >= window.x:
			var from: Vector3 = _swept.get(id, _bodies[id].pos)
			var to: Vector3 = _bodies[id].pos
			_swept[id] = to
			for other: int in _bodies:
				# The whole way since the last step, so that a fast leap cannot pass through.
				var spot: Vector3 = _bodies[other].pos
				var nearest := Geometry2D.get_closest_point_to_segment(Vector2(spot.x, spot.z), Vector2(from.x, from.z),
						Vector2(to.x, to.z))
				if other != id and nearest.distance_to(Vector2(spot.x, spot.z)) < CATCH_REACH and absf(_bodies[id].pos.y - _bodies[other].pos.y) < 1.9 \
						and rules.can_pin(id, other) and _sees(id, other):
					rules.pin(id, other)
					_pounces.erase(id)
					_swept.erase(id)
					break
	for id: int in _bodies:
		if rules.state_of(id) != HorrorRules.State.DOWNED:
			continue
		var helper := 0
		for other: int in _holding:
			if _holding[other] and other != id and _bodies.has(other) and not rules.is_wolf(other) \
					and rules.state_of(other) == HorrorRules.State.UP and _flat_gap(other, id) < 1.8 and not powers.grabbed(other):
				helper = other
				break
		if helper != 0:
			rules.revive(helper, id, delta)
		else:
			rules.stop_reviving(id)
	for id: int in _bodies.keys():
		var entry: Dictionary = _bodies[id]
		if rules.phase == HorrorRules.Phase.OPEN and HorrorMap.past_gate(entry.pos):
			rules.escape(id)
		# Feet are heard: running far, walking near, crouching not at all.
		var moved: float = Vector2(entry.pos.x - entry.get("last", entry.pos).x, entry.pos.z - entry.get("last", entry.pos).z).length()
		entry["last"] = entry.pos
		if rules.is_wolf(id) or rules.state_of(id) != HorrorRules.State.UP or moved > 2.0 or entry.flags & CROUCH != 0:
			continue
		# By the way covered, not by time: a friend's place arrives in jumps, the host's own every tick.
		var running: bool = entry.flags & SPRINT != 0
		var trod: float = entry.get("trod", 0.0) + moved
		if trod >= (RUN_STRIDE if running else WALK_STRIDE):
			trod = 0.0
			# Every copy of the game plays the footsteps itself; this is only what the wolf notices.
			_heard(entry.pos, 36.0 if running else 12.0, false, "")
			if running:
				_tell_wolves("scent", [entry.pos])
		entry["trod"] = trod
	_send_events()


func _send_events() -> void:
	var events := rules.events
	rules.events = []
	for event: Array in events:
		var args := event.slice(1)
		if event[0] == "over" and _test:
			_restart_test_later()
			continue
		if event[0] == "over":
			var reveal: Array = []
			for id: int in rules.players:
				if _names.has(id):
					reveal.append("%s: %s" % [_names[id], HorrorUI.ROLE_NAMES[HorrorUI.face(rules.players[id].role, rules.players[id].kind)]])
			if not rules.ended_by.is_empty():
				reveal.push_front(rules.ended_by)
			args.append(reveal)
		elif event[0] == "chain" and args[2]:
			_heard(_seal_at(args[0]), 400.0, true, "ring")
		elif event[0] == "chain":
			_heard(_seal_at(args[0]), 36.0, false, "chain")
		_event.rpc(event[0], args)


## The nearest survivor in front of the claws takes a blow.
func _claw(id: int) -> void:
	_claw_ready[id] = rules.clock + CLAW_PAUSE - 0.1
	_event.rpc("claw", [id])
	_claw_due[id] = rules.clock + HorrorMoves.CONTACT


## The claws arrive: whoever is in front of them then takes the blow.
func _claw_lands(id: int) -> void:
	if not _bodies.has(id) or rules.clock < rules.players[id].stunned_until or rules.players[id].prey != 0:
		return
	var ahead := Basis(Vector3.UP, _bodies[id].yaw) * Vector3.FORWARD
	var best := 0
	var near := CLAW_REACH
	for other: int in _bodies:
		var way: Vector3 = _bodies[other].pos - _bodies[id].pos
		var flat := Vector2(way.x, way.z)
		if other != id and absf(way.y) < 1.9 and flat.length() < near and flat.normalized().dot(Vector2(ahead.x, ahead.z)) > 0.35 \
				and rules.can_pin(id, other) and _sees(id, other):
			best = other
			near = flat.length()
	if best != 0:
		rules.claw(id, best)


func _stab(id: int) -> void:
	var from: Vector3 = _bodies[id].pos
	var ahead := Basis(Vector3.UP, _bodies[id].yaw) * Vector3.FORWARD
	_event.rpc("swing", [id])
	if powers.cut(id):
		return
	for wolf: int in _bodies:
		if rules.is_wolf(wolf) and rules.players[wolf].prey != 0 and _flat_gap(id, wolf) < 2.4:
			rules.strike_wolf(id, wolf)
			return
	for i in map.seals.size():
		var way := _seal_at(i) - from
		way.y = 0.0
		if way.length() < 2.1 and way.normalized().dot(ahead) > 0.3 and rules.can_cut(id, i):
			rules.cut(id, i)
			return
	# A knife on the wall: a false trail for the wolf.
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.3, from + Vector3.UP * 1.3 + ahead * 1.6, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		_heard(hit.position, 30.0, false, "chain")


func _leap(id: int) -> void:
	_pounce_ready[id] = rules.clock + POUNCE_PAUSE - 0.2
	_pounces[id] = Vector2(rules.clock + POUNCE_GROWL, rules.clock + POUNCE_GROWL + POUNCE_SECONDS + 0.25)
	_event.rpc("leap", [id])


func _howl(id: int) -> void:
	# One that passes for a survivor does not give itself away.
	if _howl_wait > 8.0 or _bodies[id].flags & HorrorPowers.MASKED != 0:
		return
	_howl_wait = randf_range(55.0, 90.0)
	_event.rpc("sound", [_bodies[id].pos, HorrorPowers.VOICES[rules.kind_of(id)][2], 90.0])


## A noise at a place: everyone near hears it, and the wolves get its mark.
func _heard(at: Vector3, reach: float, loud: bool, sound: String) -> void:
	if not sound.is_empty():
		_event.rpc("sound", [at, sound, reach])
	for id: int in _bodies:
		# Only the blind one lives by its ears; the bot listens as any of them.
		var listens := rules.kind_of(id) == HorrorRules.Kind.WOLF or _solo and id == BOT
		if rules.is_wolf(id) and (loud or listens and _bodies[id].pos.distance_to(at) < reach):
			_tell(id, "noise", [at, loud])


## The trail of one who runs, for noses close enough.
func _tell_wolves(what: String, args: Array) -> void:
	for id: int in _bodies:
		if rules.is_wolf(id) and rules.kind_of(id) == HorrorRules.Kind.WOLF and _bodies[id].pos.distance_to(args[0]) < SCENT_REACH:
			_tell(id, what, args)


func _tell(id: int, what: String, args: Array) -> void:
	if id == 1:
		_event(what, args)
	elif id == BOT and _solo:
		if what == "noise":
			_bot.hear(args[0])
	elif multiplayer.has_multiplayer_peer() and id in multiplayer.get_peers():
		_event.rpc_id(id, what, args)


func _send_snapshot() -> void:
	# Peer numbers are too large to survive as floats.
	var ids := PackedInt32Array(_bodies.keys())
	var data := PackedFloat32Array()
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		_read_rules(id, entry)
		data.append_array([entry.pos.x, entry.pos.y, entry.pos.z, entry.yaw, entry.flags, entry.state, entry.role,
				entry.left, entry.revived, entry.kind, ids.find(entry.with)])
	_snapshot.rpc(rules.clock, rules.phase, rules.seals_left(), ids, data)


## The host's own copy of what the snapshot carries to the others.
func _read_rules(id: int, entry: Dictionary) -> void:
	if not rules.players.has(id):
		return
	var player: Dictionary = rules.players[id]
	entry.state = player.state
	entry.revived = player.revived / HorrorRules.REVIVE_SECONDS
	if player.role == HorrorRules.Role.WOLF:
		# Seconds in which the wolf cannot move.
		entry.left = maxf(player.stunned_until - rules.clock, HorrorRules.PIN_SECONDS if player.prey != 0 else 0.0)
		entry.with = player.prey
	else:
		entry.left = player.left if player.state == HorrorRules.State.DOWNED or player.state == HorrorRules.State.PINNED else 0.0
		entry.with = player.hunter if player.state == HorrorRules.State.PINNED else 0


@rpc("authority", "unreliable_ordered")
func _snapshot(clock: float, phase: int, seals_left: int, ids: PackedInt32Array, data: PackedFloat32Array) -> void:
	if not _in_hunt:
		return
	_clock = clock
	_phase = phase
	_seals_left = seals_left
	for n in ids.size():
		var i := n * STRIDE
		var id := ids[n]
		var at := Vector3(data[i], data[i + 1], data[i + 2])
		if not _bodies.has(id):
			_add_body(id, int(data[i + 6]), at, int(data[i + 9]))
		var entry: Dictionary = _bodies[id]
		if id != multiplayer.get_unique_id():
			entry.pos = at
			entry.yaw = data[i + 3]
			entry.flags = int(data[i + 4])
		entry.state = int(data[i + 5])
		entry.left = data[i + 7]
		entry.revived = data[i + 8]
		var partner := int(data[i + 10])
		entry.with = ids[partner] if partner >= 0 else 0


@rpc("authority", "call_local", "reliable")
func _event(what: String, args: Array) -> void:
	# What happens in a hunt must find it standing.
	_build_due()
	if not _in_hunt or map == null:
		return
	var me := multiplayer.get_unique_id()
	if powers.event(what, args, me):
		return
	match what:
		"sound":
			_play_at(args[1], args[0], args[2], 3.0 if args[1] in ["howl", "ring", "shriek", "squeal"] else 0.0)
			if args[1] in ["howl", "shriek", "squeal"]:
				_cry_out(args[0], 3.0)
		"noise":
			# Heard, not seen: only roughly where it was.
			var blur := Vector3(randf_range(-2.5, 2.5), randf_range(0.0, 0.8), randf_range(-2.5, 2.5))
			ui.hud.noises.append({"at": args[0] + Vector3.UP + (Vector3.ZERO if args[1] else blur),
					"left": 7.0 if args[1] else 4.0, "loud": args[1], "seed": randf() * TAU})
		"scent":
			ui.hud.scents.append({"at": args[0] + Vector3.UP * 0.15, "left": 5.0, "seed": randf() * TAU})
		"chain":
			var spot := _seal_at(args[0])
			map.show_chains(args[0], args[1])
			map.burst(args[0], args[1] == 0)
			_play_at("crystal", spot, 45.0, 4.0)
			if args[1] == 0:
				_play_at("shatter", spot, 90.0, 6.0)
		"claw":
			if args[0] != me and _bodies.has(args[0]):
				var striker: HorrorCreature = _bodies[args[0]].creature
				if striker != null:
					striker.strike()
				_play_at("swing", _bodies[args[0]].pos, 20.0, 5.0)
			get_tree().create_timer(HorrorMoves.CONTACT).timeout.connect(_rake.bind(args[0]))
		"hurt":
			if not _bodies.has(args[0]):
				return
			_play_at("bite", _bodies[args[0]].pos, 30.0, 3.0)
			_play_at("splat", _bodies[args[0]].pos, 30.0, 5.0)
			_bodies[args[0]]["bloody"] = args[2] / float(HorrorRules.HITS_TO_DIE)
			if args[1] == me and _claws != null:
				_claws.stick()
				_claws.blood = minf(_claws.blood + 0.35, 1.0)
				_jolt = 0.18
				punch(0.45)
				ui.hud.splash(3)
			elif _bodies.has(args[1]):
				_bodies[args[1]]["bloody"] = minf(_bodies[args[1]].get("bloody", 0.0) + 0.3, 1.0)
				if _bodies[args[1]].creature != null:
					_bodies[args[1]].creature.stuck = 0.09
			if args[0] == me:
				_hurt = args[2]
				_voice(&"scream", -6.0, true).play()
				ui.hud.flash_red(1.0)
				ui.hud.splash(6)
				punch(1.0)
				_jolt = 0.3
				_splash_of(args[0], args[1], 1.0)
			else:
				_play_at("scream", _bodies[args[0]].pos, 50.0, 0.0)
				_splash_of(args[0], args[1], 1.25)
				if _bodies[args[0]].creature != null:
					var struck: HorrorCreature = _bodies[args[0]].creature
					struck.hurt = 0.0
					struck.hurt_kind = "hit" if struck.hurt_kind != "hit" else "hit_gut"
		"swing":
			if args[0] != me and _bodies.has(args[0]):
				_play_at("swing", _bodies[args[0]].pos, 12.0)
				if _bodies[args[0]].creature != null:
					_bodies[args[0]].creature.slash = 0.0
		"leap":
			if _bodies.has(args[0]):
				get_tree().create_timer(POUNCE_GROWL).timeout.connect(_kick_up.bind(args[0], false))
				get_tree().create_timer(POUNCE_GROWL + POUNCE_SECONDS).timeout.connect(_kick_up.bind(args[0], true))
				if _bodies[args[0]].creature != null:
					_bodies[args[0]].creature.pounce = 0.0
				var growl := _play_at(_voice_of(args[0], 0), _bodies[args[0]].pos, 30.0, 2.0)
				# Cut off: the silence just before it comes.
				create_tween().tween_property(growl, "volume_db", -40.0, 0.06).set_delay(POUNCE_GROWL - 0.14)
				if _vocal_wait <= 0.0:
					_vocal_wait = 6.0
					get_tree().create_timer(POUNCE_GROWL).timeout.connect(_roar.bind(args[0]))
		"siren":
			_voice(&"siren", -8.0, true).play()
		"gate":
			map.open_gate()
			_play_at("gate", HorrorMap.places("G")[0], 260.0, 8.0)
		"freed":
			ui.hud.helps.erase(args[0])
			_struck(args[1], args[2], me)
			if args[2] == me and args[0] == me and _hosting:
				# Fought free alone.
				_hurt = rules.players[me].hits
				ui.hud.flash_red(0.8)
				ui.hud.splash(4)
				_voice(&"gasp", 0.0, true).play()
		"revived":
			ui.hud.helps.erase(args[0])
			if args[0] == me:
				_voice(&"gasp", 0.0, true).play()
			elif _bodies.has(args[0]):
				_play_at("gasp", _bodies[args[0]].pos, 18.0, 2.0)
		"escaped":
			_voice(&"stinger", -10.0, true).play()
		"pin", "downed", "dead":
			var victim: int = args[0]
			if what != "pin":
				ui.hud.helps.erase(victim)
				if what == "downed" and victim != me and _role == HorrorRules.Role.SURVIVOR and _bodies.has(victim):
					# Where they bleed has to be known, or nobody can come.
					ui.hud.helps[victim] = {"at": _bodies[victim].pos, "left": HorrorRules.DOWN_SECONDS, "down": true}
				if _bodies.has(victim):
					_bodies[victim]["bloody"] = 1.0 if what == "dead" else 0.75
					blood.drip(_bodies[victim].pos + Vector3.UP * 0.3, 1.1)
				# It roars over what it has brought down.
				if _bodies.has(victim):
					get_tree().create_timer(0.35).timeout.connect(_cry_out.bind(_bodies[victim].pos, 5.0))
				if what == "downed" and victim == me:
					_hurt += HorrorRules.MAUL_HITS
			elif victim != me and _role == HorrorRules.Role.SURVIVOR and _bodies.has(victim):
				_mark_caught(victim, takedown.quiet_for(args[1]))
			if victim == me:
				if what == "pin":
					_pinned_for = 0.0
					# Turn to face the one that did it.
					if _bodies.has(args[1]):
						var to: Vector3 = _bodies[args[1]].pos - _body.global_position
						if Vector2(to.x, to.z).length() > 0.2:
							_yaw = atan2(-to.x, -to.z)
					_bite_in = 1.7
					if not takedown.tells(args[1]):
						_thrown_down(args[1])
			else:
				# The others learn that somebody was taken, not who or where.
				var late := takedown.quiet_for(args[1]) if what == "pin" else 0.0
				var here := map
				get_tree().create_timer(late).timeout.connect(func() -> void:
					# Freed before anybody could know, or another hunt by now.
					var over: bool = late > 0.0 and (not _bodies.has(victim) or _bodies[victim].state != HorrorRules.State.PINNED)
					if _in_hunt and map == here and not over:
						ui.hud.flash_red()
						_voice(&"scream", -12.0, true).play())
			if what == "dead":
				_last_death = Time.get_ticks_msec()
			if what == "downed" and victim == me:
				ui.hud.flash_red(1.0)
				ui.hud.splash(5)
				_voice(&"splat", 2.0, true).play()
				_voice(&"gasp", -2.0, true).play()
			if what == "dead" and victim == me:
				_holding.erase(me)
				_die()
		"over":
			_phase = HorrorRules.Phase.OVER
			var won: bool = args[0]
			var out: int = args[1]
			var total: int = args[2]
			var reveal: Array = args[3]
			# A death is seen to its end before the result covers it.
			if Time.get_ticks_msec() - _last_death < 1000:
				var ended := map
				get_tree().create_timer(DEATH_SECONDS + 0.2).timeout.connect(func() -> void:
					if _in_hunt and is_instance_valid(ended) and map == ended:
						_finish(won, out, total, reveal))
			else:
				_finish.call_deferred(won, out, total, reveal)


func _finish(won: bool, out: int, total: int, reveal: Array) -> void:
	_end_hunt()
	ui.show_result(won, out, total, reveal, _hosting)


## The last seconds through the own eyes: down on the floor, on one side, and dark.
func _die() -> void:
	_dead_for = 0.0
	ui.hud.flash_red(1.0)
	ui.hud.splash(9)
	punch(1.3)
	_voice(&"bite", 4.0, true).play()
	_voice(&"splat", 4.0, true).play()
	blood.hit(_body.global_position + Vector3.UP * 0.9, Vector3.UP, 1.4)
	var hud: HorrorHud = ui.hud
	get_tree().create_timer(DEATH_SECONDS - 1.5).timeout.connect(func() -> void:
		if _in_hunt and _dead_for >= 0.0:
			hud.fade_out(1.5))


## A knife in the monster's back, or a prey that has kicked itself free.
func _struck(monster: int, friend: int, me: int) -> void:
	if not _bodies.has(monster) or friend == 0:
		return
	var at: Vector3 = _bodies[monster].pos
	var way: Vector3 = at - _bodies[friend].pos if _bodies.has(friend) else Vector3.UP
	blood.hit(at + Vector3.UP * 1.2, way + Vector3.UP * 0.3, 1.2)
	_play_at("splat", at, 30.0, 4.0)
	_play_at("flesh", at, 24.0, 2.0)
	_play_at(_voice_of(monster, 1), at, 45.0, 4.0)
	_bodies[monster]["bloody"] = minf(_bodies[monster].get("bloody", 0.0) + 0.45, 1.0)
	if friend == me:
		punch(0.6)
		_jolt = maxf(_jolt, 0.2)
	if monster == me:
		ui.hud.flash_red(0.7)
		punch(1.0)


## The wolf nearest to a place throws its head back and roars, if it stands free. To be seen, not to be heard.
func _cry_out(at: Vector3, reach: float) -> void:
	if not _in_hunt:
		return
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role == HorrorRules.Role.WOLF and entry.creature != null and entry.pos.distance_to(at) < reach:
			entry.creature.cry = 0.0
			return


## Claws that meet no flesh go over the wall behind it.
func _rake(id: int) -> void:
	if not _in_hunt or map == null or not _bodies.has(id):
		return
	var from: Vector3 = _bodies[id].pos + Vector3.UP * 1.15
	var yaw: float = _yaw if id == multiplayer.get_unique_id() else _bodies[id].yaw
	var ahead := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	for other: int in _bodies:
		var way: Vector3 = _bodies[other].pos - _bodies[id].pos
		if _bodies[other].role == HorrorRules.Role.SURVIVOR and _bodies[other].state == HorrorRules.State.UP \
				and way.length() < CLAW_REACH and way.normalized().dot(ahead) > 0.35:
			return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * 1.9, 1))
	if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.5:
		return
	map.scratch(hit.position, hit.normal, randf_range(0.35, 0.75) * (1.0 if randf() < 0.5 else -1.0))
	_play_at("chain", hit.position, 20.0, -3.0).pitch_scale = 0.62
	if id == multiplayer.get_unique_id():
		_jolt = maxf(_jolt, 0.12)


func _roar(id: int) -> void:
	if _in_hunt and _bodies.has(id):
		_play_at(_voice_of(id, 1), _bodies[id].pos, 40.0, 4.0)


## Shows the others where somebody is held, once there is anything to see.
func _mark_caught(victim: int, late: float) -> void:
	if late > 0.0:
		await get_tree().create_timer(late).timeout
		if not _in_hunt or not _bodies.has(victim) or _bodies[victim].state != HorrorRules.State.PINNED:
			return
	ui.hud.helps[victim] = {"at": _bodies[victim].pos, "left": HorrorRules.PIN_SECONDS - late, "down": false}
	_cry_in = 0.0


## The back hits the floor: one thud and a blink, then silence before the roar.
func _thrown_down(by: int) -> void:
	_voice(&"scream", -3.0, true).play()
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if _in_hunt and _pinned_for >= 0.0:
			_voice(&"paw", 8.0, true).play()
			ui.hud.blackout(0.06))
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		if _in_hunt and _pinned_for >= 0.0:
			_voice(StringName(_voice_of(by, 1)), 4.0, true).play()
			ui.hud.flash_red(1.0))


## 0 before a leap, 1 over a prey, 2 from afar.
func _voice_of(id: int, moment: int) -> String:
	return HorrorPowers.VOICES[_bodies[id].kind if _bodies.has(id) else 0][moment]


## A blow that throws the view aside.
func punch(strength: float) -> void:
	_punch = Vector3(randf_range(0.05, 0.09), randf_range(-0.07, 0.07), [-0.13, 0.13].pick_random()) * strength


## Blood out of somebody, away from the one who struck.
func _splash_of(victim: int, striker: int, strength: float) -> void:
	var at: Vector3 = _bodies[victim].pos
	var way := at - (_bodies[striker].pos as Vector3) if _bodies.has(striker) else Vector3.UP
	way.y = 0.25
	blood.hit(at + Vector3.UP * 1.15, way, strength)


func _seal_at(i: int) -> Vector3:
	return map.seals[i].global_position


func _flat_gap(a: int, b: int) -> float:
	var way: Vector3 = _bodies[a].pos - _bodies[b].pos
	return Vector2(way.x, way.z).length()


## No grabbing through walls.
func _sees(a: int, b: int) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_bodies[a].pos + Vector3.UP * 0.9, _bodies[b].pos + Vector3.UP * 0.9, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

#endregion

#region Host: ways through the map

var _grid: AStarGrid2D
var _grid_plan: Array[String] = []


## Cell by cell through the corridors.
func _way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var width := HorrorMap.plan[0].length()
	var height := HorrorMap.plan.size()
	var cell := func(at: Vector3) -> Vector2i:
		return Vector2i(clampi(roundi(at.x / HorrorMap.CELL) + width / 2, 0, width - 1),
				clampi(roundi(at.z / HorrorMap.CELL) + height / 2, 0, height - 1))
	if _grid == null or _grid_plan != HorrorMap.plan:
		_grid_plan = HorrorMap.plan
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(0, 0, width, height)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
		_grid.update()
		for row in height:
			for column in width:
				if HorrorMap.plan[row][column] in "#GE":
					_grid.set_point_solid(Vector2i(column, row))
	var path: Array[Vector3] = []
	# The first cell is the one it stands on.
	for at: Vector2i in _grid.get_id_path(cell.call(from), cell.call(to)).slice(1):
		path.append(HorrorMap.place(at.x, at.y))
	return path

#endregion

#region What is seen and heard

func _process(delta: float) -> void:
	_look_around(delta)
	if _rejoin_left > 0.0 and not (multiplayer.multiplayer_peer is ENetMultiplayerPeer):
		_rejoin_left -= delta
		_retry_in -= delta
		if _rejoin_left <= 0.0:
			_drop("Oyunu kuranla bağlantı kurulamadı.")
		elif _retry_in <= 0.0:
			_retry_in = 4.0
			_connect()
	if not _in_hunt or _body == null:
		return
	if _hosting:
		_clock = rules.clock
		_phase = rules.phase
		_seals_left = rules.seals_left()
		for id: int in _bodies:
			_read_rules(id, _bodies[id])
	var me := multiplayer.get_unique_id()
	var state := _my_state()
	var wolf_near := 100.0
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role == HorrorRules.Role.WOLF and id != me and entry.flags & HorrorPowers.MASKED == 0 \
				and (not entry.get("quiet", false) or _body.global_position.distance_to(entry.pos) < 2.5):
			wolf_near = minf(wolf_near, _body.global_position.distance_to(entry.pos))
		var creature: HorrorCreature = entry.creature
		if creature == null:
			continue
		var before: Vector3 = entry.shown
		if creature.pounce >= 0.0 and before.distance_to(entry.pos) < 9.0:
			# A leap is fast: follow closely, and catch up after a lost packet instead of jumping there.
			entry.shown = before.move_toward(before.lerp(entry.pos, 1.0 - exp(-45.0 * delta)), POUNCE_SPEED * 1.6 * delta)
		else:
			entry.shown = before.lerp(entry.pos, 1.0 - exp(-18.0 * delta)) if before.distance_to(entry.pos) < 3.0 else entry.pos
		var moved: Vector3 = entry.shown - before
		var cling := HorrorWolfMove.cling_of(entry.flags) if entry.role == HorrorRules.Role.WOLF else Vector3.ZERO
		creature.surface = -cling if cling == Vector3.DOWN else (cling if cling != Vector3.ZERO else Vector3.UP)
		if cling == Vector3.DOWN:
			creature.surface = Vector3.DOWN
		creature.global_position = HorrorWolfMove.feet(entry.shown, cling)
		var facing := Basis(Vector3.UP, entry.yaw) * Vector3.FORWARD
		if cling == Vector3.ZERO or cling == Vector3.DOWN:
			creature.heading = facing
		elif moved.length() > 0.006:
			creature.heading = moved
		creature.speed = lerpf(creature.speed, moved.length() / maxf(delta, 0.001), 0.2)
		if entry.role == HorrorRules.Role.WOLF:
			# Lying in wait it gives nothing away: standing for a while, or creeping on a wall or ceiling.
			entry.still = entry.get("still", 0.0) + delta if creature.speed < 0.4 else 0.0
			entry.quiet = entry.flags & HorrorPowers.MASKED != 0 \
					or creature.pounce < 0.0 and (entry.still > 1.5 or cling != Vector3.ZERO and creature.speed < 3.0)
			creature.look = _nearest_face(entry.shown, id)
			# Claws on a wall scratch loose crumbs: it can be seen and heard up there.
			if cling != Vector3.ZERO and creature.speed > 1.0:
				entry.crumb = entry.get("crumb", 0.0) - delta
				if entry.crumb <= 0.0:
					entry.crumb = 0.28
					_crumbs(entry.shown, -cling)
		elif _role == HorrorRules.Role.WOLF:
			# The wolf only close by, the witch from afar; the mimic has the eyes of those it copies.
			var far := _body.global_position.distance_to(entry.pos)
			var seen: bool = entry.state == HorrorRules.State.UP and far < [7.0, 34.0, 0.0][_kind]
			creature.glow = [Color(0.9, 0.25, 0.2, 0.13), Color(0.5, 0.62, 0.85, 0.11), Color()][_kind] if seen else Color(0, 0, 0, 0)
		creature.blood = lerpf(creature.blood, entry.get("bloody", 0.0), 1.0 - exp(-9.0 * delta))
		if entry.state == HorrorRules.State.DOWNED:
			# Whoever crawls leaves a trail.
			entry.smear = entry.get("smear", 0.0) + moved.length()
			if entry.smear > 0.45:
				entry.smear = 0.0
				blood.drip(entry.shown, randf_range(0.3, 0.5))
		creature.crouched = entry.flags & CROUCH != 0
		creature.prone = entry.state == HorrorRules.State.DOWNED or entry.state == HorrorRules.State.DEAD \
				or entry.state == HorrorRules.State.PINNED
		creature.struggling = entry.state == HorrorRules.State.PINNED
		entry.held = _since_caught(entry, entry.get("held", 0.0), delta) if creature.struggling else 0.0
		creature.beat = fmod(entry.held, MAUL_BEAT)
		creature.visible = entry.state != HorrorRules.State.ESCAPED and creature.sunk < 2.25
		creature.dead = entry.state == HorrorRules.State.DEAD
		if creature.dead and not entry.has("torn"):
			entry.torn = true
			_maybe_tear(id)
		elif not creature.dead and entry.has("torn"):
			entry.erase("torn")
			creature.torn.clear()
		if entry.torch != null:
			entry.torch.visible = entry.flags & LIGHT != 0 and not creature.prone
			creature.lit = entry.torch.visible
	powers.follow(delta, me)
	map.dread.clear()
	for id: int in _bodies:
		if _bodies[id].role == HorrorRules.Role.WOLF and not _bodies[id].get("quiet", false):
			map.dread.append(_bodies[id].pos)
	if _role == HorrorRules.Role.SURVIVOR:
		_haunt.follow(delta, state == HorrorRules.State.UP and wolf_near > 16.0 and _clock > 0.0, _camera.global_transform)
	_see(delta, state, me)
	_maulings(delta, me, state)
	_hear(state, wolf_near)
	_footfalls(delta, me)
	_tell_hud(state, me)
	if _dev != null:
		_show_dev(me)


## As the wolf over its prey: the view hangs above the face and plunges with every bite.
func _over_prey() -> void:
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.state != HorrorRules.State.PINNED or _body.global_position.distance_to(entry.pos) > 3.0:
			continue
		var lie := _lie_of(_body.global_position, entry.pos)
		var held: float = entry.get("held", 0.0)
		var beat := fmod(held, MAUL_BEAT)
		var victim: HorrorCreature = entry.creature
		if victim != null:
			victim.heading = -lie
			victim.snap()
		var bite := smoothstep(0.45, 0.65, beat) * (1.0 - smoothstep(1.15, 1.35, beat))
		var rear := smoothstep(1.3, 1.55, beat) * (1.0 - smoothstep(1.7, 1.9, beat))
		var face: Vector3 = entry.pos + lie * 1.5 + Vector3.UP * 0.25
		var eye: Vector3 = entry.pos + lie * (0.65 + bite * 0.45 - rear * 0.2) + Vector3.UP * (1.15 - bite * 0.5 + rear * 0.3)
		var blend := smoothstep(0.0, 0.25, held)
		_camera.position = _camera.position.lerp(eye, blend)
		var look := Basis.looking_at(face - eye).get_euler()
		var shake := sin(held * 31.0) * 0.07 * bite
		_camera.rotation = Vector3(lerpf(_camera.rotation.x, look.x, blend), lerp_angle(_camera.rotation.y, look.y, blend) + shake,
				shake * 1.5)
		return


## The wolf's view has the surface it holds under it: a wall on the right tips the world by a quarter
## turn, the ceiling turns it over.
func _tip_view(delta: float, shake: Vector3) -> void:
	var goal := Quaternion.IDENTITY
	if _cling == Vector3.DOWN:
		# Over, rolling around the way it looks.
		var flat := Vector3(_aim.x, 0.0, _aim.z)
		goal = Quaternion(flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD, PI - 0.001)
	elif _cling != Vector3.ZERO:
		goal = Quaternion(Vector3.UP, _cling)
	_tipped = _tipped.slerp(goal, 1.0 - exp(-11.0 * delta))
	if _cling == Vector3.ZERO and _tipped.get_angle() < 0.02:
		return
	var way := _look_dir()
	var up := _tipped * Vector3.UP
	if absf(way.dot(up)) < 0.99:
		_camera.basis = Basis.looking_at(way, up) * Basis.from_euler(shake)


## The view tips back as the victim goes down.
func _pin_pitch() -> float:
	return lerpf(0.05, 0.42, smoothstep(0.05, 0.34, _pinned_for))


## Killed by a wolf: it comes apart. Every screen picks the same parts.
func _maybe_tear(id: int) -> void:
	var entry: Dictionary = _bodies[id]
	for other: int in _bodies:
		var wolf: Dictionary = _bodies[other]
		if wolf.role == HorrorRules.Role.WOLF and wolf.pos.distance_to(entry.pos) < 4.0:
			_gore.tear(map, blood, entry.creature, entry.pos, wolf.pos, id)
			_play_at("bite", entry.pos, 40.0, 6.0)
			_play_at("shatter", entry.pos, 14.0, -8.0)
			return


## The way the head of a thrown prey points: away from the wolf.
func _lie_of(wolf: Vector3, prey: Vector3) -> Vector3:
	var way := prey - wolf
	way.y = 0.0
	return way.normalized() if way.length() > 0.1 else Vector3.FORWARD


## Blood at each blow of the round: the bite and the two slashes.
func _tear(prey: int, at: Vector3, delta: float) -> void:
	var held: float = _bodies[prey].get("held", 0.0)
	for moment: float in [0.65, 0.95, 2.05, 2.55]:
		var now := fmod(held, MAUL_BEAT)
		if now >= moment and now - delta < moment:
			blood.hit(at, _camera.global_position - at if _role == HorrorRules.Role.WOLF else Vector3.UP, 0.8)
			_play_at("splat", at, 22.0, 1.0)
			_bodies[prey]["bloody"] = minf(_bodies[prey].get("bloody", 0.0) + 0.12, 1.0)
			if _role == HorrorRules.Role.WOLF and _body.global_position.distance_to(at) < 3.0:
				_jolt = 0.14
				punch(0.35)
				ui.hud.splash(2)
				if _claws != null:
					_claws.blood = 1.0


## Plaster falling from where claws bite into a wall or the ceiling.
func _crumbs(at: Vector3, out: Vector3) -> void:
	_puff(at + out * 0.08, Color(0.3, 0.28, 0.24, 0.8), 9, 0.07, 0.9, -5.0, 0.8)
	_play_at("paw", at, 18.0, -4.0)


## A short burst of soft flecks, unlit and dim.
func _puff(at: Vector3, color: Color, amount: int, size: float, speed: float, fall: float, life: float) -> void:
	var looks := StandardMaterial3D.new()
	looks.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	looks.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	looks.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	looks.vertex_color_use_as_albedo = true
	looks.albedo_texture = HorrorHud._make_smoke()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = looks
	var burst := CPUParticles3D.new()
	burst.mesh = quad
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = amount
	burst.lifetime = life
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.18
	burst.direction = Vector3.UP
	burst.spread = 110.0
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.gravity = Vector3(0, fall, 0)
	burst.color = color
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	get_tree().create_timer(life + 0.2).timeout.connect(burst.queue_free)


## Where the wolf turns its head: the nearest face it could see, or nowhere.
func _nearest_face(from: Vector3, wolf: int) -> Vector3:
	var best := Vector3.INF
	var near := 14.0
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if id == wolf or entry.role == HorrorRules.Role.WOLF or entry.state != HorrorRules.State.UP:
			continue
		var at: Vector3 = entry.pos if id != multiplayer.get_unique_id() else _body.global_position
		if from.distance_to(at) < near:
			near = from.distance_to(at)
			best = at + Vector3.UP * 1.5
	return best


## A wolf standing still over somebody pinned is tearing at them; the victim sees it in their face.
func _maulings(delta: float, me: int, state: int) -> void:
	takedown.follow(delta)
	var victim_view := state == HorrorRules.State.PINNED
	_bite_in -= delta
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role != HorrorRules.Role.WOLF or entry.creature == null:
			continue
		var creature: HorrorCreature = entry.creature
		var prey: int = entry.with if _bodies.has(entry.with) and _bodies[entry.with].state == HorrorRules.State.PINNED else 0
		var cycle := fmod(maxf(_pinned_for, 0.0), 4.0)
		creature.roaring = prey == me and cycle > 0.65 and cycle < 1.6
		creature.slam = 1.0 - smoothstep(0.17, 0.45, _pinned_for) if prey == me else 0.0
		creature.steady = prey == me
		creature.mauling = prey != 0 and _bodies[prey].pos.distance_to(entry.pos) < 5.0
		creature.stunned = entry.left > 0.0 and not creature.mauling
		if prey == me:
			creature.beat = fmod(maxf(_pinned_for - 1.6, 0.0), MAUL_BEAT) if _pinned_for > 1.6 else -1.0
		elif prey != 0:
			creature.beat = fmod(_bodies[prey].get("held", 0.0), MAUL_BEAT)
		if prey != 0 and takedown.holds(prey) and creature.scene >= 0.0:
			creature.mauling = true
			creature.roaring = false
			creature.stunned = false
			creature.slam = 0.0
			_cry_out_for_help(delta, prey)
			continue
		if not creature.mauling:
			continue
		creature.surface = Vector3.UP
		if prey == me:
			# Its head hangs right before the eyes and snaps at them.
			var ahead := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
			creature.heading = -ahead
			# It slams in, rears up to roar, then tears at the face from side to side.
			# It comes the last metre into the face, holds, draws back a little as the victim falls,
			# waits a breath, roars, then tears at them.
			var far := lerpf(1.25, 0.28, clampf(_pinned_for / 0.12, 0.0, 1.0))
			var high := 0.02
			var side := 0.0
			if _pinned_for > 0.17:
				far = lerpf(0.28, 0.5, smoothstep(0.17, 0.4, _pinned_for))
			if creature.roaring:
				far = 0.68 + randf_range(-0.012, 0.012)
				high = 0.16
			elif _pinned_for >= 1.6:
				var lunge := pow(absf(sin(Time.get_ticks_msec() * 0.0058)), 3.0)
				far = 0.95 - 0.45 * lunge
				side = sin(Time.get_ticks_msec() * 0.0029) * 0.08
			# Measured from a level view, so that the trembling of the camera does not throw the head about.
			var view := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pin_pitch())
			var target := _camera.global_position + view * Vector3(side, high, -far)
			creature.snap()
			creature.global_position += target - creature.head_point()
		else:
			var from: Vector3 = _bodies[prey].pos
			# The prey lies on its back, head away from the wolf; the wolf sits astride it.
			var lie := _lie_of(entry.pos, from)
			creature.heading = lie
			creature.snap()
			creature.global_position = from + lie * 0.55
			var victim: HorrorCreature = _bodies[prey].creature
			if victim != null:
				victim.heading = -lie
				victim.snap()
			_tear(prey, from + lie * 1.45 + Vector3.UP * 0.35, delta)
			_cry_out_for_help(delta, prey)
			if _bite_in <= 0.0:
				_play_at("bite", from, 24.0, 0.0)
				_bite_in = randf_range(0.75, 1.15)
	if victim_view:
		if _face_light == null:
			_face_light = OmniLight3D.new()
			_face_light.light_color = Color(1.0, 0.72, 0.62)
			_face_light.light_energy = 0.45
			_face_light.omni_range = 2.2
			_face_light.position = Vector3(0.25, 0.15, -0.15)
			_camera.add_child(_face_light)
		if _bite_in <= 0.0 and not takedown.holds(me):
			_bite_in = randf_range(0.75, 1.15)
			_voice(&"bite", 0.0, true).play()
			_voice(&"splat", -2.0, true).play()
			ui.hud.flash_red(0.9)
			ui.hud.splash(4)
			blood.hit(_camera.global_position + Vector3.UP * 0.1 - _camera.global_basis.z * 0.45, Vector3.UP, 0.6)
	elif _face_light != null:
		_face_light.queue_free()
		_face_light = null


## Carries far, so that friends can find the way by ear.
func _cry_out_for_help(delta: float, prey: int) -> void:
	if _role != HorrorRules.Role.SURVIVOR or prey == multiplayer.get_unique_id() or takedown.gentle(prey):
		return
	_cry_in -= delta
	if _cry_in <= 0.0:
		_cry_in = 2.5
		_play_at("scream", _bodies[prey].pos, 110.0, 4.0).unit_size = 14.0


## Footsteps follow the ground each body covers, in step with its legs. Crouching is silent.
func _footfalls(delta: float, me: int) -> void:
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		var at: Vector3 = _body.global_position if id == me else entry.shown
		var last: Array = _strides.get(id, [at, 0.0])
		var moved := Vector2(at.x - last[0].x, at.z - last[0].z).length()
		var walked: float = last[1]
		var standing: bool = entry.state == HorrorRules.State.UP and entry.flags & CROUCH == 0 \
				and (id != me or _body.is_on_floor() or _cling != Vector3.ZERO)
		# A jump of the position is not a walk.
		if not standing or moved > 1.0:
			walked = 0.0
			moved = 0.0
		walked += moved
		var wolf: bool = entry.role == HorrorRules.Role.WOLF
		# The witch does not touch the ground. The mimic walks without a sound: that is how to know it.
		if wolf and (entry.kind == HorrorRules.Kind.WITCH or entry.flags & HorrorPowers.MASKED != 0 and id != me):
			continue
		if wolf and entry.flags & HorrorPowers.MASKED != 0:
			wolf = false
		var stride := 1.65 if wolf else 1.4
		if walked >= stride:
			walked -= stride
			var running: bool = entry.flags & SPRINT != 0 or moved / maxf(delta, 0.001) > 4.5
			_footfall("paw" if wolf else "step", at, running, id == me)
		_strides[id] = [at, walked]


func _footfall(sound: String, at: Vector3, running: bool, own: bool) -> void:
	var loudness := 0.0 if running else -9.0
	if own:
		# The own feet stay in the middle of the head and out of the way of the others.
		var player := _voice(StringName(sound), loudness - 13.0, true)
		player.play()
		return
	var reach := (28.0 if sound == "paw" else 26.0) if running else 11.0
	_play_at(sound, at, reach * (1.15 if _role == HorrorRules.Role.WOLF else 1.0), loudness)


## The glass of the torch: a hot middle and a ring around it.
static func _lens() -> ImageTexture:
	var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	for y in 256:
		for x in 256:
			var far := Vector2(x - 128, y - 128).length() / 128.0
			var light := 0.45 + 0.55 * clampf(1.0 - far * 1.7, 0.0, 1.0) + 0.22 * exp(-pow((far - 0.72) * 11.0, 2.0))
			light *= 1.0 + 0.12 * noise.get_noise_2d(x, y)
			image.set_pixel(x, y, Color(light, light, light))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _see(delta: float, state: int, me: int) -> void:
	var eye: float = 1.62 if _role == HorrorRules.Role.SURVIVOR else HUNTER_EYES[_kind]
	if powers._rising.has(me) and not powers._rising[me].up:
		eye = 0.25
	if _cling == Vector3.DOWN:
		eye = 0.45
	if _flags & CROUCH != 0:
		eye = 1.0
	if state == HorrorRules.State.DOWNED:
		eye = 0.45
	elif state == HorrorRules.State.PINNED:
		eye = 0.3
	var at := _body.get_global_transform_interpolated().origin
	var yaw := _yaw
	var pitch := _pitch
	_dead_for = _dead_for + delta if _dead_for >= 0.0 else -1.0
	var dying := state == HorrorRules.State.DEAD and _dead_for >= 0.0 and _dead_for < DEATH_SECONDS
	if dying:
		eye = 0.2
	elif state == HorrorRules.State.DEAD or state == HorrorRules.State.ESCAPED:
		var living: Array = _bodies.keys().filter(func(id: int) -> bool:
			return id != me and _bodies[id].role == HorrorRules.Role.SURVIVOR and _bodies[id].state < HorrorRules.State.DEAD)
		if not living.is_empty():
			var seen: Dictionary = _bodies[living[_watched % living.size()]]
			at = seen.shown + Basis(Vector3.UP, seen.yaw) * Vector3(0.0, 0.3, 1.6)
			yaw = seen.yaw
	var height := lerpf(_camera.position.y - at.y, eye, 1.0 - exp(-10.0 * delta))
	if state == HorrorRules.State.PINNED and _pinned_for < 0.34:
		# Knocked off the feet: falling faster and faster.
		height = lerpf(1.62, eye, pow(clampf(_pinned_for / 0.3, 0.0, 1.0), 2.0))
	_camera.position = at + Vector3.UP * clampf(height, 0.2, 2.2)
	if _cling != Vector3.ZERO and _cling != Vector3.DOWN and state == HorrorRules.State.UP:
		# Against a wall the eyes stand out from it, not above the feet.
		_camera.position = at + Vector3.UP * HorrorWolfMove.HEIGHT / 2 + _cling * 0.18
	var shake := Vector3.ZERO
	if state == HorrorRules.State.PINNED:
		# Thrown down: the view snaps back and settles; it never rolls over.
		var hit := exp(-maxf(_pinned_for, 0.0) * 5.0)
		shake = Vector3(randf_range(-0.012, 0.012), randf_range(-0.012, 0.012), randf_range(-0.02, 0.02) + 0.14 * hit)
		pitch = _pin_pitch() + 0.12 * hit
		shake.z += sin(clampf(_pinned_for / 0.34, 0.0, 1.0) * PI) * 0.12
	# On a wall the view leans away from it.
	if state == HorrorRules.State.PINNED:
		yaw = _yaw
	_punch = _punch.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	shake += _punch
	if _claws != null and state == HorrorRules.State.UP:
		# The whole body goes into a blow.
		shake += _claws.sway()
		_camera.position += Basis.from_euler(Vector3(pitch, yaw, 0.0)) * Vector3.FORWARD * _claws.lunge()
	if dying:
		# Falls on its side, and the head comes to rest.
		var over := smoothstep(0.0, 0.55, _dead_for)
		_camera.rotation.z = 0.0
		shake.z += over * 1.15 + sin(_dead_for * 16.0) * 0.06 * exp(-_dead_for * 3.0)
		pitch = lerpf(pitch, 0.12, over)
	_camera.rotation = Vector3(pitch, yaw, lerp_angle(_camera.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))) + shake
	if _role == HorrorRules.Role.WOLF and state == HorrorRules.State.UP:
		_tip_view(delta, shake)
	# After the look is set, so that the prey keeps it.
	var in_scene: bool = takedown.look(_camera, delta)
	if _role == HorrorRules.Role.WOLF and state == HorrorRules.State.UP and not in_scene:
		_over_prey()
	_feel_speed(delta, state)
	_blur(delta, state, me)
	var view := 85.0
	if _role == HorrorRules.Role.WOLF:
		# Gathered before the leap, then torn forward.
		view = 74.0 if _leap_in >= 0.0 else (112.0 if _body.is_forced() else 85.0)
	elif _flags & SPRINT != 0 and _body.velocity.length() > 4.0:
		view = 90.0
	if state == HorrorRules.State.PINNED:
		# Narrow at the blow: the face fills the screen.
		view = 66.0 if _pinned_for < 0.3 else 78.0
	if in_scene:
		view = takedown.view()
	_camera.fov = lerpf(_camera.fov, view, 1.0 - exp(-12.0 * delta))
	if _torch != null:
		# Something close makes the torch stutter.
		var close := 100.0
		for id: int in _bodies:
			var other: Dictionary = _bodies[id]
			# Never while it is in the air: the leap has to be seen.
			if other.role == HorrorRules.Role.WOLF and id != me and not other.get("quiet", false) \
					and (other.creature == null or other.creature.pounce < 0.0):
				close = minf(close, at.distance_to(_bodies[id].pos))
		var stutter := _role == HorrorRules.Role.SURVIVOR and close < 7.0 and sin(Time.get_ticks_msec() * 0.031) * sin(Time.get_ticks_msec() * 0.0113) > 0.45
		_torch.light_energy = TORCH * (0.12 if stutter else 1.0)
		_torch.visible = _flags & LIGHT != 0 or _light_on and _role == HorrorRules.Role.SURVIVOR and (state != HorrorRules.State.DEAD or dying)
		if in_scene:
			_torch.visible = false
		_veil.visible = _torch.visible and Graphics.level == Graphics.LOW
		(_veil.material_override as ShaderMaterial).set_shader_parameter("shine", _torch.light_energy / TORCH)
	if _knife != null:
		_knife.visible = state == HorrorRules.State.UP and (_role == HorrorRules.Role.SURVIVOR or powers.masked()) and not in_scene
	if _claws != null:
		_claws.visible = state == HorrorRules.State.UP and not powers.masked() and not takedown.hides_claws()
	# The longer the hunt, the darker.
	_environment.ambient_light_energy = lerpf(0.035, 0.006, minf(_clock / DARKEST_SECONDS, 1.0))
	if _role == HorrorRules.Role.WOLF and _kind != HorrorRules.Kind.WOLF:
		# Eyes made for the dark.
		_environment.ambient_light_energy = 0.2 if _kind == HorrorRules.Kind.WITCH else 0.06
	_environment.fog_enabled = true


## Seconds somebody has been held. The word of the catch may come before the state or after it, and who had lost the line
## joins in the middle.
func _since_caught(entry: Dictionary, known: float, delta: float) -> float:
	known = maxf(known, 0.0) + delta
	var real: float = HorrorRules.PIN_SECONDS - entry.left
	return real if not _solo and real - known > 0.5 else known


func _hear(state: int, wolf_near: float) -> void:
	var delta := get_process_delta_time()
	_vocal_wait -= delta
	_pinned_for = _since_caught(_bodies[multiplayer.get_unique_id()], _pinned_for, delta) if state == HorrorRules.State.PINNED else -1.0
	var alive := state != HorrorRules.State.DEAD and state != HorrorRules.State.ESCAPED
	var seen := false
	var near := false
	if alive and _role == HorrorRules.Role.SURVIVOR:
		near = wolf_near < 14.0
		seen = state == HorrorRules.State.PINNED and not takedown.gentle(multiplayer.get_unique_id()) or _hunted()
	elif alive:
		seen = _prey_in_view()
	_music.follow(seen, near, delta, _role == HorrorRules.Role.WOLF)
	var afraid := _role == HorrorRules.Role.SURVIVOR and wolf_near < 9.0 and alive
	if afraid:
		_heart.pitch_scale = lerpf(1.9, 1.0, clampf(wolf_near / 9.0, 0.0, 1.0))
		if not _heart.playing:
			_heart.play()
	elif _heart.playing:
		_heart.stop()


## Smear of motion: outwards from the middle with speed, sideways with a turning head.
func _blur(delta: float, state: int, me: int) -> void:
	var zoom := 0.0
	if _role == HorrorRules.Role.WOLF:
		if _body.is_forced():
			zoom = 0.11
		elif _flags & SPRINT != 0 and _body.velocity.length() > 5.0:
			zoom = 0.035
	else:
		if _flags & SPRINT != 0 and _body.velocity.length() > 4.0:
			zoom = 0.022
		for id: int in _bodies:
			var creature: HorrorCreature = _bodies[id].creature
			if id != me and _bodies[id].role == HorrorRules.Role.WOLF and creature != null \
					and creature.pounce > HorrorCreature.WINDUP and _body.global_position.distance_to(_bodies[id].pos) < 12.0:
				zoom = 0.06
		if state == HorrorRules.State.PINNED and _pinned_for < 0.35 and not takedown.gentle(me):
			zoom = 0.1
	var look := Vector2(_camera.rotation.y, _camera.rotation.x)
	var turn := Vector2(angle_difference(_last_look.x, look.x), look.y - _last_look.y) / maxf(delta, 0.001)
	_last_look = look
	ui.hud.blur_zoom = lerpf(ui.hud.blur_zoom, zoom, 1.0 - exp(-20.0 * delta))
	ui.hud.blur_pan = Vector2(-turn.x, turn.y).limit_length(9.0) * 0.005
	ui.hud.hurt = _hurt / float(HorrorRules.HITS_TO_DIE) if state != HorrorRules.State.DEAD else 0.0


## What the own speed looks like: steps that shake the view, the hands, the rush of a leap.
func _feel_speed(delta: float, state: int) -> void:
	var flat := Vector2(_body.velocity.x, _body.velocity.z).length()
	var up := state == HorrorRules.State.UP
	var leaping := _body.is_forced()
	var sprinting := _flags & SPRINT != 0 and flat > 4.0 and up
	if up and _body.is_on_floor() and not leaping:
		_stride += flat * delta * (1.55 if sprinting else 1.9)
	# The head drops with every footfall, and ducks before a leap.
	var bob := absf(sin(_stride)) * (0.032 if sprinting else 0.012) * clampf(flat / 3.0, 0.0, 1.0)
	_eye_dip = lerpf(_eye_dip, 0.22 if _leap_in >= 0.0 else 0.0, 1.0 - exp(-18.0 * delta))
	# The own leap rises and falls, and a landing close by knocks the view down once.
	var wolf_leap := _role == HorrorRules.Role.WOLF and leaping
	_air_time = _air_time + delta if wolf_leap else 0.0
	_jolt = move_toward(_jolt, 0.0, delta * 0.7)
	_camera.v_offset = bob - _eye_dip - _jolt + (sin(minf(_air_time / POUNCE_SECONDS, 1.0) * PI) * 0.45 if wolf_leap else 0.0)
	_camera.h_offset = sin(_stride) * (0.01 if sprinting else 0.004) * clampf(flat / 3.0, 0.0, 1.0)
	ui.hud.rush = move_toward(ui.hud.rush, 1.0 if leaping and _role == HorrorRules.Role.WOLF else (0.35 if sprinting else 0.0),
			delta * 6.0)
	if _knife != null:
		_knife.move(delta, flat, _stride, sprinting)
	if _claws != null:
		var mauling := false
		for id: int in _bodies:
			var entry: Dictionary = _bodies[id]
			if entry.state == HorrorRules.State.PINNED and _body.global_position.distance_to(entry.pos) < 3.0:
				mauling = true
		var windup := 1.0 - _leap_in / POUNCE_GROWL if _leap_in >= 0.0 else -1.0
		_claws.move(delta, _body.velocity.length(), windup, leaping, mauling)


## Some wolf is looking this way with nothing in between.
func _hunted() -> bool:
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role != HorrorRules.Role.WOLF or id == multiplayer.get_unique_id() or entry.get("quiet", false):
			continue
		var eyes: Vector3 = entry.shown + Vector3.UP * 0.8
		var to := _camera.global_position - eyes
		if to.length() > 17.0 or to.length() > 4.0 and (Basis(Vector3.UP, entry.yaw) * Vector3.FORWARD).dot(to.normalized()) < 0.35:
			continue
		var query := PhysicsRayQueryParameters3D.create(eyes, _camera.global_position, 1)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


## The own eyes, as the wolf, are on somebody still standing.
func _prey_in_view() -> bool:
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		if entry.role == HorrorRules.Role.WOLF or entry.state != HorrorRules.State.UP:
			continue
		var spot: Vector3 = entry.shown + Vector3.UP
		var query := PhysicsRayQueryParameters3D.create(_camera.global_position, spot, 1)
		if _camera.global_position.distance_to(spot) < 17.0 and _camera.is_position_in_frustum(spot) \
				and get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


func _tell_hud(state: int, me: int) -> void:
	var hud: HorrorHud = ui.hud
	hud.objective = "Mühürler: %d" % _seals_left
	if _phase == HorrorRules.Phase.SIREN:
		hud.objective = "SİREN! Kapı açılıyor"
	elif _phase == HorrorRules.Phase.OPEN:
		hud.objective = "KAPI AÇIK"
	var mine: Dictionary = _bodies.get(me, {})
	hud.status = ""
	hud.prompt = ""
	hud.keys = powers.told() if _role == HorrorRules.Role.WOLF and _kind != HorrorRules.Kind.WOLF and state == HorrorRules.State.UP else ""
	if _role == HorrorRules.Role.SURVIVOR and state == HorrorRules.State.UP:
		hud.keys = "Q: adrenalin%s  •  F: fener" % HorrorPowers._wait_text(_skill_wait)
	for id: int in hud.helps:
		if _bodies.has(id):
			hud.helps[id].at = _bodies[id].pos
	hud.progress = 0.0
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hud.status = "Devam için tıkla  •  Esc: çık"
	elif state == HorrorRules.State.PINNED and takedown.gentle(me):
		# Nothing gives it away yet.
		hud.status = ""
	elif state == HorrorRules.State.PINNED:
		hud.status = "YAKALANDIN! Çırpınıyorsun..." if _solo and not _test else "YAKALANDIN! Biri canavara vurmalı  %d sn" % ceili(mine.get("left", 0.0))
	elif state == HorrorRules.State.DOWNED:
		hud.status = "YERDESİN  %d sn" % ceili(mine.left)
		hud.progress = mine.revived
	elif state == HorrorRules.State.DEAD:
		hud._intro = 0.0
		hud.status = "" if _dead_for >= 0.0 and _dead_for < DEATH_SECONDS else "ÖLDÜN  •  Tıkla: başka kaçanı izle"
		hud.helps.clear()
	elif state == HorrorRules.State.ESCAPED:
		hud.status = "KAÇTIN  •  Tıkla: izle"
	elif powers.dragged_by != 0:
		hud.status = "KOL SENİ ÇEKİYOR! Biri kolu kesmeli"
	elif _role == HorrorRules.Role.SURVIVOR:
		for id: int in _bodies:
			var entry: Dictionary = _bodies[id]
			if id != me and entry.state == HorrorRules.State.DOWNED and _body.global_position.distance_to(entry.pos) < 1.8:
				hud.prompt = "E basılı tut: kaldır"
				hud.progress = entry.revived


## Dust and a thud where a wolf pushes off and where it comes down.
func _kick_up(id: int, landing: bool) -> void:
	if not _in_hunt or map == null or not _bodies.has(id):
		return
	var at: Vector3 = _bodies[id].pos
	_play_at("paw", at, 30.0, 9.0 if landing else 5.0)
	# Not into the face of the one it has just seized.
	if _my_state() == HorrorRules.State.PINNED:
		return
	if landing and id != multiplayer.get_unique_id():
		_jolt = maxf(_jolt, 0.2 * clampf(1.0 - _camera.global_position.distance_to(at) / 7.0, 0.0, 1.0))
	var dust := CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	var looks := StandardMaterial3D.new()
	# Unlit and dim: lit by the torch it flared into a white ball.
	looks.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	looks.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	looks.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	looks.vertex_color_use_as_albedo = true
	looks.albedo_texture = HorrorHud._make_smoke()
	puff.material = looks
	dust.mesh = puff
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = 26 if landing else 14
	dust.lifetime = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.3
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.flatness = 0.7
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 2.4
	dust.gravity = Vector3(0, -1.2, 0)
	dust.damping_min = 2.0
	dust.damping_max = 3.5
	var fade := Gradient.new()
	fade.set_color(0, Color(0.12, 0.11, 0.095, 0.22))
	fade.set_color(1, Color(0.12, 0.11, 0.095, 0.0))
	dust.color_ramp = fade
	dust.emitting = false
	add_child(dust)
	dust.global_position = at + Vector3.UP * 0.15
	dust.emitting = true
	get_tree().create_timer(1.2).timeout.connect(dust.queue_free)


func _play_at(sound: String, at: Vector3, reach: float, volume := 0.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = HorrorSounds.get_sound(sound)
	player.max_distance = reach
	player.unit_size = 6.0
	player.volume_db = volume
	player.bus = HorrorSounds.hall()
	# Behind a wall a sound arrives dull and weak.
	var query := PhysicsRayQueryParameters3D.create(_camera.global_position, at + Vector3.UP, 1)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		# The wolf's ears make out far more through a wall.
		var keen := _role == HorrorRules.Role.WOLF
		player.attenuation_filter_cutoff_hz = 1800.0 if keen else 1100.0
		player.volume_db -= 2.5 if keen else 5.0
	add_child(player)
	player.global_position = at + Vector3.UP
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _voice(sound: StringName, volume: float, once := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = HorrorSounds.get_sound(sound)
	player.volume_db = volume
	add_child(player)
	if once:
		player.finished.connect(player.queue_free)
	return player


func _swing() -> void:
	if _knife == null:
		return
	_play_at("swing", _body.global_position, 8.0)
	_knife.slash()

#endregion
