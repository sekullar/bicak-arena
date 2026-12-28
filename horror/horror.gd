extends Node3D
## The horror mode from menu to result. Every player moves their own body; the host alone runs
## HorrorRules and tells the others what happened.

const PORT := 24557
const FIND_PORT := 24558
const VERSION := 1
const MAX_PLAYERS := 8
const QUESTION := "karanlik-muhur?"
const SEAL_COUNT := 4

## Bits of what a body is doing.
const SPRINT := 1
const CROUCH := 2
const LIGHT := 4

const STRIDE := 9
## Render layer of the own hand and knife.
const HAND_LAYER := 1 << 1
const KNIFE_PAUSE := 0.5
const KNIFE_REST := Vector3(0.21, -0.19, -0.42)
const POUNCE_GROWL := 0.3
const POUNCE_SECONDS := 0.45
const POUNCE_SPEED := 14.0
const POUNCE_PAUSE := 4.0
const SKILL_SECONDS := 2.0
const SKILL_PAUSE := 28.0
## After this long the hunt is at its darkest and the wolf at its fastest.
const DARKEST_SECONDS := 480.0
## The dummy player of a solo hunt.
const BOT := 2

var ui := HorrorUI.new()
var map: HorrorMap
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
var _locked := 0.0
var _cooldown := 0.0
var _leap_in := -1.0
var _skill_left := 0.0
var _skill_wait := 0.0
var _using := false
var _watched := 0
var _torch: SpotLight3D
var _knife: Node3D
var _heart: AudioStreamPlayer
var _drone: AudioStreamPlayer
var _tick := 0

# Host only.
var _pounces: Dictionary = {}
var _holding: Dictionary = {}
var _pounce_ready: Dictionary = {}
var _knife_ready: Dictionary = {}
var _cut_wait: Dictionary = {}
var _bot_path: Array[Vector3] = []
var _bot_goal := Vector3.INF
var _bot_think := 0.0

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
	world.environment = _environment
	add_child(world)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.near = 0.03
	_camera.fov = 85.0
	add_child(_camera)
	_camera.current = true
	ui.hud.camera = _camera
	_heart = _voice(&"heart", -4.0)
	_drone = _voice(&"drone", -12.0)

	ui.host_pressed.connect(_host.bind(false))
	ui.solo_pressed.connect(_host.bind(true))
	ui.join_pressed.connect(_join)
	ui.start_pressed.connect(start_hunt)
	ui.back_pressed.connect(_back)
	ui.lobby_pressed.connect(_return_to_lobby)
	multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, VERSION, ui.player_name()))
	multiplayer.connection_failed.connect(_drop.bind("Bağlanılamadı."))
	multiplayer.server_disconnected.connect(_drop.bind("Oyunu kuran ayrıldı."))
	multiplayer.peer_disconnected.connect(_on_gone)
	_search()


func _exit_tree() -> void:
	_close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


#region Menu and lobby

func _host(player_name: String, solo: bool) -> void:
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
	var peer := ENetMultiplayerPeer.new()
	if address.is_empty() or peer.create_client(address, PORT) != OK:
		ui.show_menu("Adres geçersiz.")
		return
	_stop_search()
	multiplayer.multiplayer_peer = peer
	ui.show_menu("Bağlanılıyor...")


@rpc("any_peer", "reliable")
func _hello(version: int, player_name: String) -> void:
	if not _hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse.rpc_id(id, "Oyun sürümleri farklı.")
	elif _in_hunt:
		_refuse.rpc_id(id, "Av başlamış, bitmesini bekle.")
	else:
		var clean := Match.clean_name(player_name)
		_names[id] = clean if not clean.is_empty() else "Oyuncu"
		_show_lobby()


@rpc("authority", "reliable")
func _refuse(reason: String) -> void:
	_drop.call_deferred(reason)


