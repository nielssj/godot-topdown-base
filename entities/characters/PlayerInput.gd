class_name PlayerInput
extends Node

## Reads the controls of the player. A client sends them to the server as numbered commands, one for
## each physics tick. Both run the same commands, so both get the same movement.
##
## The multiplayer authority of this node is the client that controls the player. In single player
## everything stays on this computer.

signal fire_pressed
signal fire_released

# The server keeps this many commands waiting when they arrive unevenly, so others see even movement
const WAITING_COMMANDS := 3
# The server skips commands beyond this, or the player would stay behind
const MAX_WAITING_COMMANDS := 30
# After a gap in the connection, this many commands may be caught up by running two per tick.
# Without a limit, a client could send more commands to run faster
const MAX_CATCH_UP := 30
# After standing still for this long, the game first hears from the server
const SILENCE_MSEC := 500

# Turn off to let go of all controls, e.g. while a menu is open
@export var enabled: bool = true

# Number of the last command, sent on a client and taken on the server
var last_command: int = 0

var _fire: bool = false
# On the server: [number, direction, fire] for each command that is waiting
var _commands: Array[Array] = []
var _catch_up: int = 0
var _last_frame_msec: int = Time.get_ticks_msec()


# Godot receives from the server before this
func _process(_delta: float) -> void:
	_last_frame_msec = Time.get_ticks_msec()


## True just after coming back from a background tab. The server may have taken the player away
func was_suspended() -> bool:
	return Time.get_ticks_msec() - _last_frame_msec > SILENCE_MSEC


## Where the player wants to go, at most 1 long
func read_direction() -> Vector2:
	# Two-axis input (supporting both WASD and controller joystick)
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back") if enabled else Vector2.ZERO


func read_fire() -> bool:
	if not enabled:
		return false
	# A button that was already down, e.g. to pick the level, does not count
	return Input.is_action_just_pressed("fire") or (_fire and Input.is_action_pressed("fire"))


func set_fire(fire: bool) -> void:
	if fire == _fire:
		return
	_fire = fire
	if fire:
		fire_pressed.emit()
	else:
		fire_released.emit()


func send(direction: Vector2, fire: bool) -> void:
	last_command += 1
	Lobby.send_command.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, last_command, direction, fire)


func receive_command(number: int, direction: Vector2, fire: bool) -> void:
	# A client can send anything
	if not direction.is_finite():
		direction = Vector2.ZERO
	_commands.append([number, direction.limit_length(1.0), fire])


## The commands to run in this tick, as [number, direction, fire]. None if the client is behind: the
## player waits, so that the server does nothing that the client did not do
func take_commands() -> Array[Array]:
	if _commands.is_empty():
		_catch_up = mini(_catch_up + 1, MAX_CATCH_UP)
		return []
	while _commands.size() > MAX_WAITING_COMMANDS:
		set_fire(_commands.pop_front()[2])
	var taken: Array[Array] = [_commands.pop_front()]
	if _commands.size() > WAITING_COMMANDS and _catch_up > 0:
		_catch_up -= 1
		taken.append(_commands.pop_front())
	last_command = taken.back()[0]
	return taken
