# Web builds

The game can be played in a browser. The **Publish Web Build** workflow puts these builds on the repository's GitHub Pages site:

| Build | Published | Address |
|---|---|---|
| Main | On every merge to `main` | `https://<owner>.github.io/<repository>/` |
| Throw-away | By hand, from any branch | `https://<owner>.github.io/<repository>/preview/<branch>/` |

The corner of the game shows the commit it was built from. Browsers may keep showing the previous build for about 10 minutes.

## Publishing a throw-away build

1. Open **Actions > Publish Web Build** on GitHub and choose **Run workflow**
2. Choose the branch under "Use workflow from" and run it
3. Open the finished run. The link to the game is in its summary

Running it again replaces the build of that branch. Deleting the branch removes it. The branch needs this workflow, so merge `main` into a branch from before it was added.

## Setup

Do this once in every repository made from this one:

1. Merge to `main`, or run the workflow. The first run creates the `gh-pages` branch
2. Under **Settings > Pages**, deploy from the branch `gh-pages`, folder `/ (root)`

**The site is public**, also when the repository is private. Search engines are asked not to list it, but anyone with the link can play. GitHub only has private sites for organizations on Enterprise Cloud. Pages for a private repository needs a paid plan, such as GitHub Pro.

A build is about 37 MB, and a site can be at most 1 GB.

## How it works

- `scripts/export_web.sh` exports the `Web` preset to `dist/godot-topdown-base-web.zip`, with `index.html` at the top, as itch.io expects. Releases have this file too, so publishing it there only needs a `butler push` in `scripts/publish.sh`
- `scripts/publish_pages.sh` changes one directory of the `gh-pages` branch and leaves the other builds alone. The branch always has a single commit, so old builds do not pile up. Do not edit it by hand
- The export has no thread support, so it needs no special headers from the web server

## Making the game work in a browser

- Quitting only freezes the page, so check `GameManager.can_quit()` before offering it
- Joining a server does not work, so the level selector does not offer it. See [multiplayer.md](multiplayer.md)
- Characters missing from the font show as boxes, because a browser has no system fonts to fall back on. Godot's default font has no arrows or emoji
- Audio effects on buses do not work with the default playback type. See [Godot's documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) for this and other limits
- Textures are only compressed for desktop, and there are no touch controls, so play on a computer
