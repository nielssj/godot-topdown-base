# AGENTS.md

This file provides guidance to AI agents when working with code in this repository.

## Engine & Runtime

- **Godot 4.6** project using GDScript
- Rendering: GL Compatibility (mobile-friendly)
- Run the game: open the project in the Godot editor and press F5, or use `godot --path . main.tscn` from the CLI
- No build step required — GDScript is interpreted at runtime

## Testing

Uses the [GUT](https://github.com/bitwes/Gut) (Godot Unit Testing) framework. Test files live in `tests/` and follow the `test_*.gd` naming convention.

Run the full suite from the project root — use the bash executable since PowerShell cannot execute the shell script directly:

```
bash ./tests/run_tests.sh
```

In a fresh checkout or worktree, first run `godot --headless --import`, or no test runs.

**Before writing code or tests, read [docs/development-guidelines.md](docs/development-guidelines.md).** It covers running part of the tests, the class cache, what to test and how to test signals. For sounds and music, see [docs/audio.md](docs/audio.md). For adding a level, see [docs/levels.md](docs/levels.md). For the dedicated server, and for anything that changes the state of a level, see [docs/multiplayer.md](docs/multiplayer.md). For playing in a browser, see [docs/web-builds.md](docs/web-builds.md).

## Project Architecture

This is a 3D top-down game. The main scene (`main.tscn`) composes the game by loading the chosen level next to the player in a shared environment.

**Scene hierarchy:**
```
main.tscn (entry point)
├── Common/          — common objects light, camera etc
├── Level/           — LevelLoader, adds the chosen level from levels/*.tscn
├── Players/         — the players, added when the level is loaded
├── PlayerSpawner    — adds one player in single player, and one for each client on a server
├── MainHUD, LevelSelector, PauseOverlay — menus and messages from ui/
└── GameManager      — winning, losing, pausing and choosing a level
```

The `Lobby` autoload (`core/Lobby.gd`) connects to a dedicated server, or runs as one.

**Key directories:**
- `entities/characters/` — Characters including both NPC and PC
- `levels/` — Levels containing unique compositions of environment meshes, colliders, enemies and the player's spawn position, and their configs
