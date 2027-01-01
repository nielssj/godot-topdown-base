class_name ChosenLevel
extends RefCounted

## Remembers the level in play while the main scene reloads.
##
## On its own instead of in LevelLoader: a static variable there kept resources loaded when Godot
## exits, and those errors fail the export scripts.

# An index in LevelLoader.get_playable_levels(), -1 when no level is chosen yet
static var index: int = -1
