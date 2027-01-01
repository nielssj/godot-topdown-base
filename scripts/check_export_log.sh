#!/bin/bash

# Godot exits with 0 even when an export is broken (e.g. a resource failed to load or the
# pack could not be written), so look for errors in its output instead.
# Usage: check_export_log.sh <log file>. Exits with 1 and lists the errors if there are any.

# One error is ignored: a GridMap with "Bake Navigation" on logs it once per cell when its scene
# is instantiated outside the tree, which the exporter does. It asks for its global transform too
# early, and sets it again on entering the tree, so the exported navigation is complete. Only
# this message from this engine function is skipped.
ERRORS=$(awk '
    function report() { if (held != "") print held; held = "" }
    {
        sub(/\r$/, "")
        gsub(/\033\[[0-9;]*m/, "")
    }
    held != "" && /^ +at: get_global_transform \(scene\/3d\/node_3d\.cpp:[0-9]+\)$/ { held = ""; next }
    { report() }
    $0 == "ERROR: Condition \"!is_inside_tree()\" is true. Returning: Transform3D()" { held = $0; next }
    /ERROR:/ { print }
    END { report() }
' "$1") || exit 1

if [ -n "$ERRORS" ]; then
    echo "Export reported errors:"
    echo "$ERRORS"
    exit 1
fi
