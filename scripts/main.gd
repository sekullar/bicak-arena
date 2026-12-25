extends Node3D
## Application flow: menu, connecting, playing and leaving.

const PORT := 24555
const CONNECT_TIMEOUT := 8.0
const PRACTICE_BOTS := 3
## After a broken connection the game tries to get back in for this long.
const RETRY_SECONDS := 25.0
const RETRY_PAUSE := 1.0
const LINE_REPORT_SECONDS := 10.0

var _player_name := ""
var _character := 0
var _connecting_left := 0.0
var _respawn_left := 0.0
var _host_name := ""
var _lan := LanDiscovery.new()
var _lobby := LobbyBanner.new()
var _help := HelpPanel.new()
var _updater := Updater.new()
var _tools := DevTools.new()
var _own_address := ""
var _address := ""
var _retry_left := 0.0
var _retry_pause := 0.0
var _line_report := 0.0

@onready var _match: Match = $Match
@onready var _local: LocalPlayer = $LocalPlayer
@onready var _camera: Camera3D = $Camera
@onready var _menu: Control = $Menus/MainMenu
@onready var _pause: Control = $Menus/Pause
@onready var _hud: CanvasLayer = $Hud


func _ready() -> void:
	_menu.host_requested.connect(_on_host_requested)
	_menu.join_requested.connect(_on_join_requested)
	_menu.practice_requested.connect(_on_practice_requested)
	_menu.quit_requested.connect(get_tree().quit)
	$Menus/Pause/Box/Resume.pressed.connect(_set_paused.bind(false))
	_prepare_sensitivity()
	_show_voice_volume()
	$Menus/Pause/Box/Voice.value_changed.connect(func(value: float) -> void:
		$VoiceLines.volume = value
		$VoiceLines.save()
		_show_voice_volume())
	$Menus/Pause/Box/Announcer.value_changed.connect(func(value: float) -> void:
		$Announcer.volume = value
		$Announcer.save()
		$Announcer.play_sample()
		_show_voice_volume())
	$Menus/Pause/Box/Music.value_changed.connect(func(value: float) -> void:
		$Music.volume = value
		$Music.save()
		_show_voice_volume())
	$Menus/Pause/Box/Shake.value_changed.connect(func(value: float) -> void:
		Graphics.shake = value
		Graphics.save()
		_show_voice_volume())
	$Menus/Pause/Box/OwnAudio.pressed.connect(OwnAudio.open_folder)
	$Story.awarded.connect(_hud.podium.show_awards)
	$Menus/Pause/Box/Leave.pressed.connect(_leave.bind("", false))

	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_no_connection)
	multiplayer.server_disconnected.connect(_on_host_lost)

	_lan.name = "LanDiscovery"
	_lan.describe = _describe_game
	add_child(_lan)
	_hud.add_child(_lobby)
	_updater.may_restart = func() -> bool: return _menu.visible and _connecting_left <= 0.0 and _retry_left <= 0.0
	add_child(_updater)
	_hud.add_child(_help)
	_tools.match_ = _match
	_tools.local = _local
	_tools.abilities = $Abilities
	_tools.first_person = _camera
	_tools.hud = _hud
	$Hints.add_child(_tools)
	_lan.games_changed.connect(_menu.set_lan_games)
	_match.registered.connect(_on_registered)
	_match.rejected.connect(func(reason: String) -> void: _leave(reason, true))
	_match.roster_changed.connect(_refresh_scores)
	_match.fighter_damaged.connect(_on_fighter_damaged)
	_match.shield_changed.connect(_on_shield_changed)
	_match.health_changed.connect(func(fighter: Fighter) -> void:
		if fighter == _match.local_fighter():
			_show_own_status(fighter))
	_match.fighter_died.connect(_on_fighter_died)
	_match.fighter_respawned.connect(_on_fighter_respawned)
	_leave("", false)
	if OS.is_debug_build():
		_apply_debug_arguments()


## A slider to try out and a number to type in; both always show the same.
func _prepare_sensitivity() -> void:
	var slider: HSlider = $Menus/Pause/Box/SensitivityRow/Slider
	slider.min_value = LocalPlayer.SENSITIVITY_RANGE.x
	slider.max_value = LocalPlayer.SENSITIVITY_RANGE.y
	slider.step = 0.01
	# Fine steps where most people play.
	slider.exp_edit = true
	slider.value = _local.sensitivity
	slider.share($Menus/Pause/Box/SensitivityRow/Number)
	slider.value_changed.connect(func(value: float) -> void:
		_local.set_sensitivity(value)
		_local.save_settings())