func _show_lobby() -> void:
	if not _hosting:
		return
	_wolves = clampi(_wolves, 0 if _names.size() == 1 else 1, maxi(_names.size() - 1, 1))
	_lobby.rpc(_names.values(), _wolves)


@rpc("authority", "call_local", "reliable")
func _lobby(names: Array, wolves: int) -> void:
	var addresses := LanDiscovery.own_addresses()
	_end_hunt()
	ui.show_lobby(names, _hosting, wolves, "?" if addresses.is_empty() else addresses[0])


func _return_to_lobby() -> void:
	_in_hunt = false
	_show_lobby()


func _on_gone(id: int) -> void:
	if not _hosting:
		return
	_names.erase(id)
	if _in_hunt:
		rules.leave(id)
		_forget.rpc(id)
	else:
		_show_lobby()


@rpc("authority", "call_local", "reliable")
func _forget(id: int) -> void:
	if _bodies.has(id):
		_free_body(_bodies[id])
		_bodies.erase(id)


func _drop(reason: String) -> void:
	_close()
	_end_hunt()
	ui.show_menu(reason)
	_search()


func _back() -> void:
	if _hosting or multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		_drop("")
		return
	_close()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _close() -> void:
	_stop_search()
	_hosting = false
	_names = {}
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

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
	var random := RandomNumberGenerator.new()
	random.randomize()
	var roles := HorrorRules.draw_roles(_names.keys(), wolves, random)
	# Alone as a survivor: a wandering wolf keeps company.
	if _solo and roles[1] == HorrorRules.Role.SURVIVOR:
		roles[BOT] = HorrorRules.Role.WOLF
	# Alone as the wolf: somebody to jump at.
	elif _solo:
		roles[BOT] = HorrorRules.Role.SURVIVOR
	rules = HorrorRules.new(roles, SEAL_COUNT)
	for id: int in roles:
		# The wheel is still turning.
		rules.players[id].safe_until = HorrorUI.SPIN_SECONDS + 4.0
	var places := range(HorrorMap.places("S").size())
	places.shuffle()
	var chosen := PackedInt32Array(places.slice(0, SEAL_COUNT))
	_in_hunt = true
	_pounces.clear()
	_holding.clear()
	_pounce_ready.clear()
	_knife_ready.clear()
	_cut_wait.clear()
	_bot_path.clear()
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
			_begin(role, chosen, spot)
		elif not _solo:
			_begin.rpc_id(id, role, chosen, spot)
	for id: int in roles:
		if not _bodies.has(id):
			var start: Vector3 = HorrorMap.places("P")[1] if roles[id] == HorrorRules.Role.SURVIVOR else wolf_start
			_add_body(id, roles[id], start)


