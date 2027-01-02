extends Node3D
## Application flow: menu, connecting, playing and leaving.

const PORT := 24555
const CONNECT_TIMEOUT := 8.0
## After a broken connection the game tries to get back in for this long.
const RETRY_SECONDS := 25.0
const RETRY_PAUSE := 1.0
const LINE_REPORT_SECONDS := 10.0
## The blow that ends a match is seen slowly before the results cover it: seconds on the wall clock, and the speed.
const FINALE_SECONDS := 1.6
const FINALE_SPEED := 0.28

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
var _notice := Notice.new()
var _own_address := ""
var _address := ""
var _retry_left := 0.0
var _retry_pause := 0.0
var _line_report := 0.0
var _finale_left := 0.0
## Time of the last kill on the clock of the match.
var _killed_at := -10.0
var _was_over := false
var _styles := StyleFeed.new()

@onready var _match: Match = $Match
@onready var _local: LocalPlayer = $LocalPlayer
@onready var _camera: Camera3D = $Camera
@onready var _menu: Control = $Menus/MainMenu
@onready var _pause: PauseMenu = $Menus/Pause
@onready var _hud: CanvasLayer = $Hud


func _ready() -> void:
	add_child(Warmup.new())
	_menu.host_requested.connect(func(player_name: String, character: int, map: int) -> void:
		_cover(map, _on_host_requested.bind(player_name, character, map)))
	_menu.join_requested.connect(_on_join_requested)
	_menu.practice_requested.connect(func(player_name: String, character: int, map: int) -> void:
		_cover(map, _on_practice_requested.bind(player_name, character, map)))
	_menu.quit_requested.connect(Graphics.leave_game)
	_pause.resumed.connect(_close_pause)
	_menu.settings_requested.connect(func() -> void:
		_pause.set_place("AYARLAR", "")
		_pause.open(false)
		_menu.cover(true))
	_pause.left.connect(_leave.bind("", false))
	_pause.sliders.Sensitivity.value = _local.sensitivity
	_pause.sliders.Sensitivity.value_changed.connect(func(value: float) -> void:
		_local.set_sensitivity(value)
		_local.save_settings())
	_show_shares()
	_pause.sliders.Voice.value_changed.connect(func(value: float) -> void:
		$VoiceLines.volume = value
		$VoiceLines.save()
		_show_shares())
	_pause.sliders.Announcer.value_changed.connect(func(value: float) -> void:
		$Announcer.volume = value
		$Announcer.save()
		$Announcer.play_sample()
		_show_shares())
	_pause.sliders.Music.value_changed.connect(func(value: float) -> void:
		$Music.volume = value
		$Music.save()
		_show_shares())
	_pause.sliders.Shake.value_changed.connect(func(value: float) -> void:
		Graphics.shake = value
		Graphics.save()
		_show_shares())
	$Story.awarded.connect(_hud.podium.show_awards)

	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_no_connection)
	multiplayer.server_disconnected.connect(_on_host_lost)
	multiplayer.peer_connected.connect(func(id: int) -> void: LanDiscovery.be_patient(multiplayer.multiplayer_peer, id))

	_lan.name = "LanDiscovery"
	_lan.describe = _describe_game
	add_child(_lan)
	_hud.add_child(_lobby)
	_hud.add_child(_notice)
	_pause.admin.match_ = _match
	_updater.may_restart = func() -> bool: return _menu.visible and _connecting_left <= 0.0 and _retry_left <= 0.0
	add_child(_updater)
	_hud.add_child(_help)
	_hud.companions.append($Hints/AbilityBar)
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
	_match.referee.caught.connect(func(fighter: Fighter) -> void:
		_notice.say("%s hile deniyor, %s  •  Yönetim: F5" % [fighter.player_name, "eşek oldu" if fighter.donkey else "engellendi"], 6.0))
	_match.referee.cursed.connect(_on_cursed)
	_styles.watch(_match.rewards)
	_match.parry.turned_away.connect(_styles.show_parry)
	# The next match can start at once, so nothing of the last one may stay on the screen.
	_match.match_restarted.connect(func() -> void:
		_styles.clear()
		$Announcer.clear()
		_hud.clear_kill_feed())
	add_child(_styles)
	_match.rewards.votes_changed.connect(func(voted: int, needed: int) -> void: _hud.set_votes(voted, needed))
	_match.fighter_transformed.connect(func(fighter: Fighter) -> void:
		if fighter == _match.local_fighter():
			_show_own_status(fighter))
	Graphics.performance.watch(_match, $Abilities)
	_leave("", false)
	if OS.is_debug_build():
		_apply_debug_arguments()


