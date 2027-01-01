#!/bin/bash

# Exports the game with one preset and zips it. The export_<platform>.sh scripts call this.
# Usage: export.sh <preset name> <platform>
#   Exports to dist/<platform>/ and packages that as dist/<game name>-<platform>.zip

PRESET=$1
PLATFORM=$2

if [ -z "$PRESET" ] || [ -z "$PLATFORM" ]; then
    echo "Usage: $0 <preset name> <platform>"
    exit 1
fi

# Use GODOT_PATH environment variable if set, otherwise use default path
GODOT_EXECUTABLE=${GODOT_PATH:-'godot'}
GAME_NAME=${GAME_NAME:-'godot-topdown-base'}

if [ -z "$RELEASE_VERSION" ]; then
    echo "Warning: RELEASE_VERSION environment variable is not set, using 'dev'"
    RELEASE_VERSION="dev"
fi

# Create export directory if it doesn't exist
mkdir -p "dist/$PLATFORM"

# Restore project.godot when the script ends, however it ends. The backup is outside the project,
# so Godot does not pack it
PROJECT_FILE="$PWD/project.godot"
EXPORT_LOG=$(mktemp) && PROJECT_BACKUP=$(mktemp) && cp "$PROJECT_FILE" "$PROJECT_BACKUP" || exit 1
cleanup() {
    trap '' INT TERM HUP # A second signal must not cut the restore short
    cp "$PROJECT_BACKUP" "$PROJECT_FILE" && rm -f "$PROJECT_BACKUP"
    rm -f "$EXPORT_LOG"
}
trap cleanup EXIT

# Inject RELEASE_VERSION into project.godot (replaces whatever version is currently set)
sed -i "s/config\/version=\"[^\"]*\"/config\/version=\"$RELEASE_VERSION\"/" project.godot

echo "Set project.godot config/version to: $RELEASE_VERSION"

echo "Exporting $PRESET build..."

# Godot does not log the errors of an earlier export again when it reuses its export cache
rm -rf .godot/exported

# Run Godot export with the correct path, keeping a copy of the output
"$GODOT_EXECUTABLE" --headless --export-release "$PRESET" 2>&1 | tee "$EXPORT_LOG"

# Store the export exit code
EXPORT_EXIT_CODE=${PIPESTATUS[0]}

# Godot can exit with 0 after a broken export, so errors in the output fail it too
if ! bash "$(dirname "$0")/check_export_log.sh" "$EXPORT_LOG" && [ $EXPORT_EXIT_CODE -eq 0 ]; then
    EXPORT_EXIT_CODE=1
fi

if [ $EXPORT_EXIT_CODE -eq 0 ]; then
    echo "Export successful, creating zip file..."
    
    # Create zip file in dist folder
    cd "dist/$PLATFORM"
    zip -r "../${GAME_NAME}-${PLATFORM}.zip" .
    cd ../..
    
    # Clean up individual files
    rm -rf "dist/$PLATFORM"
    
    echo "$PRESET build packaged as ${GAME_NAME}-${PLATFORM}.zip"
else
    echo "Export failed with exit code: $EXPORT_EXIT_CODE"
fi

exit $EXPORT_EXIT_CODE
