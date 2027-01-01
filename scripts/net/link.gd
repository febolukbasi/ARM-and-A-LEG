extends Node
## The only file that knows how computers are connected (autoload "Link").
## The rest of the game sends small messages to people by id. To use Steam or a relay later, replace _open_host()
## and _open_join(). Solo play uses the same path with nobody else connected.

signal from_person(person: String, kind: String, data: Dictionary)
signal from_host(kind: String, data: Dictionary)
signal streamed(person: String, data: Array)
signal roster_changed
signal person_left(person: String)
signal person_joined(person: String, returning: bool)
signal joined
signal ended(reason: String)

const PORT := 24500
const VERSION := 1
const MOST := 6
const KINDS: Array[String] = ["poker", "ready", "sew", "unpick", "look", "sit", "stand", "tea", "toilet", "sleep", "pickup", "talk", "trade", "car", "grab", "crash", "bump", "hide", "court", "kitchen", "cook", "sell", "gun", "load", "shoot", "dentist", "power", "game", "say", "emote", "ride", "lift", "throw", "give", "swipe", "answer", "home"]

var me := "p1"
var my_name := "Stranger"
var roster: Dictionary = {}
var online := false
var _token := ""
var _tokens: Dictionary = {}
var _peers: Dictionary = {}


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.peer_connected.connect(_be_patient)
	multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, VERSION, my_name, _token))
	multiplayer.connection_failed.connect(func() -> void: _stop("Nobody answered. Check the address and that the host's port %d is open." % PORT))
	multiplayer.server_disconnected.connect(func() -> void: _stop("The host has left."))
	_token = _load_token()


func is_host() -> bool:
	return not online or multiplayer.is_server()


func solo() -> void:
	close()
	_first_person()


func host(port := PORT) -> String:
	close()
	var peer := _open_host(port)
	if peer == null:
		return "Could not open port %d. Is another game already running?" % port
	multiplayer.multiplayer_peer = peer
	online = true
	_first_person()
	return ""


func join(address: String, port := PORT) -> String:
	close()
	var peer := _open_join(address.strip_edges(), port)
	if peer == null:
		return "That address does not look right."
	multiplayer.multiplayer_peer = peer
	online = true
	me = ""
	return ""


func close() -> void:
	if online:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	roster.clear()
	_tokens.clear()
	_peers.clear()
	me = "p1"


## Who was who, kept in the save, so friends get their own bodies back another day.
func tokens() -> Dictionary:
	return _tokens.duplicate()


func recall(saved: Dictionary) -> void:
	for t: String in saved:
		if t != _token and str(saved[t]) != me:
			_tokens[t] = str(saved[t])


func set_token(token: String) -> void:
	_token = token


func to_host(kind: String, data: Dictionary = {}) -> void:
	if is_host():
		from_person.emit(me, kind, data)
	elif me != "":
		_up.rpc_id(1, kind, data)


func to_all(kind: String, data: Dictionary) -> void:
	for person: String in roster:
		to_person(person, kind, data)


func to_person(person: String, kind: String, data: Dictionary) -> void:
	if person == me:
		from_host.emit(kind, data)
	elif _peers.has(person):
		_down.rpc_id(_peers[person], kind, data)


## Movement and other things where only the newest message matters.
func stream(data: Array) -> void:
	if not online:
		return
	if multiplayer.is_server():
		for person: String in _peers:
			_flow_down.rpc_id(_peers[person], me, data)
	elif me != "":
		_flow_up.rpc_id(1, data)


## Host only: movement of somebody who is not a player.
func stream_as(who: String, data: Array) -> void:
	streamed.emit(who, data)
	for person: String in _peers:
		_flow_down.rpc_id(_peers[person], who, data)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _flow_up(data: Array) -> void:
	if not multiplayer.is_server() or data.size() > 8:
		return
	var from := multiplayer.get_remote_sender_id()
	for person: String in _peers:
		if _peers[person] == from:
			streamed.emit(person, data)
			for other: String in _peers:
				if other != person:
					_flow_down.rpc_id(_peers[other], person, data)
			return


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _flow_down(person: String, data: Array) -> void:
	streamed.emit(person, data)


func here(person: String) -> bool:
	return roster.has(person) and roster[person]["here"]


func _open_host(port: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	return peer if peer.create_server(port, MOST - 1) == OK else null


func _open_join(address: String, port: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	return peer if address != "" and peer.create_client(address, port) == OK else null


## Loading the city can freeze a slow computer for a while. Don't hang up on it; the default gives up after 5 seconds.
func _be_patient(peer: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet != null and enet.get_peer(peer) != null:
		enet.get_peer(peer).set_timeout(64, 30000, 60000)


func _first_person() -> void:
	me = "p1"
	_tokens[_token] = me
	roster[me] = {"name": my_name, "here": true}
	roster_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: int, person_name: String, token: String) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse(peer, "You and the host have different versions of the game.")
		return
	if token.length() < 8 or token.length() > 64 or _peers.values().has(peer):
		return
	var person: String = _tokens.get(token, "")
	var returning := person != ""
	if returning and here(person):
		_refuse(peer, "You are already in this game.")
		return
	if not returning:
		if roster.size() >= MOST:
			_refuse(peer, "The table is full.")
			return
		var n := 2
		while _tokens.values().has("p%d" % n):
			n += 1
		person = "p%d" % n
		_tokens[token] = person
	var clean := person_name.strip_edges().strip_escapes().left(18)
	roster[person] = {"name": clean if clean != "" else "Stranger", "here": true}
	_peers[person] = peer
	_welcome.rpc_id(peer, person)
	_share_roster()
	person_joined.emit(person, returning)


@rpc("authority", "call_remote", "reliable")
func _welcome(person: String) -> void:
	me = person
	joined.emit()


@rpc("authority", "call_remote", "reliable")
func _roster(all: Dictionary) -> void:
	roster = all
	roster_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _refused(reason: String) -> void:
	_stop(reason)


@rpc("any_peer", "call_remote", "reliable")
func _up(kind: String, data: Dictionary) -> void:
	if not multiplayer.is_server() or not KINDS.has(kind) or data.size() > 12:
		return
	var peer := multiplayer.get_remote_sender_id()
	for person: String in _peers:
		if _peers[person] == peer:
			from_person.emit(person, kind, data)
			return


@rpc("authority", "call_remote", "reliable")
func _down(kind: String, data: Dictionary) -> void:
	from_host.emit(kind, data)


func _share_roster() -> void:
	roster_changed.emit()
	for person: String in _peers:
		_roster.rpc_id(_peers[person], roster)


func _refuse(peer: int, reason: String) -> void:
	_refused.rpc_id(peer, reason)
	await get_tree().create_timer(0.5).timeout
	if online and multiplayer.is_server() and multiplayer.get_peers().has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)


func _on_gone(peer: int) -> void:
	if not multiplayer.is_server():
		return
	for person: String in _peers.keys():
		if _peers[person] == peer:
			_peers.erase(person)
			roster[person]["here"] = false
			_share_roster()
			person_left.emit(person)


func _stop(reason: String) -> void:
	close()
	ended.emit(reason)


## A random number kept on this computer, so the host knows you when you come back.
func _load_token() -> String:
	var path := "user://token"
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(token)
	return token