func _show_shares() -> void:
	_pause.show_share("Shake", Graphics.shake)
	_pause.show_share("Voice", $VoiceLines.volume)
	_pause.show_share("Announcer", $Announcer.volume)
	_pause.show_share("Music", $Music.volume)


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
	_hud.follow_view(delta, _local.look(), me.velocity.y, _local.tremble())
	_hud.set_time_left(0.0 if _match.over else _match.time_left)
	if _match.warmup:
		_lobby.show_waiting(_match.people(), multiplayer.is_server(), _own_address,
				"%s  •  %d dakika" % ["Silah yarışı: her öldürmede sıradaki karakter" if _match.mode == Match.Mode.RACE
				else "%d öldürme kazanır" % _match.kills_to_win, roundi(_match.time_left / 60.0)])
	else:
		_lobby.update_started(delta)
	if _match.over and not _was_over and _match.clock() - _killed_at < 0.4:
		_finale_left = FINALE_SECONDS
	_was_over = _match.over
	_run_finale(delta)
	if _match.over and _finale_left <= 0.0:
		_hud.hide_respawn()
		_hud.show_match_end(_match.winner_name, maxf(_match.time_left, 0.0))
		if not _hud.podium.visible:
			_hud.podium.open(_match.ranking())
			$Hints.hide()
	elif not _match.over:
		_hud.podium.close()
		$Hints.visible = not _pause.visible
		_hud.hide_match_end()
		if not me.alive:
			_respawn_left = maxf(_respawn_left - delta, 0.0)
			_hud.show_respawn(_respawn_left)


## Only the picture of this player: the rules stand still by then.
func _run_finale(delta: float) -> void:
	# The host counts the break down itself, clients follow locally.
	if _match.over and not multiplayer.is_server():
		_match.time_left -= delta
	if _finale_left <= 0.0:
		return
	_finale_left -= delta / Engine.time_scale
	if not _match.over:
		_finale_left = 0.0
	Engine.time_scale = FINALE_SPEED if _finale_left > 0.0 else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if _match.local_fighter() == null:
		if _pause.visible and event.is_action_pressed("ui_cancel"):
			_close_pause()
		return
	if event.is_action_pressed("release_mouse"):
		_set_paused(not _pause.visible)
	elif event.is_action_pressed("admin_page") and multiplayer.is_server() and not event.is_echo():
		var closing: bool = _pause.visible and _pause.admin.visible
		_pause.show_page(PauseMenu.ADMIN)
		_set_paused(not closing)
	elif event.is_action_pressed("toggle_feel"):
		if _tools.is_practising() and not event.is_echo():
			Feel.next()
			_notice.say("Vuruş hissi: %s  •  Değiştir: F6" % Feel.label(), 3.0)
	elif event.is_action_pressed("start_match"):
		if _match.over:
			_match.rewards.vote()
		else:
			_match.begin()
	elif event.is_action_pressed("scoreboard"):
		_hud.set_scoreboard_visible(true)
	elif event.is_action_pressed("show_help"):
		if not _match.over and not _pause.visible and not event.is_echo():
			_help.open(_match.local_fighter().character, $Abilities.combos.enabled)
	elif event.is_action_released("scoreboard"):
		_hud.set_scoreboard_visible(false)
	elif event.is_action_pressed("swap_character") and _match.mode != Match.Mode.RACE:
		_character = (_character + 1) % Match.CHARACTERS.size()
		_match.request_character(_character)
		_show_next_character()


#region Session

## A match is built behind a loading picture with the name of its map.
func _cover(map: int, build: Callable) -> void:
	var title: String = MapList.MAPS[map].name
	Passage.over(title.replace(" ", "\n").replace("i", "İ").to_upper(), false, [build])


func _on_host_requested(player_name: String, character: int, map := 0) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, Match.MAX_PLAYERS - 1) != OK:
		_menu.show_message("Oyun kurulamadı. %d portu kullanımda olabilir." % PORT, true)
		return
	multiplayer.multiplayer_peer = peer
	_character = character
	_host_name = player_name
	$Abilities.combos.enabled = _menu.combos_on
	_match.parry.enabled = _menu.parry_on(true)
	_match.mode = _menu.mode()
	_match.kills_to_win = _menu.kills_to_win()
	_match.match_seconds = _menu.match_minutes() * 60.0
	$Abilities.dev_mode = false
	_match.bot_level = _menu.bot_level()
	_match.fill_to = _menu.bots(true) + 1 if _menu.bots(true) > 0 else 0
	_match.start_host(player_name, character, _menu.bots(true), map, true)
	_lan.start_hosting()
	_show_own_address()


func _describe_game() -> Dictionary:
	if not _match.active:
		return {}
	return {"name": _host_name, "map": _match.arena.map_index, "players": _match.people(),
			"mode": _match.mode, "max": Match.MAX_PLAYERS}


## Fallback for friends whose list stays empty.
func _show_own_address() -> void:
	var addresses := LanDiscovery.own_addresses()
	_own_address = "" if addresses.is_empty() else addresses[0]
	_pause.set_address("" if addresses.is_empty() else \
			"Aynı ağdakiler oyunu menüde görür.\nGörünmezse adresin: %s" % _own_address)


