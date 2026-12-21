# Cyberpunk Style Rank

DMC/Ultrakill inspired mod that adds a Style Rank system in Cyberpunk 2077

Click the thumbnail below to see the latest version of the mod in action
[![Showcase of current version](https://i.ytimg.com/vi/rsPF2f2BhGY/maxresdefault.jpg)](https://www.youtube.com/watch?v=rsPF2f2BhGY)

> **Status:** built for game patch 1.6 and running on 2.51, where it has been played
> in a few short sessions. The balance has been retuned for 2.x but not yet played.
> See [`docs/compatibility-2x.md`](docs/compatibility-2x.md).

## Requirements

- A copy of Cyberpunk 2077
- [Cyber Engine Tweaks](https://github.com/yamashi/CyberEngineTweaks)

## Installation

Extract into Cyber Engine Tweaks mod folder:

```
<game folder>/bin/x64/plugins/cyber_engine_tweaks/mods
```

## Development

### Vendored dependencies

`cet-kit/` holds modules copied from
[psiberx/cp2077-cet-kit](https://github.com/psiberx/cp2077-cet-kit). They are
committed so that downloading the repo as a ZIP gives a working mod folder, but
they are not ours to edit. `deps.lock` pins the upstream commit and a SHA-256
per file, and CI fails if the two disagree.

```sh
./scripts/update-deps.sh            # install the pinned commit
./scripts/update-deps.sh --check    # verify the tree matches deps.lock
./scripts/update-deps.sh --upgrade  # move the pin to upstream HEAD
```

A weekly workflow runs `--upgrade` and opens a pull request when upstream
moves.

**Do not patch anything under `cet-kit/` in place.** An earlier local fix to
`GameUI.lua` sat there unreviewed for years and contained a nil dereference.
Fixes belong upstream; then re-pin.

### Diagnostics

`tools/style-rank-probe/` is a standalone, read-only CET mod that reports what
the combat hooks actually receive on the patch you are running. It exists to
answer the open questions in [`docs/compatibility-2x.md`](docs/compatibility-2x.md)
with observed values rather than guesses. It changes nothing in game.

### Tests

```sh
uv run --no-project --with lupa==2.9 python tests/run.py
```

They run the mod on LuaJIT with the game stubbed, so they check its own logic,
not how the game behaves. The command needs [uv](https://docs.astral.sh/uv/).

`tools/draw_meter.py` draws the meter as a picture, over a screenshot of the game if
you give it one. Its first lines show how to run it.

`tools/redscript_callers.py` lists which functions call a given one in the installed game's
compiled scripts, for when a hook never fires.

### Linting

```sh
luacheck .
shellcheck scripts/update-deps.sh
./scripts/update-deps.sh --check
```

`.luacheckrc` declares the globals Cyber Engine Tweaks injects, so anything else
undefined is flagged. It excludes `cet-kit/`, which is vendored and verified by
checksum instead.

## To Do

- Hook style meter gain to more actions (e.g. wall bounced shots)
- Buffs and bonuses based on style rank + skill tree
- Implement `repetitionModifier` so repeating one attack stops paying full value
- Re-verify against game 2.x (see [`docs/compatibility-2x.md`](docs/compatibility-2x.md))
