# Multiplayer

One dedicated server runs the game, and any number of clients join it, from the desktop or a browser, also while a level is being played. It uses Godot's [high-level multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) over WebSockets, and `core/Lobby.gd` is adapted from the example lobby there. The example uses ENet, which browsers do not support. Single player runs the same code without a connection.

## Running it

Start the server. Everything after `--` is for the game itself:

```
godot --headless --path . -- --server
```

| Argument | Meaning | Default |
|---|---|---|
| `--server` | Run as a dedicated server | |
| `--level=2` | The level to play, counted from 1 in play order | `1` |
| `--port=7001` | The TCP port to listen on | `7000` |

Then start as many clients as you like, and enter the server's address (`host`, `host:port` or a `ws://` or `wss://` URL) below the level list. To join right away:

```
godot --path . -- --connect=127.0.0.1
```

An exported game takes the same arguments: `./godot-topdown-base.x86_64 --headless -- --server`. An export with the `dedicated_server` feature is always a server. To play over the internet, forward the TCP port to the server. Use the same version of the game, and the same kind of build (debug or release), on both sides.

To try it from the editor, use Debug > Customize Run Instances, with `-- --server` as the arguments of one instance and `-- --connect=127.0.0.1` for the others.

## Playing in a browser

Make a web build ([web-builds.md](web-builds.md)) and join from its level selector. A desktop and a browser player can be on the same server. The server itself cannot run in a browser.

A page on `https`, such as GitHub Pages, may only connect to a `wss://` address. The exception is a server on the same computer, `127.0.0.1`, for which browsers may first ask for permission. The server has no encryption of its own, so put a reverse proxy with a certificate in front of it. With [Caddy](https://caddyserver.com/docs/quick-starts/reverse-proxy) that is:

```
game.example.com {
    reverse_proxy 127.0.0.1:7000
}
```

Players then join `wss://game.example.com`. Do the same for desktop players on the internet if the connection has to be encrypted.

Browsers stop the game in a background tab. The server takes such a player out of the level after 3 seconds, and puts them back at the start when they return (`AWAY_MSEC` in `Lobby`).

## How it works

The server decides everything: clients send their input and show what the server sends back.

```mermaid
sequenceDiagram
    participant C as Client
    participant S as Server
    C->>S: connect
    S->>C: Lobby.load_game(level, round)
    Note over C: reloads the main scene with the level
    C->>S: Lobby.player_loaded(round)
    Note over S: PlayerSpawner adds a player, also on the clients
    loop While playing
        C->>S: PlayerInput: direction, fire
        S->>C: LevelSynchronizer: positions, rotations, health
        S->>C: Weapon: shots
    end
```

| Part | Does |
|---|---|
| `Lobby` (autoload) | Connects, and tells clients which level to load |
| `PlayerSpawner` (`MultiplayerSpawner`) | Adds and removes the players, here and on the clients |
| `PlayerInput` | Sends the controls. The only node whose authority is the client |
| `LevelSynchronizer` (`MultiplayerSynchronizer`) | Sends the state of a player, NPC or obstacle to the clients that have loaded the level |

What is different from single player:

- Dead players come back after a few seconds (`respawn_seconds` on `PlayerSpawner`)
- When all enemies are dead, the server starts the level again (`next_round_seconds` on `GameManager`)
- The menu does not pause the game, and has no restart
- Players can shoot each other

## Adding something to a level

- Let only the server change the game: check `multiplayer.is_server()`, which is also true in single player
- Give the scene a `LevelSynchronizer` with the properties to send. Use `Always` for what changes all the time, such as a position, and `On Change` for the rest. Turn `Spawn` off, except for what a new player needs at once
- For health, send `synced_health`. Clients take a drop as damage, so animations and sounds play there as well
- For a one-time event, use an `@rpc` and call it with `rpc_id()` for each peer in `Lobby.loaded_peers`, as `Weapon` does. `rpc()` also reaches clients that are still loading the level, which do not have the node yet
- Do not free a node that came with the level while online. Clients that join later would still get it. Hide it, as `Obstacle` does

## Not there yet

- Clients do not predict their own movement, so the player reacts after the round trip to the server. Movement is also not smoothed between updates
- WebSockets send everything in order, so on a bad connection one lost packet delays all that follow. This also goes for `unreliable` calls
- There are no player names or passwords
- A client cannot choose the level of the server