@rpc("authority", "reliable")
func _begin(role: int, chosen: PackedInt32Array, spot: Vector3) -> void:
	_end_hunt()
	_in_hunt = true
	_role = role
	_clock = 0.0
	_phase = 0
	_seals_left = SEAL_COUNT
	_flags = 0
	_light_on = true
	_cooldown = 0.0
	_skill_wait = 0.0
	_skill_left = 0.0
	_leap_in = -1.0
	_using = false
	_watched = 0
	_locked = HorrorUI.SPIN_SECONDS
	map = HorrorMap.new()
	add_child(map)
	map.place_seals(chosen)
	_body = PlayerMotor.new()
	_body.stats = CharacterStats.new()
	_body.stats.max_wall_jumps = 1
	_body.stats.wall_boost = 0.0
	_body.stats.wall_lift = 0.0
	_body.collision_layer = 0
	_body.collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	_body.add_child(shape)
	add_child(_body)
	_body.teleport(spot)
	_yaw = atan2(spot.x, spot.z) if role == HorrorRules.Role.SURVIVOR else 0.0
	_pitch = 0.0
	_add_body(multiplayer.get_unique_id(), role, spot)
	if role == HorrorRules.Role.SURVIVOR:
		_torch = SpotLight3D.new()
		_torch.spot_range = 13.0
		_torch.spot_angle = 31.0
		_torch.spot_angle_attenuation = 0.8
		_torch.light_energy = 3.6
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
		_knife = _make_knife()
		_camera.add_child(_knife)
	else:
		# What little the wolf sees: a dull red around its own nose.
		var sense := OmniLight3D.new()
		sense.omni_range = 5.0
		sense.light_energy = 0.8
		sense.light_color = Color(0.8, 0.35, 0.3)
		sense.name = "Sense"
		_camera.add_child(sense)
	_environment.fog_density = 0.34 if role == HorrorRules.Role.WOLF else 0.11
	ui.hud.clear()
	ui.hud.role = role
	ui.hud.spin(role)
	ui.show_game()
	_drone.play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _end_hunt() -> void:
	_in_hunt = false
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
	_torch = null
	_knife = null
	_heart.stop()
	_drone.stop()
	ui.hud.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _add_body(id: int, role: int, at: Vector3) -> void:
	if _bodies.has(id):
		return
	var entry := {"pos": at, "shown": at, "yaw": 0.0, "flags": 0, "state": 0, "role": role, "left": 0.0,
			"revived": 0.0, "creature": null, "torch": null, "step": 0.0}
	if id != multiplayer.get_unique_id():
		var creature := HorrorCreature.new(role == HorrorRules.Role.WOLF)
		add_child(creature)
		creature.global_position = at
		entry.creature = creature
		if role == HorrorRules.Role.SURVIVOR:
			var torch := SpotLight3D.new()
			torch.spot_range = 9.0
			torch.spot_angle = 24.0
			torch.light_energy = 2.0
			torch.light_color = Color(1.0, 0.93, 0.8)
			torch.position = Vector3(0.2, 1.3, -0.3)
			creature.add_child(torch)
			entry.torch = torch
	_bodies[id] = entry


func _free_body(entry: Dictionary) -> void:
	if entry.creature != null:
		entry.creature.queue_free()

#endregion

#region Own body

func _unhandled_input(event: InputEvent) -> void:
	if not _in_hunt or _body == null:
		return
	if event.is_action_pressed("ui_cancel"):
		# Esc frees the mouse, a second Esc leaves.
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			ui.hud.status = "Çıkmak için bir daha Esc, devam için tıkla"
		else:
			_drop("")
		return
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn: Vector2 = event.screen_relative * LocalPlayer.TURN_PER_PIXEL
		_yaw = wrapf(_yaw - turn.x, -PI, PI)
		_pitch = clampf(_pitch - turn.y, -1.45, 1.45)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F and _role == HorrorRules.Role.SURVIVOR:
			_light_on = not _light_on
		elif event.physical_keycode == KEY_Q and _role == HorrorRules.Role.SURVIVOR and _skill_wait <= 0.0 \
				and _my_state() == HorrorRules.State.UP and not ui.hud.spinning():
			_skill_left = SKILL_SECONDS
			_skill_wait = SKILL_PAUSE


