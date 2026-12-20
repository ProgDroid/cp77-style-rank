---
name: run-init-lua-outside-the-game
description: init.lua's scoring can be tested without Cyberpunk by loading the real file in LuaJIT (Python lupa) with the CET API stubbed; how, and what it cannot prove
metadata:
  type: project
---

The scoring logic in `init.lua` runs fine outside the game. First used on 2026-12-20
to reproduce the landing bug; committed as `tests/` the same day, with the command in
`CLAUDE.md`. No Lua interpreter was on PATH, but Python's `lupa` brings LuaJIT 2.1
(`import lupa.luajit21`), the same dialect CET uses.

How `tests/init_test.lua` does it: define the stubs, `loadstring` the real file, then call the captured hooks.

- `package.loaded["cet-kit/GameHUD"]` and `["cet-kit/GameUI"]`: tables of no-ops
  (`Initialize`, `ShowWarning`, `ShowMessage`; `Observe`).
- `GetMod` raises: the mod needs no other mod since the new meter.
- `registerForEvent` keeps the callbacks; the test calls `onInit`, `onUpdate`, `onDraw`.
- `Observe(class, name, fn)` stores `fn` by name: that is how a test fires `OnHit`.
- `gamedataAttackType`: a plain table of the members used.
- The file returns the `StylishCombat` object. Per case: `start()`, `resetRank()`,
  set `styleRankPercentage = 50`, fire the hook, read the difference.

**Why:** lint and checksums cannot catch a wrong score, and waiting for a game run
to find one costs the owner a play session.

**How to apply:** use it for any change to scoring (headshots, repetition, rate of
fire, stealth), with a failing case first and controls that must not move. It only
proves the mod's own logic. The stubs encode what we believe the game sends, so
event order, field names and values still need the probe or a real run: see
`docs/compatibility-2x.md`. Say "checked with stubs", never "works on 2.x".
