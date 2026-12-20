# Project memory — Style Rank

Memories live beside the repo so they survive a move and reach cloud sessions.
One file per fact; this index is loaded each session.

- [Line-ending gate recipe](line-ending-gate-recipe.md) — `--check` failing on Windows is CRLF, not drift; never fix it with `git add --renormalize`.
- [Vendored patch discarded](vendored-patch-discarded-2026-09-22.md) — the old local GameUI.lua fix is upstream now; do not resurrect it.
- [Email in the Beads export](beads-email-in-export-accepted.md) — approved for the public repo on 2026-12-20; not a sweep finding.
- [Run init.lua outside the game](run-init-lua-outside-the-game.md) — scoring changes can be tested on LuaJIT with stubs; proves our logic, not the game's behaviour.
- [Trace in game before fixing](trace-in-game-before-fixing.md) — for bugs seen only in game, hand over a tracing copy first; what is drawn can differ from the number.