func _click() -> void:
	var state := _my_state()
	if state == HorrorRules.State.DEAD or state == HorrorRules.State.ESCAPED:
		_watched += 1
		return
	if state != HorrorRules.State.UP or ui.hud.spinning() or _cooldown > 0.0:
		return
	if _role == HorrorRules.Role.WOLF:
		_cooldown = POUNCE_PAUSE
		_leap_in = POUNCE_GROWL
		_act.rpc_id(1, "pounce", 0)
	else:
		_cooldown = KNIFE_PAUSE
		_swing()
		_act.rpc_id(1, "knife", 0)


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
	_skill_wait = maxf(_skill_wait - delta, 0.0)
	_skill_left = maxf(_skill_left - delta, 0.0)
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
		stats.run_speed = 4.2 * hunger
		stats.sprint_speed = 8.2 * hunger
	else:
		stats.run_speed = 3.2
		stats.sprint_speed = 5.6
		if crouch:
			stats.run_speed = 1.5
			command.sprint = false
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
	if _leap_in >= 0.0:
		_leap_in -= delta
		if _leap_in < 0.0 and not held:
			_body.force_move(Basis(Vector3.UP, _yaw) * Vector3(0, 0, -POUNCE_SPEED), POUNCE_SECONDS, 0.2)
	_body.simulate(command, delta)
	_flags = 0
	if command.sprint and command.move.y > 0.0:
		_flags |= SPRINT
	if crouch:
		_flags |= CROUCH
	if _light_on and _role == HorrorRules.Role.SURVIVOR and state != HorrorRules.State.DEAD:
		_flags |= LIGHT
	if not mine.is_empty():
		mine.pos = _body.global_position
		mine.yaw = _yaw
		mine.flags = _flags
	var use := free and state == HorrorRules.State.UP and Input.is_physical_key_pressed(KEY_E)
	if use != _using:
		_using = use
		_act.rpc_id(1, "use", int(use))


@rpc("any_peer", "unreliable_ordered")
func _report(at: Vector3, yaw: float, flags: int) -> void:
	if not _hosting or not _in_hunt:
		return
	var entry: Dictionary = _bodies.get(multiplayer.get_remote_sender_id(), {})
	if entry.is_empty() or not (at.is_finite() and is_finite(yaw)) or at.length() > 60.0:
		return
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
			if rules.clock >= _knife_ready.get(id, 0.0) and not rules.is_wolf(id):
				_knife_ready[id] = rules.clock + KNIFE_PAUSE - 0.1
				_stab(id)
		"pounce":
			if rules.is_wolf(id) and rules.clock >= _pounce_ready.get(id, 0.0) \
					and rules.clock >= rules.players[id].stunned_until:
				_leap(id)
		"use":
			_holding[id] = value == 1

#endregion

#region Host: what happens

func _run_rules(delta: float) -> void:
	rules.tick(delta)
	if _solo and _bodies.has(BOT) and rules.is_wolf(BOT):
		_run_bot(delta)
	for id: int in _pounces.keys():
		var window: Vector2 = _pounces[id]
		if rules.clock > window.y or not _bodies.has(id):
			_pounces.erase(id)
		elif rules.clock >= window.x:
			for other: int in _bodies:
				if other != id and _flat_gap(id, other) < 1.4 and rules.can_pin(id, other) and _sees(id, other):
					rules.pin(id, other)
					_pounces.erase(id)
					break
	for id: int in _bodies:
		if rules.state_of(id) != HorrorRules.State.DOWNED:
			continue
		var helper := 0
		for other: int in _holding:
			if _holding[other] and other != id and _bodies.has(other) and not rules.is_wolf(other) \
					and rules.state_of(other) == HorrorRules.State.UP and _flat_gap(other, id) < 1.8:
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
		if rules.is_wolf(id) or rules.state_of(id) != HorrorRules.State.UP or moved < 0.01 or entry.flags & CROUCH != 0:
			continue
		entry.step -= delta
		if entry.step <= 0.0:
			var running: bool = entry.flags & SPRINT != 0
			entry.step = 0.35 if running else 0.6
			_heard(entry.pos, 26.0 if running else 8.0, false, "step")
			if running:
				_tell_wolves("scent", [entry.pos])
	_send_events()


func _send_events() -> void:
	var events := rules.events
	rules.events = []
	for event: Array in events:
		var args := event.slice(1)
		if event[0] == "over":
			var reveal: Array = []
			for id: int in rules.players:
				if _names.has(id):
					reveal.append("%s: %s" % [_names[id], HorrorUI.ROLE_NAMES[rules.players[id].role]])
			args.append(reveal)
		elif event[0] == "chain" and args[2]:
			_heard(_seal_at(args[0]), 200.0, true, "ring")
		elif event[0] == "chain":
			_heard(_seal_at(args[0]), 18.0, false, "chain")
		_event.rpc(event[0], args)