func _on_practice_requested(player_name: String, character: int, map := 0) -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_character = character
	$Abilities.combos.enabled = _menu.combos_on
	_match.parry.enabled = _menu.parry_on(false)
	_match.mode = _menu.mode()
	_match.kills_to_win = _menu.kills_to_win()
	_match.match_seconds = _menu.match_minutes() * 60.0
	$Abilities.dev_mode = true
	_match.bot_level = _menu.bot_level()
	_match.fill_to = 0
	_match.start_host(player_name, character, _menu.bots(false), map)
	_notice.say("F ya da yan fare tuşu: savuştur  •  Ctrl: koşarken kay  •  F6: vuruş hissi", 5.0)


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


## The map and everybody on it come at once. The picture leaves when they are there, or when nobody answers.
func _on_connected() -> void:
	var join := func() -> void:
		if _connecting_left > 0.0:
			_match.join(_player_name, _character)
	Passage.over(Passage.WAYS[Passage.ARENA].title, false, [join], null, func() -> bool: return _connecting_left <= 0.0)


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
		_pause.set_address("")


## Back to the menu, from any state.
func _leave(message: String, is_error: bool) -> void:
	_connecting_left = 0.0
	_retry_left = 0.0
	_finale_left = 0.0
	_was_over = false
	_killed_at = -10.0
	Engine.time_scale = 1.0
	_local.detach()
	_lobby.clear()
	_notice.clear()
	_match.stop()
	_hud.podium.close()
	_help.hide()
	_styles.clear()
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


func _close_pause() -> void:
	if _match.local_fighter() != null:
		_set_paused(false)
		return
	_pause.hide()
	_menu.cover(false)


func _set_paused(on: bool) -> void:
	if on:
		_pause.set_place(MapList.MAPS[_match.arena.map_index].name, "Maç arkada sürüyor")
		_pause.open()
	else:
		_pause.hide()
	# The two pages must not shine through each other.
	_hud.visible = not on and not _local.free_view
	$Hints.visible = not on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

#endregion

#region HUD

func _show_map_name() -> void:
	var info: Dictionary = MapList.MAPS[_match.arena.map_index]
	var label: Label = $Hints/MapName
	label.text = info.name
	UiStyle.style_headline(label, 60, UiStyle.TEXT_WHITE, 8)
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
	# In a race always there, so out of the way: below the clock.
	var racing := _match.mode == Match.Mode.RACE
	$Hints/NextCharacter.anchor_top = 0.0 if racing else 0.72
	$Hints/NextCharacter.anchor_bottom = $Hints/NextCharacter.anchor_top
	$Hints/NextCharacter.offset_top = 66.0 if racing else 0.0
	if me != null and _match.mode == Match.Mode.RACE:
		$Hints/NextCharacter.text = "Silah yarışı  %d/%d  •  Sıradaki: %s" % [me.kills + 1, _match.kills_to_win,
				Match.CHARACTERS[_match.race_character(me.kills + 1)].display_name] if me.kills + 1 < _match.kills_to_win \
				else "Silah yarışı  •  SON KARAKTER"
		return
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
	_show_next_character()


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
	if attacker != null:
		_killed_at = _match.clock()
	_hud.add_kill(attacker.player_name if attacker != null else "Boşluk", victim.player_name)
	if victim == _match.local_fighter():
		_respawn_left = Match.RESPAWN_SECONDS
		if attacker == null or attacker == victim:
			_hud.show_killer("", "Boşluğa düştün" if victim.death_cause == Match.FELL else victim.death_cause)
		else:
			_hud.show_killer("%s (%s)" % [attacker.player_name, attacker.stats.display_name], "%s  •  %d canı kaldı" % [
					"Boşluğa attı" if victim.death_cause == Match.FELL else victim.death_cause, attacker.health])


func _on_cursed(fighter: Fighter) -> void:
	if fighter == _match.local_fighter():
		_notice.say("EŞEK OLDUN  •  Sol tık: anır" if fighter.donkey else "Yine insansın, uslu dur", 8.0 if fighter.donkey else 3.0)
	elif fighter.donkey:
		_notice.say("%s eşek oldu" % fighter.player_name, 4.0)


func _on_fighter_respawned(fighter: Fighter) -> void:
	if fighter == _match.local_fighter():
		_hud.hide_respawn()
		_show_own_status(fighter)

#endregion

#region Debug

## Command line used by tests, after `--`:
## --host | --join=ADDRESS | --practice, --name=X, --character=N, --race, --autopilot, --start=N, --seconds=N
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
	if options.has("race"):
		_menu._select_mode(Match.Mode.RACE, false)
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
		print("SCORE %s character=%d kills=%d deaths=%d health=%d alive=%s" % [fighter.player_name,
				fighter.character, fighter.kills, fighter.deaths, fighter.health, fighter.alive])
	get_tree().quit()

#endregion
