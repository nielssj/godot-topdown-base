class_name PlayerInput
extends Node

## Reads the controls of the player and sends them to the server, which moves the player.
##
## The multiplayer authority of this node is the client that controls the player, so Godot refuses
## input from any other client. In single player everything stays on this computer.

signal fire_pressed
signal fire_released

# Turn off to let go of all controls, e.g. while a menu is open
@export var enabled: bool = true:
	set(value):
		if enabled and not value and is_inside_tree() and is_multiplayer_authority():
			_release_fire.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)
		enabled = value

# Where the player wants to go, at most 1 long
var direction: Vector2 = Vector2.ZERO


func _physics_process(_delta: float) -> void:
	if not is_multiplayer_authority():
		return
	# Two-axis input (supporting both WASD and controller joystick)
	var wanted := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if enabled else Vector2.ZERO
	# Sent every time, so a lost packet does not matter
	_set_direction.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, wanted)
	if not enabled:
		return
	if Input.is_action_just_pressed("fire"):
		_press_fire.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)
	if Input.is_action_just_released("fire"):
		_release_fire.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)


@rpc("authority", "call_local", "unreliable_ordered")
func _set_direction(value: Vector2) -> void:
	# A client can send anything
	direction = value.limit_length(1.0) if value.is_finite() else Vector2.ZERO


@rpc("authority", "call_local", "reliable")
func _press_fire() -> void:
	fire_pressed.emit()


@rpc("authority", "call_local", "reliable")
func _release_fire() -> void:
	fire_released.emit()