func _show_voice_volume() -> void:
	$Menus/Pause/Box/Shake.set_value_no_signal(Graphics.shake)
	$Menus/Pause/Box/ShakeLabel.text = "Sarsıntı: %s" % ("kapalı" if Graphics.shake < 0.01 else "%%%d" % roundi(Graphics.shake * 100.0))
	var volume: float = $VoiceLines.volume
	$Menus/Pause/Box/Voice.set_value_no_signal(volume)
	$Menus/Pause/Box/VoiceLabel.text = "Laflar: %s" % ("kapalı" if volume < 0.01 else "%%%d" % roundi(volume * 100.0))
	var announcer: float = $Announcer.volume
	$Menus/Pause/Box/Announcer.set_value_no_signal(announcer)
	$Menus/Pause/Box/AnnouncerLabel.text = "Anons: %s" % ("kapalı" if announcer < 0.01 else "%%%d" % roundi(announcer * 100.0))
	var music: float = $Music.volume
	$Menus/Pause/Box/Music.set_value_no_signal(music)
	$Menus/Pause/Box/MusicLabel.text = "Müzik: %s" % ("kapalı" if music < 0.01 else "%%%d" % roundi(music * 100.0))


func _process(delta: float) -> void:
	if _connecting_left > 0.0:
		_connecting_left -= delta
		if _connecting_left <= 0.0:
			_on_no_connection()
	if _retry_left > 0.0:
		_retry(delta)
	_report_line(delta)
	var me := _match.local_fighter()
	if me == null:
		return
	if _help.visible and (_match.over or _pause.visible or not Input.is_action_pressed("show_help")):
		_help.hide()
	$Hints/MapName.visible = not _help.visible
	_hud.set_time_left(0.0 if _match.over else _match.time_left)
	if _match.warmup:
		_lobby.show_waiting(_match.fighters.size(), multiplayer.is_server(), _own_address,
				"%d öldürme kazanır  •  %d dakika" % [_match.kills_to_win, roundi(_match.time_left / 60.0)])
	else:
		_lobby.update_started(delta)
	if _match.over:
		_hud.hide_respawn()
		_hud.show_match_end(_match.winner_name, maxf(_match.time_left, 0.0))
		if not _hud.podium.visible:
			_hud.podium.open(_match.ranking())
			$Hints.hide()
		# The host counts the break down itself, clients follow locally.
		if not multiplayer.is_server():
			_match.time_left -= delta
	else:
		_hud.podium.close()
		$Hints.show()
		_hud.hide_match_end()
		if not me.alive:
			_respawn_left = maxf(_respawn_left - delta, 0.0)
			_hud.show_respawn(_respawn_left)


func _unhandled_input(event: InputEvent) -> void:
	if _match.local_fighter() == null:
		return
	if event.is_action_pressed("release_mouse"):
		_set_paused(not _pause.visible)
	elif event.is_action_pressed("start_match"):
		_match.begin()
	elif event.is_action_pressed("scoreboard"):
		_hud.set_scoreboard_visible(true)
	elif event.is_action_pressed("show_help"):
		if not _match.over and not _pause.visible and not event.is_echo():
			_help.open(_match.local_fighter().character, $Abilities.combos.enabled)
	elif event.is_action_released("scoreboard"):
		_hud.set_scoreboard_visible(false)
	elif event.is_action_pressed("swap_character"):
		_character = (_character + 1) % Match.CHARACTERS.size()
		_match.request_character(_character)
		_show_next_character()


#region Session

func _on_host_requested(player_name: String, character: int, map := 0) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, Match.MAX_PLAYERS - 1) != OK:
		_menu.show_message("Oyun kurulamadı. %d portu kullanımda olabilir." % PORT, true)
		return
	multiplayer.multiplayer_peer = peer
	_character = character
	_host_name = player_name
	$Abilities.combos.enabled = _menu.combos_on
	_match.kills_to_win = _menu.kills_to_win()
	_match.match_seconds = _menu.match_minutes() * 60.0
	$Abilities.dev_mode = false
	_match.start_host(player_name, character, 0, map, true)
	_lan.start_hosting()
	_show_own_address()


func _describe_game() -> Dictionary:
	if not _match.active:
		return {}
	return {"name": _host_name, "map": _match.arena.map_index, "players": _match.fighters.size(),
			"max": Match.MAX_PLAYERS}


