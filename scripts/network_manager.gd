extends Node

## NetworkManager: Handles room creation, joining, and player synchronization.
## Uses Godot 4 MultiplayerAPI with UDP transport.

class_name NetworkManager

const MAX_PLAYERS: int = 10
const ROOM_CODE_LENGTH: int = 6

signal room_created(room_code: String, ip: String, port: int)
signal room_joined(player_count: int, max_players: int)
signal player_connected(player_id: int, player_name: String, team: int)
signal player_disconnected(player_id: int)
signal match_started()
signal connection_failed(error: String)

var _server_peer = null
var _client_peer = null
var _local_player_id: int = -1
var _room_code: String = ""
var _player_name: String = "Player"
var _team: int = 0
var _connected: bool = false
var _match_started: bool = false
var _players: Dictionary = {}

func _ready() -> void:
	var env_name = ProjectSettings.get_setting("application/config/player_name")
	if env_name and env_name != "":
		_player_name = env_name
	else:
		_player_name = "Player_" + str(randi() % 1000)

	var saved_code = ProjectSettings.get_setting("application/room_code_to_join")
	if saved_code and saved_code != "":
		join_room(saved_code)

func set_player_name(_name: String) -> void:
	_player_name = _name

func get_player_name() -> String:
	return _player_name

func set_team(team: int) -> void:
	_team = clamp(team, 0, 2)

func get_team() -> int:
	return _team

func is_connected_net() -> bool:
	return _connected

func get_room_code() -> String:
	return _room_code

func create_room() -> void:
	if _connected:
		leave_room()

	# Create a multiplayer server using the Multiplayer singleton
	# Port 0 lets the OS assign a random available port
	var _port = multiplayer.create_server(0, MAX_PLAYERS)
	_server_peer = multiplayer.get_multiplayer_peer()
	
	# Set up signal connections
	_server_peer.client_connected.connect(_on_server_client_connected)
	_server_peer.client_disconnected.connect(_on_server_client_disconnected)
	
	multiplayer.multiplayer_peer = _server_peer
	multiplayer.multiplayer_enabled = true

	_room_code = generate_room_code()
	# Save room code to project settings so it can be joined later
	ProjectSettings.set_setting("application/room_code_to_join", _room_code)

	var port_str = str(_server_peer.get_port())
	emit_signal("room_created", _room_code, _get_server_ip(), port_str)

	print("Room created: " + _room_code)

func _get_server_ip() -> String:
	var ip = multiplayer.get_unique_id()
	if ip == "":
		ip = "localhost"
	return ip

func generate_room_code() -> String:
	var code: String = ""
	var chars: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	for i: int in range(ROOM_CODE_LENGTH):
		code += chars[randi() % chars.length()]
	return code

func join_room(code: String) -> void:
	if code.length() != ROOM_CODE_LENGTH:
		emit_signal("connection_failed", "Invalid room code length. Expected " + str(ROOM_CODE_LENGTH) + " characters.")
		return

	_room_code = code

	# Connect to the server using the Multiplayer singleton
	_client_peer = multiplayer.create_client("localhost", 25565)
	_client_peer.connected.connect(_on_client_connected)
	_client_peer.connection_failed.connect(_on_client_connection_failed)
	_client_peer.disconnected.connect(_on_client_disconnected)

	multiplayer.multiplayer_peer = _client_peer
	multiplayer.multiplayer_enabled = true

	print("Attempting to join room code: " + code)

func _on_client_connected() -> void:
	_connected = true
	_local_player_id = multiplayer.get_unique_id()
	emit_signal("room_joined", _players.size(), MAX_PLAYERS)
	_request_player_spawn()

func _on_client_connection_failed(error: String) -> void:
	_connected = false
	emit_signal("connection_failed", error)
	print("Connection failed: " + error)

func _on_client_disconnected() -> void:
	_connected = false
	emit_signal("player_disconnected", _local_player_id)
	_cleanup_players()

func _on_server_client_connected(client_id: int) -> void:
	print("Client connected: " + str(client_id))
	var player_data: Dictionary = {
		"player_id": client_id,
		"player_name": "Player_" + str(client_id),
		"team": _assign_team(client_id),
		"ready": false
	}
	_players[client_id] = player_data

	rpc("room_joined", client_id, _players.size(), MAX_PLAYERS)
	rpc("player_connected", client_id, _players[client_id]["player_name"], _players[client_id]["team"])

func _on_server_client_disconnected(client_id: int) -> void:
	print("Client disconnected: " + str(client_id))
	_players.erase(client_id)

	rpc("player_disconnected", client_id)

	if _server_peer.get_connection_count() == 0:
		stop_server()

func stop_server() -> void:
	if _server_peer != null:
		_server_peer.disrupt_all()
		_server_peer = null
	_connected = false
	_room_code = ""
	_players.clear()
	emit_signal("connection_failed", "Host stopped")

func _assign_team(_client_id: int) -> int:
	var count = _players.size()
	if count == 0:
		return 1
	elif count == 1:
		return 2
	else:
		var team1_count = 0
		var team2_count = 0
		for p in _players.values():
			if p.has("team"):
				if p["team"] == 1: team1_count += 1
				if p["team"] == 2: team2_count += 1
		if team1_count <= team2_count:
			return 1
		else:
			return 2

@rpc
func rpc_set_position(position: Vector3) -> void:
	var client_id = multiplayer.get_unique_id()
	if client_id in _players:
		_players[client_id]["position"] = position

@rpc
func rpc_set_ready(_is_ready: bool) -> void:
	var client_id = multiplayer.get_unique_id()
	if client_id in _players:
		_players[client_id]["ready"] = ready
		var ready_count = 0
		for p in _players.values():
			if p.has("ready") and p["ready"]: ready_count += 1
		if ready_count >= MAX_PLAYERS and not _match_started:
			_start_match()

@rpc
func rpc_set_team(team: int) -> void:
	var client_id = multiplayer.get_unique_id()
	if client_id in _players:
		_players[client_id]["team"] = team

@rpc
func rpc_spawn_player(player_id: int, _name: String, team: int) -> void:
	var _sender_id = multiplayer.get_unique_id()
	print("Player spawned: " + name + " (ID: " + str(player_id) + ", Team: " + str(team) + ")")
	emit_signal("player_connected", player_id, name, team)

func _request_player_spawn() -> void:
	rpc("rpc_spawn_player", _local_player_id, _player_name, _team)

func _start_match() -> void:
	if _match_started: return
	_match_started = true
	emit_signal("match_started")
	stop_server()

func get_connected_players() -> Dictionary:
	return _players

func get_player_count_net() -> int:
	return _players.size()

func is_host() -> bool:
	return _server_peer != null and _server_peer.is_valid()

func leave_room() -> void:
	if _server_peer != null:
		_server_peer.disrupt_all()
		_server_peer = null
	elif _client_peer != null:
		_client_peer.stop()
		_client_peer = null
	_connected = false
	_room_code = ""
	_players.clear()

func _cleanup_players() -> void:
	_players.clear()