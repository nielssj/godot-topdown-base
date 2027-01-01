#!/bin/bash

# Adds a web build to the GitHub Pages site, or removes one. The site is the gh-pages branch:
#   /                   the build of the default branch
#   /preview/<branch>/  throw-away builds of other branches
# The branch always has a single commit, so replaced builds do not pile up in the repository.
#
# Usage: publish_pages.sh publish <web build zip> [<directory>]
#        publish_pages.sh remove <directory>

PAGES_BRANCH=gh-pages
PREVIEWS=preview

usage() {
    echo "Usage: $0 publish <web build zip> [<directory>] | remove <directory>"
    exit 1
}

COMMAND=$1
case "$COMMAND" in
    publish) ZIP=$2; DIR=$3; [ -f "$ZIP" ] || usage ;;
    remove) DIR=$2; [ -n "$DIR" ] || usage ;;
    *) usage ;;
esac

SITE=$(mktemp -d) || exit 1
trap 'rm -rf "$SITE"; git worktree prune' EXIT

# Changes the site in $SITE
change_site() {
    if [ "$COMMAND" = remove ]; then
        rm -rf "${SITE:?}/$DIR"
        return
    fi
    if [ -n "$DIR" ]; then
        rm -rf "${SITE:?}/$DIR"
    else
        # The previews are inside the main build's directory
        find "$SITE" -mindepth 1 -maxdepth 1 ! -name .git ! -name "$PREVIEWS" -exec rm -rf {} +
    fi
    mkdir -p "$SITE/$DIR" && unzip -q "$ZIP" -d "$SITE/$DIR" || return 1
    # Keep it out of search engines. Done here and not in the export preset, which itch.io builds use too
    sed -i 's|<head>|<head><meta name="robots" content="noindex">|' "$SITE/$DIR/index.html" || return 1
    # Serve the files as they are, without a Jekyll build
    touch "$SITE/.nojekyll"
}

# Another branch may be published at the same time. The push is then refused, so start over from its site
for attempt in 1 2 3 4 5; do
    OLD=$(git ls-remote origin "refs/heads/$PAGES_BRANCH") || exit 1
    OLD=${OLD%%[[:space:]]*}

    git worktree remove --force "$SITE" 2>/dev/null
    if [ -n "$OLD" ]; then
        git fetch -q --depth=1 origin "$OLD" && git worktree add -q --detach "$SITE" "$OLD" || exit 1
    elif [ "$COMMAND" = remove ]; then
        echo "There is no site yet, so nothing to remove"
        exit 0
    else
        git worktree add -q --detach "$SITE" HEAD && git -C "$SITE" rm -rfq . || exit 1
    fi

    if [ "$COMMAND" = remove ] && [ ! -e "$SITE/$DIR" ]; then
        echo "Nothing is published at $DIR"
        exit 0
    fi

    change_site || exit 1
    git -C "$SITE" add -A -f || exit 1
    TREE=$(git -C "$SITE" write-tree) || exit 1
    COMMIT=$(git -c user.name="github-actions[bot]" \
        -c user.email="41898282+github-actions[bot]@users.noreply.github.com" commit-tree "$TREE" -m "Site after: $COMMAND ${DIR:-main build}") || exit 1

    if git push -q --force-with-lease="$PAGES_BRANCH:$OLD" origin "$COMMIT:refs/heads/$PAGES_BRANCH"; then
        echo "Done: $COMMAND ${DIR:-main build}"
        exit 0
    fi
    echo "Push $attempt was refused, trying again"
    sleep $((attempt * 2))
done

echo "Could not update $PAGES_BRANCH"
exit 1
