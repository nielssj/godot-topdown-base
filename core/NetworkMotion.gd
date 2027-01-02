class_name NetworkMotion
extends Node

## Moves a character smoothly on the clients. LevelSynchronizer sends `snapshot` from the server.
##
## Everyone else is shown a moment in the past, between two snapshots that have both arrived. That
## hides that they do not arrive evenly.
## The own player moves right away, and is only corrected when the server gets another result
## for the same command.
## See docs/multiplayer.md

# How far in the past the others are shown. Grows when snapshots arrive too late for it
const MIN_DELAY_TICKS := 6.0
const MAX_DELAY_TICKS := 30.0
# The delay goes down by this much every tick, about 1 tick per second
const DELAY_RECOVERY := 0.015
# Time runs at most this much faster or slower to get to the right delay
const MAX_TIME_STRETCH := 0.1
# Further away from the right delay than this, jump to it
const MAX_TIME_ERROR_TICKS := 30.0
# A longer way between two snapshots is a jump, e.g. back to the start
const JUMP_DISTANCE := 2.0
# Smaller differences with the server do not matter
const TOLERANCE := 0.005
# This part of a correction is still visible after each tick
const CORRECTION_FADE := 0.85
# Commands without an answer that are remembered, 5 seconds
const MAX_HISTORY := 300

@export var body: Node3D
# Turns, while the body does not
@export var model: Node3D

# The own player on a client
var predicting: bool = false
# On the server: the last command that is part of the position, or -1 for a character without a client
var last_command: int = -1

# [tick, position, rotation of the model]. For a player, the tick is the number of the last command.
# That way a delay between its client and the server is hidden as well
var snapshot: Array:
	get:
		var tick := Engine.get_physics_frames() if last_command == -1 else last_command
		return [tick, body.position, model.quaternion]
	set(value):
		receive(value)

var _snapshots: Array[Array] = []
var _shown_tick: float = 0.0
var _delay: float = MIN_DELAY_TICKS
# Position after each command that the server has not answered yet
var _history: Dictionary[int, Vector3] = {}


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server():
		return
	if predicting:
		model.position *= CORRECTION_FADE
	elif not _snapshots.is_empty():
		_advance_time()
		_show()


func receive(value: Array) -> void:
	if predicting:
		_correct(value[0], value[1])
	elif _snapshots.is_empty() or value[0] > _snapshots.back()[0]:
		if _snapshots.is_empty():
			_shown_tick = value[0] - _delay
		_snapshots.append(value)


## Remember where a command brought the own player, to compare it with the answer of the server
func remember(command: int) -> void:
	_history[command] = body.position
	if _history.size() > MAX_HISTORY:
		_history.erase(_history.keys()[0])


## The player was put somewhere else, so positions from before say nothing anymore
func forget() -> void:
	_history.clear()
	model.position = Vector3.ZERO


func _correct(command: int, server_position: Vector3) -> void:
	if not _history.has(command):
		return
	var error := server_position - _history[command]
	for answered: int in _history.keys():
		if answered <= command:
			_history.erase(answered)
	if error.length() < TOLERANCE:
		return
	# Later commands started from the wrong place as well
	body.position += error
	for later: int in _history:
		_history[later] += error
	# Let the model catch up gradually
	if error.length() < JUMP_DISTANCE:
		model.position -= error
	else:
		model.position = Vector3.ZERO


func _advance_time() -> void:
	var newest: float = _snapshots.back()[0]
	_shown_tick += 1.0
	if _shown_tick > newest:
		_delay = minf(_delay + _shown_tick - newest, MAX_DELAY_TICKS)
		_shown_tick = newest
		return
	_delay = maxf(_delay - DELAY_RECOVERY, MIN_DELAY_TICKS)
	var error := newest - _delay - _shown_tick
	if absf(error) > MAX_TIME_ERROR_TICKS:
		_shown_tick = newest - _delay
	else:
		_shown_tick += clampf(error * 0.02, -MAX_TIME_STRETCH, MAX_TIME_STRETCH)


func _show() -> void:
	while _snapshots.size() > 2 and _snapshots[1][0] <= _shown_tick:
		_snapshots.pop_front()
	var from := _snapshots[0]
	var to: Array = _snapshots[1] if _snapshots.size() > 1 else from
	var weight := 1.0
	if to[0] > from[0]:
		weight = clampf((_shown_tick - from[0]) / (to[0] - from[0]), 0.0, 1.0)
	if from[1].distance_to(to[1]) > JUMP_DISTANCE:
		weight = floorf(weight)
	body.position = from[1].lerp(to[1], weight)
	model.quaternion = from[2].slerp(to[2], weight)