func _stab(id: int) -> void:
	var from: Vector3 = _bodies[id].pos
	var ahead := Basis(Vector3.UP, _bodies[id].yaw) * Vector3.FORWARD
	_event.rpc("swing", [id])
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
		_heard(hit.position, 20.0, false, "chain")


func _leap(id: int) -> void:
	_pounce_ready[id] = rules.clock + POUNCE_PAUSE - 0.2
	_pounces[id] = Vector2(rules.clock + POUNCE_GROWL, rules.clock + POUNCE_GROWL + POUNCE_SECONDS + 0.1)
	_event.rpc("leap", [id])


## A noise at a place: everyone near hears it, and the wolves get its mark.
func _heard(at: Vector3, reach: float, loud: bool, sound: String) -> void:
	_event.rpc("sound", [at, sound, reach])
	for id: int in _bodies:
		if rules.is_wolf(id) and (loud or _bodies[id].pos.distance_to(at) < reach):
			_tell(id, "noise", [at, loud])


func _tell_wolves(what: String, args: Array) -> void:
	for id: int in _bodies:
		if rules.is_wolf(id):
			_tell(id, what, args)


func _tell(id: int, what: String, args: Array) -> void:
	if id == 1:
		_event(what, args)
	elif id == BOT and _solo:
		if what == "noise":
			_bot_goal = args[0]
			_bot_think = 0.0
	elif id in multiplayer.get_peers():
		_event.rpc_id(id, what, args)


func _send_snapshot() -> void:
	# Peer numbers are too large to survive as floats.
	var ids := PackedInt32Array()
	var data := PackedFloat32Array()
	for id: int in _bodies:
		var entry: Dictionary = _bodies[id]
		_read_rules(id, entry)
		ids.append(id)
		data.append_array([entry.pos.x, entry.pos.y, entry.pos.z, entry.yaw, entry.flags, entry.state, entry.role,
				entry.left, entry.revived])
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
	else:
		entry.left = player.left if player.state == HorrorRules.State.DOWNED or player.state == HorrorRules.State.PINNED else 0.0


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
			_add_body(id, int(data[i + 6]), at)
		var entry: Dictionary = _bodies[id]
		if id != multiplayer.get_unique_id():
			entry.pos = at
			entry.yaw = data[i + 3]
			entry.flags = int(data[i + 4])
		entry.state = int(data[i + 5])
		entry.left = data[i + 7]
		entry.revived = data[i + 8]


@rpc("authority", "call_local", "reliable")
func _event(what: String, args: Array) -> void:
	if not _in_hunt or map == null:
		return
	var me := multiplayer.get_unique_id()
	match what:
		"sound":
			_play_at(args[1], args[0], args[2])
		"noise":
			ui.hud.noises.append({"at": args[0] + Vector3.UP, "left": 6.0 if args[1] else 2.5, "loud": args[1]})
		"scent":
			ui.hud.scents.append({"at": args[0] + Vector3.UP * 0.15, "left": 5.0})
		"chain":
			map.show_chains(args[0], args[1])
		"swing":
			if args[0] != me and _bodies.has(args[0]):
				_play_at("swing", _bodies[args[0]].pos, 12.0)
		"leap":
			if _bodies.has(args[0]):
				_play_at("growl", _bodies[args[0]].pos, 28.0)
				_bodies[args[0]]["leaping"] = POUNCE_GROWL + POUNCE_SECONDS
		"siren":
			_voice(&"siren", -8.0, true).play()
		"gate":
			map.open_gate()
		"pin", "downed", "dead":
			var victim: int = args[0]
			if victim == me:
				if what == "pin":
					_voice(&"stinger", 0.0, true).play()
			else:
				# The others learn that somebody was taken, not who or where.
				ui.hud.flash_red()
				_voice(&"scream", -14.0, true).play()
			if what == "dead" and victim == me:
				_holding.erase(me)
		"over":
			_phase = HorrorRules.Phase.OVER
			var won: bool = args[0]
			var out: int = args[1]
			var total: int = args[2]
			var reveal: Array = args[3]
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_end_hunt.call_deferred()
			ui.show_result.call_deferred(won, out, total, reveal, _hosting)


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