## Fallback for friends whose list stays empty.
func _show_own_address() -> void:
	var addresses := LanDiscovery.own_addresses()
	_own_address = "" if addresses.is_empty() else addresses[0]
	$Menus/Pause/Box/Address.text = "" if addresses.is_empty() else \
			"Aynı ağdakiler oyunu menüde görür.\nGörünmezse adresin: %s" % _own_address


func _on_practice_requested(player_name: String, character: int, map := 0) -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_character = character
	$Abilities.combos.enabled = _menu.combos_on
	_match.kills_to_win = _menu.kills_to_win()
	_match.match_seconds = _menu.match_minutes() * 60.0
	$Abilities.dev_mode = true
	_match.start_host(player_name, character, PRACTICE_BOTS, map)


func _on_join_requested(player_name: String, character: int, address: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	if address.strip_edges().is_empty() or peer.create_client(address.strip_edges(), PORT) != OK:
		_menu.show_message("Adres geçersiz.", true)
		return
	multiplayer.multiplayer_peer = peer
	_player_name = player_name
	_address = address
	_character = character
	_connecting_left = CONNECT_TIMEOUT
	_menu.set_busy(true)
	_menu.show_message("Bağlantı koptu, geri giriliyor..." if _retry_left > 0.0 else "Bağlanılıyor...", false)


func _on_connected() -> void:
	_match.join(_player_name, _character)


func _on_no_connection() -> void:
	if _retry_left > 0.0:
		_connecting_left = 0.0
		_drop_peer.call_deferred(multiplayer.multiplayer_peer)
		_retry_pause = RETRY_PAUSE
		return
	_leave("Bağlanılamadı. Aynı Wi-Fi'da mısınız? Oyunu kuran, güvenlik duvarında Godot'ya izin vermeli.", true)


## The host left, or the Wi-Fi was gone for too long. Trying again tells which.
func _on_host_lost() -> void:
	print("NET line to the host lost, %s" % Time.get_time_string_from_system())
	var was_playing := _match.active
	_leave("Bağlantı koptu, geri giriliyor...", false)
	if was_playing:
		_retry_left = RETRY_SECONDS
		_retry_pause = RETRY_PAUSE
		_menu.set_busy(true)


func _retry(delta: float) -> void:
	_retry_left -= delta
	if _retry_left <= 0.0:
		_leave("Bağlantı koptu. Oyunu kuran çıkmış ya da Wi-Fi kesilmiş olabilir.", true)
		return
	if _connecting_left > 0.0:
		return
	_retry_pause -= delta
	if _retry_pause <= 0.0:
		_on_join_requested(_player_name, _character, _address)


## Quality of every line goes to the log, to understand lost connections.
func _report_line(delta: float) -> void:
	_line_report += delta
	var network := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if _line_report < LINE_REPORT_SECONDS or network == null or not _match.active:
		return
	_line_report = 0.0
	for id: int in (multiplayer.get_peers() if multiplayer.is_server() else PackedInt32Array([1])):
		var line := network.get_peer(id)
		if line != null:
			print("NET %s peer %d: %d ms, loss %.1f%%" % [Time.get_time_string_from_system(), id,
					line.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME),
					line.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) * 100.0 / ENetPacketPeer.PACKET_LOSS_SCALE])


func _on_registered() -> void:
	_connecting_left = 0.0
	_retry_left = 0.0
	_menu.set_busy(false)
	_menu.hide()
	_hud.show()
	$Hints.show()
	_hud.hide_respawn()
	_hud.hide_match_end()
	var me := _match.local_fighter()
	_local.attach(me)
	_show_own_status(me)
	_refresh_scores()
	_show_map_name()
	HighFx.warm_up(_match, me.global_position - me.global_position.normalized() * 5.0 + Vector3.DOWN * 7.0)
	_set_paused(false)
	if not multiplayer.is_server() or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_lan.stop()
		$Menus/Pause/Box/Address.text = ""


## Back to the menu, from any state.
func _leave(message: String, is_error: bool) -> void:
	_connecting_left = 0.0
	_retry_left = 0.0
	_local.detach()
	_lobby.clear()
	_match.stop()
	_hud.podium.close()
	_help.hide()
	# Dropping the peer inside its own signal is not safe.
	_drop_peer.call_deferred(multiplayer.multiplayer_peer)
	_hud.hide()
	$Hints.hide()
	_pause.hide()
	_lan.start_searching()
	_menu.show()
	_menu.set_busy(false)
	_menu.show_message(message, is_error)
	_camera.position = Vector3(26, 16, 26)
	_camera.look_at(Vector3(0, 1, 0))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _drop_peer(peer: MultiplayerPeer) -> void:
	if peer == null or peer is OfflineMultiplayerPeer:
		return
	peer.close()
	# A new session may already have started with another peer.
	if multiplayer.multiplayer_peer == peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _set_paused(on: bool) -> void:
	_pause.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

