class_name LevelConfig
extends Resource

## A level to play. See docs/levels.md

# Shown in the level selector
@export var title: String = ""
# The level, with a PlayerSpawn marker
@export var scene: PackedScene
# Only playable in debug builds (the editor and debug exports), so a half-built level is not released
@export var work_in_progress: bool = false