#region Host: the wolf of a solo hunt

func _run_bot(delta: float) -> void:
	var wolf: Dictionary = _bodies[BOT]
	var player: Dictionary = rules.players[BOT]
	if rules.clock < HorrorUI.SPIN_SECONDS + 6.0 or player.prey != 0 or rules.clock < player.stunned_until:
		return
	var prey: Dictionary = _bodies[1]
	var gap := _flat_gap(BOT, 1)
	var near := gap < 4.0 and rules.state_of(1) == HorrorRules.State.UP and _sees(BOT, 1)
	if _pounces.has(BOT):
		var ahead := Basis(Vector3.UP, wolf.yaw) * Vector3.FORWARD
		if rules.clock >= _pounces[BOT].x:
			wolf.pos += ahead * POUNCE_SPEED * delta if gap > 0.8 else Vector3.ZERO
		return
	if near and rules.clock >= _pounce_ready.get(BOT, 0.0):
		wolf.yaw = atan2(wolf.pos.x - prey.pos.x, wolf.pos.z - prey.pos.z)
		_leap(BOT)
		return
	_bot_think -= delta
	if _bot_think <= 0.0 or _bot_path.is_empty():
		_bot_think = 4.0
		if _bot_goal == Vector3.INF:
			var spots := HorrorMap.places(".")
			_bot_goal = spots.pick_random()
		_bot_path = _way(wolf.pos, _bot_goal)
		if _bot_path.is_empty():
			_bot_goal = Vector3.INF
			return
	var next: Vector3 = _bot_path[0]
	var way := next - wolf.pos as Vector3
	way.y = 0.0
	if way.length() < 0.3:
		_bot_path.remove_at(0)
		if _bot_path.is_empty():
			_bot_goal = Vector3.INF
		return
	var speed := 5.2 if _bot_goal.distance_to(wolf.pos) > 6.0 else 3.0
	wolf.pos += way.normalized() * speed * delta
	wolf.yaw = atan2(-way.x, -way.z)


