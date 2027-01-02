extends Node

## Autoload that connects the game to a dedicated server, or runs as one. See docs/multiplayer.md
##
## Adapted from the example lobby in the Godot docs:
## https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
## Without a connection Godot uses an OfflineMultiplayerPeer, which counts as the server. Code that
## checks multiplayer.is_server() therefore also works in single player.
##
## It uses WebSockets instead of the ENet from the example, because browsers do not support ENet.

## On the server: the peer has loaded the level and can be given a player
signal player_joined(peer_id: int)
## On the server: the peer is gone
signal player_left(peer_id: int)
## On the server: a command from the PlayerInput of a client
signal command_received(peer_id: int, number: int, direction: Vector2, fire: bool)
## On a client: something to tell the player about the connection
signal status_changed(text: String)

const DEFAULT_PORT := 7000
const DEFAULT_SERVER_IP := "127.0.0.1"
# The server draws nothing, so without a limit it would use all the CPU it can get
const SERVER_MAX_FPS := 60
# Each side checks this often whether the other still answers, and closes the connection if not.
# A browser does not check, but it does answer
const HEARTBEAT_SECONDS := 10.0
# For getting to the server and exchanging certificates
const CONNECT_TIMEOUT_SECONDS := 10.0
# What arrives in a background tab waits here until the player is taken out of the level
const CLIENT_BUFFER_SIZE := 1 << 20
const SERVER_BUFFER_SIZE := 1 << 18
# Clients report this often that they are still running
const ALIVE_SECONDS := 1.0
# A client that is silent for this long is away. Browsers stop the game in a background tab, but
# keep the connection
const AWAY_MSEC := 3000

# About the connection, kept here so it is still there after the main scene reloads
var status: String = "":
	set(value):
		status = value
		status_changed.emit(value)

# Peers that have loaded the level of this round. Only these can receive anything about the level.
# Only filled on the server
var loaded_peers: Array[int] = []

# Counts the times the server started the level. A client can still be loading the previous round
# when the next one starts, and its answer then has to be ignored
var _round: int = 0
var _server_url: String = ""
# On the server: when each peer in loaded_peers last reported, in milliseconds
var _last_alive: Dictionary[int, int] = {}
# On the server: peers that were taken out of the level, until they report again
var _away_peers: Array[int] = []


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	var alive_timer := Timer.new()
	alive_timer.timeout.connect(_on_alive_timeout)
	add_child(alive_timer)
	alive_timer.start(ALIVE_SECONDS)

	var options := parse_arguments(OS.get_cmdline_user_args())
	if options.has("server") or OS.has_feature("dedicated_server"):
		ChosenLevel.index = int(options.get("level", "1")) - 1
		var error := create_game(int(options.get("port", str(DEFAULT_PORT))))
		if error:
			printerr("Could not start the server: %s" % error_string(error))
			get_tree().quit(1)
	elif options.has("connect"):
		join_game(options["connect"])


## Turns ["--server", "--port=7000"] into {"server": "", "port": "7000"}
static func parse_arguments(arguments: PackedStringArray) -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for argument in arguments:
		options[argument.get_slice("=", 0).trim_prefix("--")] = \
				argument.get_slice("=", 1) if "=" in argument else ""
	return options


## Turns "host" or "host:port" into the URL of a server. A complete URL stays as it is
static func to_url(address: String) -> String:
	address = address.strip_edges()
	if "://" in address:
		return address
	if address.is_empty():
		address = DEFAULT_SERVER_IP
	if address.count(":") > 1 and not address.begins_with("["):
		address = "[%s]" % address # IPv6
	if address.ends_with("]") or not ":" in address:
		address += ":%d" % DEFAULT_PORT
	return "ws://" + address


## True on a server, and on a client that is connected or connecting
func is_online() -> bool:
	return not multiplayer.multiplayer_peer is OfflineMultiplayerPeer


## True on a server, but not in single player
func is_hosting() -> bool:
	return is_online() and multiplayer.is_server()


func create_game(port: int) -> Error:
	var peer := WebSocketMultiplayerPeer.new()
	peer.handshake_timeout = CONNECT_TIMEOUT_SECONDS
	peer.outbound_buffer_size = SERVER_BUFFER_SIZE
	var error := peer.create_server(port)
	if error:
		return error
	multiplayer.multiplayer_peer = peer
	Engine.max_fps = SERVER_MAX_FPS
	print("Server is listening on port %d" % port)
	return OK


