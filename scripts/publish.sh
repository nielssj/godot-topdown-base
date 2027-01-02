#!/bin/bash

# Uploads the builds of a release to itch.io. Stops at the first upload that fails
set -e

# Game configuration
GAME_NAME=${GAME_NAME:-'godot-topdown-base'}

# Itch.io configuration
ITCH_USER=${ITCH_USER:-'chorage'}
ITCH_GAME=${ITCH_GAME:-$GAME_NAME}

# Check if RELEASE_VERSION is set
if [ -z "$RELEASE_VERSION" ]; then
    echo "Error: RELEASE_VERSION environment variable is not set"
    echo "Usage: RELEASE_VERSION=vX.Y.Z $0"
    exit 1
fi

# Windows
butler push dist/$GAME_NAME-windows-$RELEASE_VERSION.zip $ITCH_USER/$ITCH_GAME:windows --userversion $RELEASE_VERSION

# Linux  
butler push dist/$GAME_NAME-linux-$RELEASE_VERSION.zip $ITCH_USER/$ITCH_GAME:linux --userversion $RELEASE_VERSION

# Web, played on the itch.io page itself. That needs some settings on itch.io once, see docs/web-builds.md
butler push dist/$GAME_NAME-web-$RELEASE_VERSION.zip $ITCH_USER/$ITCH_GAME:web --userversion $RELEASE_VERSION

GAME_URL="https://$ITCH_USER.itch.io/$ITCH_GAME"
echo "Published to $GAME_URL"
if [ -n "$GITHUB_STEP_SUMMARY" ]; then
    echo "### [Play $RELEASE_VERSION on itch.io]($GAME_URL)" >> "$GITHUB_STEP_SUMMARY"
fi
