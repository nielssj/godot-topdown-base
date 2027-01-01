# Development guidelines

Read this before writing code or tests, and before proposing tests for an issue.

## Running the tests

```
bash ./tests/run_tests.sh
```

Arguments are passed on to GUT:

| Argument | Runs |
|---|---|
| `-gselect=test_player` | Only the scripts with `test_player` in their file name |
| `-gunit_test_name=respawn` | Only the tests with `respawn` in their name |

Run the full suite before committing. The script also fails when a test file could not be loaded. Use a timeout when running it unattended, e.g. `timeout 60 bash ./tests/run_tests.sh`.

### Class cache

Godot keeps the `class_name` types in a cache in the `.godot` folder, which is not in git. Rebuild it with `godot --headless --import`:

- **In a fresh checkout or worktree**, before the first test run. Without it GUT reports missing class names and stops, and **the script still exits with 0 although no test ran**. A real run ends with a summary of the totals
- **After adding, renaming or removing a `class_name`.** Otherwise scripts that use it fail with errors like `Identifier "X" not declared in the current scope`

The import also creates the `.uid` file of a new script. Commit it with the script.

## Writing tests

Test files are in `tests/` and are named `test_<script>.gd`. Update them together with the script they test.

### What to test

- Test logic, not the engine: state changes, return values, signals, texts and data. Keep tests small and deterministic
- Do not test physics (collisions, falling) or cameras and rendering. They are brittle in headless runs
- Do not send input events in tests. They depend on focus and engine internals
- Do not load a level or the main scene to play through it. If logic sits in a scene that is hard to set up, move it to a small function that takes what it needs as arguments and test that
- Do not add tests that only check that removed behaviour stays removed

List what is left to a person as "Manual test:" with clear steps in the issue or pull request.

### Signals

- To test what happens when a signal fires, prefer `node.signal_name.emit()` over calling the connected handler (`node._on_signal_name()`). Emitting also covers the `[connection ...]` in the scene; the direct call only tests the method body
- Pass the signal itself to assertions: `assert_signal_emitted(node.signal_name)`, not `assert_signal_emitted(node, "signal_name")`. If the script does not declare the signal at the top level, add the declaration

### Shared state

- Undo changes to the scene tree in `after_each()`, such as `get_tree().paused`. They leak into the next test
- Do not read or write the player's files in `user://`. Let the script take the path, and give it a file of its own in the test

## Files

- Match the upper and lower case of file names exactly in `res://` paths. A wrong case works on Windows but fails on Linux, where the tests run on GitHub
- Document state machines with a mermaid diagram next to the script, as in [NPC.md](../entities/characters/NPC.md). See [simple_state_pattern.md](simple_state_pattern.md) for the pattern
- Update the docs together with the code they describe
