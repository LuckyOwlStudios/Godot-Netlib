class_name LobbyIDButton
extends Button
## A Button used to display the lobby_id of the current server
## Can be clicked on to copy the id to the clipboard

func _ready() -> void:
	_update_label(NetworkHandler.get_lobby_id())
	NetworkHandler.lobby_id_changed.connect(_update_label)

func _update_label(new_id: int):
	text = str(new_id)

func _pressed() -> void:
	if NetworkHandler.get_lobby_id() != 0:
		DisplayServer.clipboard_set(NetworkHandler.get_lobby_id())
