class_name LevelSynchronizer
extends MultiplayerSynchronizer

## Sends the state of a node in the level from the server to the clients that have loaded the level.
## The others do not have the node yet.
##
## On a node made by PlayerSpawner, this also decides which clients get the node itself.


func _init() -> void:
	# Godot asks again every frame (visibility_update_mode)
	add_visibility_filter(func(peer_id: int) -> bool: return peer_id in Lobby.loaded_peers)
