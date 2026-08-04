@icon("uid://c6p8iyfpu6y8s")
extends Node
## [NetworkHandler] Autoload

signal server_started
signal lobby_join_succeeded
signal lobby_join_failed(reason: String)
signal lobby_id_changed(new_id: int)

## Manages Steam lobby creation and joining, bridging Steam's networking with
## Godot's high-level multiplayer API via [SteamMultiplayerPeer].
## Attach this to an autoload or persistent scene node.

var lobby_id = 0 ## The Steam lobby ID for the current session. 0 if not in a lobby.
var peer = SteamMultiplayerPeer ## The active [SteamMultiplayerPeer] used for this session.
var is_host = false ## True if this instance created and is hosting the lobby.
var is_joining = false ## True if this instance is currently in the process of joining a lobby.

func _ready() -> void:
	print("Steam Initialized: ", Steam.steamInit(480, true))
	Steam.initRelayNetworkAccess()
	
	# Connecting Signals
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.steam_server_disconnected.connect(_on_steam_server_disconnected)

## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
## Public Methods
## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

## Creates a new public Steam lobby with a maximum of 16 members,
## then sets up this instance as the host.
## - Called from other classes
func host_lobby():
	Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_PRIVATE, 16)
	is_host = true

## Attempts to join an existing Steam lobby by its [param _lobby_id].
## Sets [member is_joining] to true to allow [method on_lobby_joined] to proceed.
## - Called from Other classes
func join_lobby(steam_lobby_id: int):
	is_joining = true
	Steam.joinLobby(steam_lobby_id)

## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
## Helper Methods
## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

## Returns the Steam display name for a given multiplayer peer ID.
## Returns an empty string if the peer cannot be resolved.
func get_player_name(peer_id: int) -> String:
	var sid = get_steam_id(peer_id)
	if sid == 0:
		return ""
	return Steam.getFriendPersonaName(sid)

## Resolves a multiplayer peer ID to a Steam ID.
## Returns 0 if it cannot be resolved.
func get_steam_id(peer_id: int) -> int:
	# Local peer (covers both host and client for their own card)
	if peer_id == multiplayer.get_unique_id():
		return Steam.getSteamID()
	# Host card on a client's machine
	if peer_id == 1:
		return Steam.getLobbyOwner(NetworkHandler.lobby_id)
	# Remote peers
	var steam_peer = multiplayer.multiplayer_peer as SteamMultiplayerPeer
	if steam_peer:
		return steam_peer.get_steam_id_for_peer_id(peer_id)
	return 0

func get_lobby_id():
	return lobby_id

## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
## Connected Signals
## --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

## Callback fired when a lobby has been successfully created.
## Sets up [SteamMultiplayerPeer] as the host and copies the lobby ID to clipboard.
func _on_lobby_created(_connect: int, _lobby_id: int):
	if _connect != Steam.Result.RESULT_OK:
		return

	lobby_id = _lobby_id
	lobby_id_changed.emit(lobby_id)

	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_host()

	multiplayer.multiplayer_peer = peer
	server_started.emit()

	print("Lobby Created, ID: ", _lobby_id)
	DisplayServer.clipboard_set(str(_lobby_id))

## Callback fired when this client has joined a lobby.
## Only proceeds if [member is_joining] is true, to avoid running when the
## host receives this callback for their own lobby.
func _on_lobby_joined(lobby: int, permissions: int, locked: bool, response: int):
	if !is_joining:
		return

	# Failed to join
	if response != Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		is_joining = false
		lobby_join_failed.emit(_get_join_error(response))
		return

	lobby_id = lobby
	lobby_id_changed.emit(lobby_id)

	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true
	peer.create_client(Steam.getLobbyOwner(lobby_id))
	multiplayer.multiplayer_peer = peer
	is_joining = false
	lobby_join_succeeded.emit()

func _get_join_error(response: int) -> String:
	match response:
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_DOESNT_EXIST: return "Lobby does not exist."
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_FULL: return "Lobby is full."
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_BANNED: return "You are banned from this lobby."
		_: return "Failed to join lobby (code %d)." % response

func _on_steam_server_disconnected(result: int):
	NetworkHandler.host_lobby()
	get_tree().change_scene_to_file("uid://cbltamrjpmf7k")
