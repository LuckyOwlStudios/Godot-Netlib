class_name InvitePlayerButton
extends Button
## A button that opens the Steam overlay invite dialog for the current lobby,
## allowing the host to invite friends directly from their Steam friends list.

func _pressed() -> void:
	Steam.activateGameOverlayInviteDialog(NetworkHandler.get_lobby_id())