func join_game(address: String) -> void:
	leave_game()
	_server_url = to_url(address)
	var peer := WebSocketMultiplayerPeer.new()
	peer.handshake_timeout = CONNECT_TIMEOUT_SECONDS
	peer.inbound_buffer_size = CLIENT_BUFFER_SIZE
	var error := peer.create_client(_server_url)
	if error:
		status = failure_text(_server_url, OS.has_feature("web"))
		return
	multiplayer.multiplayer_peer = peer
	status = "Connecting to %s..." % _server_url


static func failure_text(url: String, in_browser: bool) -> String:
	var text := "Could not connect to %s" % url
	if in_browser and not url.begins_with("wss://"):
		text += ". A secure page needs a wss:// address"
	return text


func leave_game() -> void:
	if not is_online():
		return
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	loaded_peers.clear()
	_away_peers.clear()
	status = ""


## Start the level again for everyone. Only for the server, which goes first: the clients have to
## lose the old players before they load the level, and their answer needs the new level here
func restart_game() -> void:
	loaded_peers.clear()
	get_tree().reload_current_scene()


## The server calls this when it has loaded the level, so the clients can load it too
func start_round() -> void:
	_round += 1
	# This also brings back those who are away
	_away_peers.clear()
	load_game.rpc(ChosenLevel.index, _round)


@rpc("authority", "call_remote", "reliable")
func load_game(level_index: int, current_round: int) -> void:
	_round = current_round
	ChosenLevel.index = level_index
	get_tree().paused = false
	get_tree().reload_current_scene()


## Every client calls this on the server when it has loaded the level
@rpc("any_peer", "call_remote", "reliable")
func player_loaded(for_round: int) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if for_round != _round or peer_id in loaded_peers:
		return
	loaded_peers.append(peer_id)
	_last_alive[peer_id] = Time.get_ticks_msec()
	player_joined.emit(peer_id)


func report_loaded() -> void:
	player_loaded.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, _round)


## Commands go through here and not straight to the PlayerInput of the player, because they can still
## be on their way when the server has taken that player away
@rpc("any_peer", "call_remote", "reliable")
func send_command(number: int, direction: Vector2, fire: bool) -> void:
	if multiplayer.is_server():
		command_received.emit(multiplayer.get_remote_sender_id(), number, direction, fire)


## Every client calls this on the server now and then
@rpc("any_peer", "call_remote", "reliable")
func report_alive() -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	_last_alive[peer_id] = Time.get_ticks_msec()
	if peer_id in _away_peers:
		print("Peer %d is back" % peer_id)
		_away_peers.erase(peer_id)
		load_game.rpc_id(peer_id, ChosenLevel.index, _round)


func _on_alive_timeout() -> void:
	if is_hosting():
		take_out_silent_peers(Time.get_ticks_msec())
	elif is_online() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		report_alive.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)


## Nothing about the level is sent to a client that is away, as it could not keep up with it
func take_out_silent_peers(now_msec: int) -> void:
	for peer_id: int in loaded_peers.duplicate():
		if now_msec - _last_alive[peer_id] > AWAY_MSEC:
			print("Peer %d is away" % peer_id)
			loaded_peers.erase(peer_id)
			_away_peers.append(peer_id)
			player_left.emit(peer_id)


func _on_peer_connected(peer_id: int) -> void:
	# Clients also hear about each other
	if multiplayer.is_server():
		print("Peer %d connected" % peer_id)
		multiplayer.multiplayer_peer.get_peer(peer_id).heartbeat_interval = HEARTBEAT_SECONDS
		load_game.rpc_id(peer_id, ChosenLevel.index, _round)


func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		print("Peer %d disconnected" % peer_id)
		loaded_peers.erase(peer_id)
		_away_peers.erase(peer_id)
		_last_alive.erase(peer_id)
		player_left.emit(peer_id)


func _on_connected_to_server() -> void:
	multiplayer.multiplayer_peer.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).heartbeat_interval = HEARTBEAT_SECONDS
	status = ""


func _on_connection_failed() -> void:
	leave_game()
	status = failure_text(_server_url, OS.has_feature("web"))


func _on_server_disconnected() -> void:
	leave_game()
	status = "Lost the connection to %s" % _server_url
	return_to_menu()


## Reload the main scene without a level, which opens the level selector
func return_to_menu() -> void:
	ChosenLevel.index = -1
	get_tree().reload_current_scene()
