#!/bin/bash

TEST_LOG=$(mktemp) || exit 1
trap 'rm -f "$TEST_LOG"' EXIT

godot --headless -s --path "$PWD" addons/gut/gut_cmdln.gd "$@" 2>&1 | tee "$TEST_LOG"
EXIT_CODE=${PIPESTATUS[0]}

# GUT skips a test file it cannot load (e.g. a parse error or a missing preload) and still
# exits with 0, so look for skipped files in its output
SKIPPED=$(grep -oE 'Failed to load script "res://tests/[^"]*"|Ignoring script res://tests/[^ ]* because.*' "$TEST_LOG")
if [ -n "$SKIPPED" ]; then
    echo "Some test files did not run:"
    echo "$SKIPPED"
    [ "$EXIT_CODE" -eq 0 ] && EXIT_CODE=1
fi

# GUT also exits with 0 when it runs nothing, e.g. without the class cache or when no test matches
# the arguments. The number of tests is in the totals, which it only prints after a real run
if ! grep -qE '^Tests +[1-9]' "$TEST_LOG"; then
    echo "No tests ran. In a fresh checkout, run 'godot --headless --import' first."
    [ "$EXIT_CODE" -eq 0 ] && EXIT_CODE=1
fi

exit "$EXIT_CODE"
