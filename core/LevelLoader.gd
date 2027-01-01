class_name LevelLoader
extends Node3D

## Adds the chosen level to the scene, and only that one. Choosing another level or restarting
## reloads the main scene, so nothing of the previous attempt is left.
##
## Has to come before GameManager in the scene tree, which looks for the enemies when it is ready.

const PLAYER_SPAWN = "PlayerSpawn"

# All levels in play order
@export var levels: Array[LevelConfig] = []
# The level the game starts in. -1 starts with the level selector
@export var start_level_index: int = -1
@export var player: Player

# The level in play, null without one
var current_level: Node3D


func _ready() -> void:
	if ChosenLevel.index == -1:
		ChosenLevel.index = start_level_index
	var playable := get_playable_levels()
	if ChosenLevel.index >= 0 and ChosenLevel.index < playable.size():
		_load_level(playable[ChosenLevel.index])
	elif player:
		player.visible = false


func get_playable_levels() -> Array[LevelConfig]:
	return playable_levels(levels, OS.is_debug_build())


static func playable_levels(all_levels: Array[LevelConfig], debug_build: bool) -> Array[LevelConfig]:
	return all_levels.filter(func(config: LevelConfig) -> bool:
		return debug_build or not config.work_in_progress)


func _load_level(config: LevelConfig) -> void:
	current_level = config.scene.instantiate()
	add_child(current_level)
	var spawn: Node3D = current_level.get_node_or_null(PLAYER_SPAWN)
	if spawn == null:
		push_error("Level \"%s\" has no %s marker" % [config.title, PLAYER_SPAWN])
	elif player:
		player.place_at(spawn.global_position)