## Cell by cell through the corridors.
func _way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var width := HorrorMap.PLAN[0].length()
	var height := HorrorMap.PLAN.size()
	var cell := func(at: Vector3) -> Vector2i:
		return Vector2i(clampi(roundi(at.x / HorrorMap.CELL) + width / 2, 0, width - 1),
				clampi(roundi(at.z / HorrorMap.CELL) + height / 2, 0, height - 1))
	var start: Vector2i = cell.call(from)
	var goal: Vector2i = cell.call(to)
	var came := {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty() and not came.has(goal):
		var at: Vector2i = queue.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if next.x >= 0 and next.y >= 0 and next.x < width and next.y < height and not came.has(next) \
					and HorrorMap.PLAN[next.y][next.x] not in "#GE":
				came[next] = at
				queue.append(next)
	var path: Array[Vector3] = []
	if not came.has(goal):
		return path
	var at := goal
	while at != start:
		path.push_front(HorrorMap.place(at.x, at.y))
		at = came[at]
	return path

#endregion

#region What is seen and heard

func _process(delta: float) -> void:
	_look_around(delta)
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
		if entry.role == HorrorRules.Role.WOLF and id != me:
			wolf_near = minf(wolf_near, _body.global_position.distance_to(entry.pos))
		var creature: HorrorCreature = entry.creature
		if creature == null:
			continue
		var before: Vector3 = entry.shown
		entry.shown = before.lerp(entry.pos, 1.0 - exp(-18.0 * delta)) if before.distance_to(entry.pos) < 3.0 else entry.pos
		creature.global_position.x = entry.shown.x
		creature.global_position.z = entry.shown.z
		creature.rotation.y = lerp_angle(creature.rotation.y, entry.yaw, 1.0 - exp(-14.0 * delta))
		creature.speed = lerpf(creature.speed, Vector2(entry.shown.x - before.x, entry.shown.z - before.z).length() / maxf(delta, 0.001), 0.2)
		creature.crouched = entry.flags & CROUCH != 0
		creature.prone = entry.state == HorrorRules.State.DOWNED or entry.state == HorrorRules.State.DEAD \
				or entry.state == HorrorRules.State.PINNED
		entry["leaping"] = maxf(entry.get("leaping", 0.0) - delta, 0.0)
		creature.leaping = 1.0 if entry.leaping > 0.0 and entry.leaping < POUNCE_SECONDS else (0.6 if entry.role == HorrorRules.Role.WOLF and entry.left > 0.0 else 0.0)
		creature.visible = entry.state != HorrorRules.State.ESCAPED
		if entry.torch != null:
			entry.torch.visible = entry.flags & LIGHT != 0 and not creature.prone
	_see(delta, state, me)
	_hear(state, wolf_near)
	_tell_hud(state, me)


func _see(delta: float, state: int, me: int) -> void:
	var eye := 1.62 if _role == HorrorRules.Role.SURVIVOR else 1.15
	if _flags & CROUCH != 0:
		eye = 1.0
	if state == HorrorRules.State.DOWNED:
		eye = 0.45
	elif state == HorrorRules.State.PINNED:
		eye = 0.3
	var at := _body.get_global_transform_interpolated().origin
	var yaw := _yaw
	var pitch := _pitch
	if state == HorrorRules.State.DEAD or state == HorrorRules.State.ESCAPED:
		var living: Array = _bodies.keys().filter(func(id: int) -> bool:
			return id != me and _bodies[id].role == HorrorRules.Role.SURVIVOR and _bodies[id].state < HorrorRules.State.DEAD)
		if not living.is_empty():
			var seen: Dictionary = _bodies[living[_watched % living.size()]]
			at = seen.shown + Basis(Vector3.UP, seen.yaw) * Vector3(0.0, 0.3, 1.6)
			yaw = seen.yaw
	var height := lerpf(_camera.position.y - at.y, eye, 1.0 - exp(-10.0 * delta))
	_camera.position = at + Vector3.UP * clampf(height, 0.2, 2.2)
	var shake := Vector3.ZERO
	if state == HorrorRules.State.PINNED:
		shake = Vector3(randf_range(-0.06, 0.06), randf_range(-0.06, 0.06), randf_range(-0.1, 0.1))
		pitch = 0.5
	_camera.rotation = Vector3(pitch, yaw, 0.0) + shake
	if _torch != null:
		_torch.visible = _flags & LIGHT != 0 or _light_on and state != HorrorRules.State.DEAD
	if _knife != null:
		_knife.visible = state == HorrorRules.State.UP
	# The longer the hunt, the darker.
	_environment.ambient_light_energy = lerpf(0.09, 0.02, minf(_clock / DARKEST_SECONDS, 1.0))


func _hear(state: int, wolf_near: float) -> void:
	var afraid := _role == HorrorRules.Role.SURVIVOR and wolf_near < 12.0 and state != HorrorRules.State.DEAD
	if afraid:
		_heart.pitch_scale = lerpf(1.9, 1.0, clampf(wolf_near / 12.0, 0.0, 1.0))
		if not _heart.playing:
			_heart.play()
	elif _heart.playing:
		_heart.stop()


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
	hud.progress = 0.0
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hud.status = "Devam için tıkla  •  Esc: çık"
	elif state == HorrorRules.State.PINNED:
		hud.status = "YAKALANDIN! Biri kurda vurmalı"
	elif state == HorrorRules.State.DOWNED:
		hud.status = "YERDESİN  %d sn" % ceili(mine.left)
		hud.progress = mine.revived
	elif state == HorrorRules.State.DEAD:
		hud.status = "ÖLDÜN  •  Tıkla: başka kaçanı izle"
	elif state == HorrorRules.State.ESCAPED:
		hud.status = "KAÇTIN  •  Tıkla: izle"
	elif _role == HorrorRules.Role.SURVIVOR:
		for id: int in _bodies:
			var entry: Dictionary = _bodies[id]
			if id != me and entry.state == HorrorRules.State.DOWNED and _body.global_position.distance_to(entry.pos) < 1.8:
				hud.prompt = "E basılı tut: kaldır"
				hud.progress = entry.revived
		if _skill_wait <= 0.0:
			if hud.prompt.is_empty() and _clock < 20.0:
				hud.prompt = "Q: adrenalin  •  F: fener"


func _play_at(sound: String, at: Vector3, reach: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = HorrorSounds.get_sound(sound)
	player.max_distance = reach
	player.unit_size = 6.0
	add_child(player)
	player.global_position = at + Vector3.UP
	player.finished.connect(player.queue_free)
	player.play()


func _voice(sound: StringName, volume: float, once := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = HorrorSounds.get_sound(sound)
	player.volume_db = volume
	add_child(player)
	if once:
		player.finished.connect(player.queue_free)
	return player


## A gloved fist and forearm with a short blade, built from simple shapes.
func _make_knife() -> Node3D:
	var knife := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.5, 0.5, 0.52)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var grip := StandardMaterial3D.new()
	grip.albedo_color = Color(0.05, 0.035, 0.025)
	grip.roughness = 0.9
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color(0.055, 0.052, 0.045)
	glove.roughness = 0.8
	var sleeve := StandardMaterial3D.new()
	sleeve.albedo_color = Color(0.06, 0.07, 0.05)
	sleeve.roughness = 1.0
	var blade := PrismMesh.new()
	blade.size = Vector3(0.042, 0.22, 0.008)
	# Tip ahead, the flat of the blade upright.
	_part(knife, blade, steel, Vector3(0, 0.004, -0.175), Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT).get_euler())
	var handle := CylinderMesh.new()
	handle.top_radius = 0.018
	handle.bottom_radius = 0.02
	handle.height = 0.14
	_part(knife, handle, grip, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var guard := BoxMesh.new()
	guard.size = Vector3(0.02, 0.07, 0.014)
	_part(knife, guard, steel, Vector3(0, 0, -0.068), Vector3.ZERO)
	for i in 4:
		var finger := CapsuleMesh.new()
		finger.radius = 0.0135
		finger.height = 0.078
		_part(knife, finger, glove, Vector3(-0.004, -0.008, -0.042 + i * 0.028), Vector3(0, 0, 0.9))
	var palm := SphereMesh.new()
	palm.radius = 0.038
	palm.height = 0.1
	_part(knife, palm, glove, Vector3(0.022, -0.008, 0.0), Vector3(PI / 2, 0, 0))
	var arm := CapsuleMesh.new()
	arm.radius = 0.042
	arm.height = 0.36
	_part(knife, arm, sleeve, Vector3(0.085, -0.075, 0.17), Vector3(PI / 2 + 0.36, 0.32, 0))
	knife.position = KNIFE_REST
	return knife


func _part(to: Node3D, mesh: Mesh, material: Material, at: Vector3, turn: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation = turn
	part.layers = HAND_LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(part)


func _swing() -> void:
	if _knife == null:
		return
	_play_at("swing", _body.global_position, 8.0)
	var tween := _knife.create_tween()
	tween.tween_property(_knife, "rotation", Vector3(0.3, 0.9, -0.6), 0.07)
	tween.parallel().tween_property(_knife, "position", Vector3(0.02, -0.14, -0.55), 0.09)
	tween.tween_property(_knife, "rotation", Vector3.ZERO, 0.25)
	tween.parallel().tween_property(_knife, "position", KNIFE_REST, 0.25)

#endregion