#endregion

#region HUD

func _show_map_name() -> void:
	var info: Dictionary = MapList.MAPS[_match.arena.map_index]
	var label: Label = $Hints/MapName
	label.text = info.name
	label.modulate = Color(info.color).lightened(0.25)
	var tween := label.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.8)


func _show_own_status(me: Fighter) -> void:
	_hud.set_character(me.stats.display_name, me.stats.color)
	_hud.set_health(me.health, me.stats.max_health)
	_hud.set_shield(me.shield)
	_show_next_character()


func _show_next_character() -> void:
	var me := _match.local_fighter()
	var next := Match.CHARACTERS[_character]
	$Hints/NextCharacter.text = "" if me == null or me.character == _character \
			else "Sonraki doğuşta: %s" % next.display_name


func _refresh_scores() -> void:
	var me := _match.local_fighter()
	var rows := []
	for fighter in _match.ranking():
		rows.append({"name": fighter.player_name, "kills": fighter.kills,
				"deaths": fighter.deaths, "is_self": fighter == me})
	_hud.set_scores(rows)


func _on_fighter_damaged(victim: Fighter, attacker: Fighter, _impulse: Vector3) -> void:
	var me := _match.local_fighter()
	if me == null:
		return
	if victim == me:
		_hud.set_health(me.health, me.stats.max_health)
		_hud.set_shield(me.shield)
		if attacker != null:
			_hud.show_damage(_local.angle_to(attacker.global_position))
	elif attacker == me:
		_hud.show_hit_marker(victim.health == 0)


func _on_shield_changed(fighter: Fighter) -> void:
	if fighter == _match.local_fighter():
		_hud.set_shield(fighter.shield)


func _on_fighter_died(victim: Fighter, attacker: Fighter) -> void:
	_hud.add_kill(attacker.player_name if attacker != null else "Boşluk", victim.player_name)
	if victim == _match.local_fighter():
		_respawn_left = Match.RESPAWN_SECONDS
		if attacker == null or attacker == victim:
			_hud.show_killer("", "Boşluğa düştün" if victim.death_cause == Match.FELL else victim.death_cause)
		else:
			_hud.show_killer("%s (%s)" % [attacker.player_name, attacker.stats.display_name], "%s  •  %d canı kaldı" % [
					"Boşluğa attı" if victim.death_cause == Match.FELL else victim.death_cause, attacker.health])


func _on_fighter_respawned(fighter: Fighter) -> void:
	if fighter == _match.local_fighter():
		_hud.hide_respawn()
		_show_own_status(fighter)

#endregion

#region Debug

## Command line used by tests, after `--`:
## --host | --join=ADDRESS | --practice, --name=X, --character=N, --autopilot, --start=N, --seconds=N
func _apply_debug_arguments() -> void:
	var options := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	if options.is_empty():
		return
	if options.has("autopilot"):
		_local.autopilot = BotBrain.new()
	var player_name: String = options.get("name", "Test")
	var character := int(options.get("character", "0"))
	var map := int(options.get("map", "0"))
	if options.has("host"):
		_on_host_requested(player_name, character, map)
	elif options.has("practice"):
		_on_practice_requested(player_name, character, map)
	elif options.has("join"):
		_on_join_requested(player_name, character, options["join"])
	# Tests have nobody to press the start key.
	if options.has("start"):
		get_tree().create_timer(float(options["start"])).timeout.connect(_match.begin)
	if options.has("seconds"):
		get_tree().create_timer(float(options["seconds"])).timeout.connect(_report_and_quit)


func _report_and_quit() -> void:
	print("MAP ", _match.arena.map_index)
	# Freeze combat first on the host so that every peer reports the same score.
	if multiplayer.is_server():
		_match.over = true
		await get_tree().create_timer(2.0).timeout
	for fighter in _match.ranking():
		print("SCORE %s kills=%d deaths=%d health=%d alive=%s" % [fighter.player_name,
				fighter.kills, fighter.deaths, fighter.health, fighter.alive])
	get_tree().quit()

#endregion
