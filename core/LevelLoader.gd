class_name LevelLoader
extends Node3D

## Adds the chosen level to the scene, and only that one. Choosing another level or restarting
## reloads the main scene, so nothing of the previous attempt is left.
##
## Has to come before PlayerSpawner and GameManager in the scene tree, which use the level when they
## are ready.

const PLAYER_SPAWN = "PlayerSpawn"

# All levels in play order
@export var levels: Array[LevelConfig] = []
# The level the game starts in. -1 starts with the level selector
@export var start_level_index: int = -1

# The level in play, null without one
var current_level: Node3D


func _ready() -> void:
	if ChosenLevel.index == -1:
		ChosenLevel.index = start_level_index
	var playable := get_playable_levels()
	if ChosenLevel.index >= 0 and ChosenLevel.index < playable.size():
		_load_level(playable[ChosenLevel.index])


func get_playable_levels() -> Array[LevelConfig]:
	return playable_levels(levels, OS.is_debug_build())


static func playable_levels(all_levels: Array[LevelConfig], debug_build: bool) -> Array[LevelConfig]:
	return all_levels.filter(func(config: LevelConfig) -> bool:
		return debug_build or not config.work_in_progress)


func _load_level(config: LevelConfig) -> void:
	current_level = config.scene.instantiate()
	add_child(current_level)
	if not current_level.has_node(PLAYER_SPAWN):
		push_error("Level \"%s\" has no %s marker" % [config.title, PLAYER_SPAWN])


## Where the players start in the current level
func get_spawn_position() -> Vector3:
	var spawn: Node3D = current_level.get_node_or_null(PLAYER_SPAWN)
	return spawn.global_position if spawn else Vector3.ZERO
