# Levels

A level is a scene in `levels/` and a `LevelConfig` in `levels/configs/`, which has its title and says whether it is ready to play. `LevelLoader` (the `Level` node in `main.tscn`) adds only the chosen level to the scene. The camera and menus are in `main.tscn` and are the same for every level. `PlayerSpawner` adds the players.

## Adding a level

1. Create a scene in `levels/` with a `Node3D` as its root, and give it a floor with collisions
2. Add a `Marker3D` named `PlayerSpawn`. The player starts there, and returns there after falling below `fall_threshold` (-10). Keep 1.5 meters around it free: on a server, more players start in a circle around it
3. Add the enemies. NPCs and obstacles already work on a server; for anything new see [multiplayer.md](multiplayer.md). The game is won when all enemies are dead, so a level without enemies can be played but not won
4. Create a `LevelConfig` in `levels/configs/` and set its title and scene
5. Add it to `Levels` on the `Level` node in `main.tscn`. The order there is the play order

Turn on `Work In Progress` in the config while the level is not finished. It can then only be played in the editor and in debug exports.

For enemies that find their way around obstacles, the level needs navigation. A `GridMap` has it with `Bake Navigation` on and navigation meshes in its tiles, as in `level_2.tscn`. Without it enemies walk straight at the player, as in `level_1.tscn`.

## Loading and restarting

Restarting reloads the main scene, and `ChosenLevel.index` remembers the level. Nothing else of the previous attempt is left, such as projectiles, sounds or a pause.

## Level selector

The game starts with the level selector (`ui/level_selector.tscn`), which is also in the pause menu. To start in a level right away while working on it, set `Start Level Index` on the `Level` node to its place in the list, counted from 0. Set it back to -1 before committing.
