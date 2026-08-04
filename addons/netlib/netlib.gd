@tool
extends EditorPlugin

# Add autoloads here.
func _enable_plugin() -> void:
	pass

# Remove autoloads here.
func _disable_plugin() -> void:
	pass

# Initialization of the plugin goes here.
func _enter_tree() -> void:
	add_autoload_singleton("NetworkHandler", "res://addons/netlib/network_handler.gd")

# Clean-up of the plugin goes here.
func _exit_tree() -> void:
	remove_autoload_singleton("NetworkHandler")
