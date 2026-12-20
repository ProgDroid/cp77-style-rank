---
name: check-the-look-outside-the-game
description: "For any change to how the meter looks or where it sits, draw meter.lua's real calls over a game screenshot with tools/draw_meter.py before asking the owner to look; tests alone passed on a broken look"
metadata:
  node_type: memory
  type: project
  originSessionId: dfc2e721-5ad2-42d6-891f-b1e1abeaab41
  modified: 2026-12-20T19:00:00.609Z
---

`tools/draw_meter.py` turns the calls `meter.lua` really makes into a picture, with a
game screenshot as the background if there is one. On 2026-12-20 it confirmed the letter
shapes and the meter's new place before the owner saw either.

**Why:** "was it drawn" is not "can it be seen". The first plan for the meter had tests
that passed while the hit ghosts sat hidden behind the outline and the outline grew
spikes; a review that simulated the geometry found both. And the owner's time in game is
the scarce part: one screenshot from them gave every measurement for the placement.

**How to apply:**

- Ask for one full screenshot, measure the game's interface on it as shares of screen
  height, put those numbers in the tests, then draw over the same screenshot.
- A test about the look should assert what is left visible (how far a ghost sticks out
  past the outline), not that a call happened.
- It cannot show sharpness, the real font or frame rate. Those need the game, as in
  [[trace-in-game-before-fixing]]. The stubs are those of [[run-init-lua-outside-the-game]].
