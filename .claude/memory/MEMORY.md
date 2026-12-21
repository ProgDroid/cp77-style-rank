# Project memory — Style Rank

Memories live beside the repo so they survive a move and reach cloud sessions.
One file per fact; this index is loaded each session.

- [Line-ending gate recipe](line-ending-gate-recipe.md) — `--check` failing on Windows is CRLF, not drift; never fix it with `git add --renormalize`.
- [Vendored patch discarded](vendored-patch-discarded-2026-09-22.md) — the old local GameUI.lua fix is upstream now; do not resurrect it.
- [Email in the Beads export](beads-email-in-export-accepted.md) — approved for the public repo on 2026-12-20; not a sweep finding.
- [Run init.lua outside the game](run-init-lua-outside-the-game.md) — scoring changes can be tested on LuaJIT with stubs; proves our logic, not the game's behaviour.
- [Trace in game before fixing](trace-in-game-before-fixing.md) — for bugs seen only in game, trace first; a silent hook can mean another route, so log each step and ask what V has installed.
- [Check the look outside the game](check-the-look-outside-the-game.md) — draw meter.lua's real calls over a screenshot with `tools/draw_meter.py`; passing tests did not mean it could be seen.
- [Offer looks as clickable mockups](offer-looks-as-clickable-mockups.md) — two or three animated options within what CET can draw, plus a pick; the owner decided in one message.
- [Install while the game runs](install-while-the-game-runs.md) — copy the files in and let the owner reload the mods; do not ask them to close the game.
- [Simulate balance like the game](simulate-balance-like-the-game.md) — replay a logged fight when there is one; otherwise equal takedowns and incoming fire, reloads modelled.
