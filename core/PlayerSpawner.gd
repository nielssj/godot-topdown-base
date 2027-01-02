class_name PlayerSpawner
extends MultiplayerSpawner

## Adds the players to the level: one in single player, and one for each client on a server, which
## Godot then repeats on the clients.
##
## Has to come after LevelLoader in the scene tree, which loads the level when it is ready.

## The player that is controlled here died or came back to life
signal local_player_died
signal local_player_revived

# The first player starts at the marker of the level, the next ones in a circle around it
const SPAWNS_IN_CIRCLE := 8
const SPAWN_CIRCLE_RADIUS := 0.9

@export var level_loader: LevelLoader
@export var camera: FollowCamera
@export var player_scene: PackedScene
# On a server, dead players come back after this time
@export var respawn_seconds: float = 3.0

var _local_player: Player


func _ready() -> void:
	spawn_function = _create_player
	if level_loader.current_level == null:
		if Lobby.is_hosting():
			printerr("The server has no such level")
			get_tree().quit(1)
		return
	if Lobby.is_hosting():
		Lobby.player_joined.connect(_add_player)
		Lobby.player_left.connect(_remove_player)
		Lobby.command_received.connect(_on_command_received)
		Lobby.start_round()
	elif Lobby.is_online():
		Lobby.report_loaded()
	else:
		_add_player(multiplayer.get_unique_id())


static func spawn_offset(place: int) -> Vector3:
	if place == 0:
		return Vector3.ZERO
	return Vector3.FORWARD.rotated(Vector3.UP, TAU * place / SPAWNS_IN_CIRCLE) * SPAWN_CIRCLE_RADIUS


## The first place around the start with the fewest players, given where the others started
static func pick_spawn(start: Vector3, taken: Array[Vector3]) -> Vector3:
	var best := start
	var fewest := taken.size() + 1
	for place in SPAWNS_IN_CIRCLE + 1:
		var spot := start + spawn_offset(place)
		var players := taken.filter(spot.is_equal_approx).size()
		if players < fewest:
			best = spot
			fewest = players
	return best


func _add_player(peer_id: int) -> void:
	var taken: Array[Vector3] = []
	for player: Player in get_node(spawn_path).get_children():
		taken.append(player.spawn_position)
	spawn({"peer_id": peer_id, "position": pick_spawn(level_loader.get_spawn_position(), taken)})


func _remove_player(peer_id: int) -> void:
	# A client can leave before it has a player
	var player := get_node(spawn_path).get_node_or_null(str(peer_id))
	if player:
		player.queue_free()


func _on_command_received(peer_id: int, number: int, direction: Vector2, fire: bool) -> void:
	var player: Player = get_node(spawn_path).get_node_or_null(str(peer_id))
	if player:
		player.input.receive_command(number, direction, fire)


# Runs on the server and on every client. Godot adds the player to the scene
func _create_player(data: Dictionary) -> Node:
	var player: Player = player_scene.instantiate()
	# The names have to be the same everywhere, or remote calls do not find the player
	player.name = str(data.peer_id)
	player.position = data.position
	player.get_node("PlayerInput").set_multiplayer_authority(data.peer_id)
	if data.peer_id == multiplayer.get_unique_id():
		_local_player = player
		player.died.connect(local_player_died.emit)
		player.revived.connect(local_player_revived.emit)
		player.ready.connect(camera.follow.bind(player))
	if Lobby.is_hosting():
		player.died.connect(_revive_later.bind(player))
	return player


func _revive_later(player: Player) -> void:
	# A timer on the player goes away with it, e.g. when its client leaves
	var timer := Timer.new()
	timer.one_shot = true
	timer.timeout.connect(player.revive)
	timer.timeout.connect(timer.queue_free)
	player.add_child(timer)
	timer.start(respawn_seconds)


# On a server the game goes on behind the menu, so the keys must not reach the player
func _on_paused_changed(paused: bool) -> void:
	if is_instance_valid(_local_player):
		_local_player.input.enabled = not paused
