---
name: simulate-balance-like-the-game
description: "when tuning the style meter by simulation, give every play style the same takedowns and incoming fire, and model reloads; the owner judges numbers by how the game plays"
metadata:
  node_type: memory
  type: feedback
  modified: 2026-12-20T23:23:37.482Z
---

Before showing the owner a balance table, make sure the simulated fights could happen in the game
and that the rows differ only in what is being compared.

**Why:** on 2026-12-20 two tables were wrong in ways the owner or a reviewer caught, not me.
I gave the spraying row a takedown every second and the headshot row one every two, so spraying
looked faster for a reason that had nothing to do with aim. Then I simulated 60 seconds of
automatic fire without a reload, and nearly sold the owner a 2-second rapid-fire window they
rejected: "you can't spray THAT much in this game". With magazines modelled, 1 second was enough.

**How to apply:**

- Hold takedowns, incoming fire and fight length equal across rows. Add a slow-shooter row
  (one headshot every 2 to 3 s): the owner's traced fight landed about one hit every 4 s.
- Model magazines and reloads for automatic weapons (3.3 s of fire, then 2 s, was the guess used).
- State which inputs are assumptions next to the table, and how close a "reaches B" result is to
  the boundary.
- Use `tools/balance-sim/` (since 2026-12-20): it drives the real `init.lua`, so its numbers are the
  mod's own. Give it an older copy of the mod as its argument to compare before and after. The
  first simulations were scratch and lost; their table is in
  `docs/superpowers/specs/2026-12-20-headshots-and-balance-design.md`.
- Once there is a logged fight, replay it instead of inventing one:
  `tools/balance-sim/replay.py`. Check first that the old numbers reproduce the log's peak,
  then compare variants. On 2026-12-21 this turned "maybe a bit too generous" into one changed
  number (being hit costs up to 35), and the next fight "feels good".
- A new rule that presses on a balance the owner has just judged "feels good" gets a before/after
  table on the same rows, with a gentler variant beside it. On 2026-12-20 the repetition rule as
  first agreed took a letter off every one-weapon fight; shown that, the owner picked the gentler
  variant at once.

Related: [[run-init-lua-outside-the-game]], [[trace-in-game-before-fixing]].
