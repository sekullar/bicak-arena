class_name LanDiscovery
extends Node
## Finds games on the same network. Searching players broadcast a question, a host
## answers the sender directly. This way only the host needs an open firewall.

signal games_changed(games: Array[Dictionary])

const PORT := 24556
const QUESTION := "bicak-arena?"
const GAME_ID := "bicak-arena"
const ASK_SECONDS := 1.0
const FORGET_SECONDS := 3.5
const MAX_GAMES := 16
const MAX_PACKET := 1024
## Network cards that friends in the same room cannot reach.
const VIRTUAL_CARDS: Array[String] = ["vethernet", "tailscale", "virtualbox", "vmware", "wsl", "zerotier", "hamachi", "bluetooth"]

## Host: returns {name, map, players, max} of the running game.
var describe: Callable

var _socket: PacketPeerUDP
var _hosting := false
var _session := 0
var _ask_left := 0.0
var _found: Dictionary[int, Dictionary] = {}
var _shown := ""


func start_hosting() -> bool:
	stop()
	_socket = PacketPeerUDP.new()
	if _socket.bind(PORT) != OK:
		_socket = null
		return false
	_hosting = true
	_session = randi()
	return true


func start_searching() -> void:
	if _socket != null and not _hosting:
		return
	stop()
	_socket = PacketPeerUDP.new()
	if _socket.bind(0) != OK:
		_socket = null
		return
	_socket.set_broadcast_enabled(true)
	_ask_left = 0.0


func stop() -> void:
	if _socket != null:
		_socket.close()
	_socket = null
	_hosting = false
	_found.clear()
	_publish()


## A shaky Wi-Fi must not end a match: a silent peer is given much longer than ENet's default.
static func be_patient(multiplayer_peer: MultiplayerPeer, id: int) -> void:
	var enet := multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return
	var link := enet.get_peer(id)
	if link != null:
		link.set_timeout(64, 15000, 40000)


## Addresses other players on the network can use, real network cards first.
static func own_addresses() -> PackedStringArray:
	var home := PackedStringArray()
	var other := PackedStringArray()
	for card: Dictionary in IP.get_local_interfaces():
		var label := ("%s %s" % [card.friendly, card.name]).to_lower()
		var virtual := VIRTUAL_CARDS.any(func(word: String) -> bool: return label.contains(word))
		for address: String in card.addresses:
			if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."):
				continue
			if virtual:
				other.append(address)
			else:
				home.append(address)
	return home + other


func _process(delta: float) -> void:
	if _socket == null:
		return
	if _hosting:
		_answer()
		return
	_ask_left -= delta
	if _ask_left <= 0.0:
		_ask_left = ASK_SECONDS
		_ask()
	_listen()
	for id: int in _found.keys():
		_found[id].age += delta
		if _found[id].age > FORGET_SECONDS:
			_found.erase(id)
	_publish()


func _ask() -> void:
	var targets := {"255.255.255.255": true, "127.0.0.1": true}
	for address in own_addresses():
		var parts := address.split(".")
		targets["%s.%s.%s.255" % [parts[0], parts[1], parts[2]]] = true
		if address.begins_with("172.20.10."):
			# iPhone hotspots use a tiny network.
			targets["172.20.10.15"] = true
	for target: String in targets:
		_socket.set_dest_address(target, PORT)
		_socket.put_packet(QUESTION.to_utf8_buffer())


func _answer() -> void:
	for i in mini(_socket.get_available_packet_count(), 32):
		var packet := _socket.get_packet()
		if packet.size() > MAX_PACKET or packet.get_string_from_utf8() != QUESTION or not describe.is_valid():
			continue
		var info: Dictionary = describe.call()
		if info.is_empty():
			continue
		info["game"] = GAME_ID
		info["protocol"] = Match.PROTOCOL
		info["session"] = _session
		_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())
		_socket.put_packet(JSON.stringify(info).to_utf8_buffer())


func _listen() -> void:
	for i in mini(_socket.get_available_packet_count(), 64):
		var packet := _socket.get_packet()
		if packet.size() > MAX_PACKET:
			continue
		var info: Variant = JSON.parse_string(packet.get_string_from_utf8())
		if not (info is Dictionary) or info.get("game") != GAME_ID or not _is_number(info, "session"):
			continue
		if not (_is_number(info, "protocol") and _is_number(info, "map") and _is_number(info, "players")
				and _is_number(info, "max") and info.get("name") is String):
			continue
		var session := int(info.session)
		var address := _socket.get_packet_ip()
		if _found.has(session):
			_found[session].age = 0.0
			_found[session].players = int(info.players)
			# One host can answer on several addresses; keep the first real one.
			if _found[session].address == "127.0.0.1":
				_found[session].address = address
		elif _found.size() < MAX_GAMES:
			_found[session] = {
				"address": address,
				"name": Match.clean_name(info.name),
				"map": clampi(int(info.map), 0, MapList.MAPS.size() - 1),
				"players": int(info.players),
				"mode": int(info.mode) if _is_number(info, "mode") else 0,
				"max": int(info.max),
				"same_version": int(info.protocol) == Match.PROTOCOL,
				"age": 0.0,
			}


func _is_number(info: Dictionary, key: String) -> bool:
	return info.get(key) is float or info.get(key) is int


func _publish() -> void:
	var games: Array[Dictionary] = []
	for game in _found.values():
		var entry: Dictionary = game.duplicate()
		entry.erase("age")
		games.append(entry)
	var text := str(games)
	if text != _shown:
		_shown = text
		games_changed.emit(games)
