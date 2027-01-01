# Audio

Each scene owns its sounds as `AudioStreamPlayer` nodes. There is no audio autoload or sound manager ([why](https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_regular_nodes.html)). Every player uses the `Music` or `SFX` bus, never `Master`, so the two can be mixed separately (`default_bus_layout.tres`).

The base comes without audio files. Put them in `audio/` and record the source and licence of every file in [audio/LICENSES.md](../audio/LICENSES.md).

## Adding a sound

1. Add an `AudioStreamPlayer` to the scene that makes the sound, and set its bus to `SFX`. Use `AudioStreamPlayer3D` if it should come from a place in the level
2. Call `play()` from the script that owns the action, only when the action does something. A player without a stream is silent, so the sound itself can be picked later
3. Use an `AudioStreamRandomizer` as the stream for sounds that repeat a lot, such as footsteps

Balance a sound by the volume on its node. A sound that has to outlive its scene (e.g. of something that is destroyed) is cut off by `queue_free()`: wait for the `finished` signal first.

## Music

`MusicPlayer` (`core/MusicPlayer.gd`) is an `AudioStreamPlayer` that fades. Add one node per track to the scene that decides what plays, and set its bus to `Music`.

- `fade_in()` and `fade_out()`: call them on two tracks at once to cross-fade. The fade goes up to the volume set on the node
- A faded out track resumes where it went silent. Call `rewind()` to start it over
- `start_seconds` skips an intro, also when looping (MP3 and Ogg only)
- For looping, turn on `Loop` in the import settings of the file

## Pausing and restarting

- The pause menu pauses the whole tree, sounds and music included. Set the process mode of a music node to `Always` to let it play on
- Restarting reloads the main scene, so music in it starts over
