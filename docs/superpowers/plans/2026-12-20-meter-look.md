# New Meter Look Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the style meter's progress bar with a big rank letter that fills up, slams in on rank ups and tears into ghosts on hits, and drop CPStyling.

**Architecture:** A new `meter.lua` owns the look: letter shapes, effect timers and drawing. It knows nothing about scoring. `init.lua` keeps the scoring, tells the meter what happened, and loses everything CPStyling.

**Tech Stack:** Lua on LuaJIT (5.1 semantics), CET 1.39.2 ImGui bindings. Tests run on LuaJIT through Python's `lupa`.

**Spec:** `docs/superpowers/specs/2026-12-20-meter-look-design.md`. The mockup beside it (`2026-12-20-meter-look-mockup.html`) is the reference for every shape, colour, size and timing not written here.

Revised after `docs/superpowers/reviews/2026-12-20-meter-look-plan-redteam.md`; the owner approved the changes.

## Global Constraints

- Everything is declared `local`: CET shares globals between mods.
- Never edit `cet-kit/`.
- Scoring, drain, when the meter shows and hides, the titles and the game's own messages do not change.
- No blur, rotated images, image files or fonts. Shapes are convex quads and triangles only.
- Size follows screen height only.
- Say "checked with stubs" for anything not seen in game.
- Commits go straight to `main`, as this repo does. No pushing without asking the owner.

## Review Focus

1. Other screens (1920x1080, 1280x800): the resting meter is fully on screen and keeps its shape. (Task 2)
2. Automatic fire at 15 hits a second: the letter is calm part of the time, never torn throughout. (Task 1)
3. The meter hides in the middle of a slam (scanner, menu): it comes back calm, at the right level. (Task 1)
4. A long frame after loading (`dt` of 5 seconds): the level does not overshoot and no timer goes negative. (Task 1)
5. Hits at SSS with a full meter: hit effect, but no slam, since there is no rank up. (Task 3)

---

### Task 1: Letters and effects

**Files:**
- Create: `meter.lua`, `tests/run.py`, `tests/meter_test.lua`
- Modify: `.luacheckrc` (let `tests/` set the stubbed globals)

**Interfaces:**
- Produces, from `require("meter")`:
  - `Meter.glyphs[ch] = { loops = {...}, pieces = {...} }` for `D C B A S`; points are `{x, y}` in a box 100 wide and 140 high, not yet slanted. `loops[1]` is the outline, the others are holes.
  - `Meter.new()` returns a meter with fields `level` (0 to 100), `slam`, `hitFx`, `shake` (each 0 to 1), `time`
  - `meter:update(dt, fill, visible)`, `meter:hit()`, `meter:hurt()`, `meter:rankUp()`, `meter:rankDown()`, `meter:reset()`
  - `meter:tear()` returns `math.max(hitFx * 0.45, slam)`

- [x] **Step 1: Write the runner.** `tests/run.py` starts `lupa.luajit21`, puts the repo root on `package.path`, runs every `tests/*_test.lua`, prints each test name with ok or FAIL, and exits 1 on any failure or if it found no tests. A test file returns a table of `name = function`.

  Run with: `uv run --no-project --with lupa==2.9 python tests/run.py`

- [x] **Step 2: Write the failing tests** in `tests/meter_test.lua`:
  - `pieces_cover_the_letter`: for each letter, at every grid point (x from 1.3, y from 0.7, step 2.5), being inside any piece equals being inside the loops by the even-odd rule. The test also asserts that it saw points both inside and outside.
  - `pieces_are_convex_and_clockwise`: 3 or 4 points each; every turn is clockwise on screen (y down).
  - `slam_settles`: after `rankUp()`, `slam == 1` and `level == 0`; after 0.2 s of 1/60 steps it is above 0; after 0.5 s it is 0.
  - `hit_settles`: after `hit()`, `hitFx == 1`; after 0.25 s it is 0.
  - `hurt_does_not_tear`: after `hurt()`, `shake == 1` and `tear() == 0`.
  - `rank_down_has_no_slam`: `rankUp()`, then `rankDown()`: `slam == 0`, `level == 100`.
  - `rapid_hits_leave_calm_frames`: at 5, 10, 15 and 20 hits a second, for 4 s at 60 fps, at least 40% of the frames have `tear() < 0.03`.
  - `level_glides`: from 0 towards 50, one 1/60 step lands strictly between; 1 s of steps is within 0.1 of 50.
  - `long_frame`: `update(5, 50, true)` after `rankUp()`, `hit()` and `hurt()` gives `level == 50` and all three timers at 0.
  - `hidden_meter_drops_effects`: `rankUp()`, then `update(0.016, 40, false)` gives `tear() == 0`, `shake == 0`, `level == 40`.

- [x] **Step 3: Run them.** Expected: FAIL, module `meter` not found.

- [x] **Step 4: Implement in `meter.lua`.**
  - Loops: copy the table `G` from the mockup. Split each letter into convex pieces by hand, meeting at shared edges; the first test is the judge.
  - Fade per second: slam 2.6, hit 5, shake 4, never below 0. The level moves by `(fill - level) * min(1, dt * 10)`.
  - `hit()` restarts the effect only when it has fully faded and then rested for 0.15 s (simulated: the letter is
    whole for about half of automatic fire). `rankUp()` ignores the rest.
  - `reset()` zeroes the level and the timers.

- [x] **Step 5: Run the tests and `luacheck .`** Expected: all ok, 0 warnings.

- [x] **Step 6: Commit** `feat: add the letters and effects for the new meter`.

### Task 2: Drawing

**Files:**
- Modify: `meter.lua`, `tests/meter_test.lua`

**Interfaces:**
- Consumes: Task 1's fields and `glyphs`.
- Produces: `meter:draw(rank, title)`, `rank` 0 to 6, called from `onDraw`. Also `Meter.layout(rank, screenW, screenH)`, returning `x, y, scale` of the resting letters in pixels.

- [x] **Step 1: Write the failing tests**, with an `ImGui` stub that raises on any name outside a list copied from CET 1.39.2, records each draw call, with its points, colour and the clip in force, and counts `Begin`/`End` and `PushClipRect`/`PopClipRect`:
  - `resting_meter_is_on_screen`: at 3440x1440, 2560x1440, 1920x1080 and 1280x800, every rank, all points are inside the screen, and the title's right edge too.
  - `shape_does_not_stretch`: the letter's width divided by its height is equal, within 1%, at 3440x1440 and 1280x800.
  - `pushes_match_pops`: for every rank, at rest, mid-slam and mid-hit, both pairs balance, and at least 20 shapes were drawn.
  - `ghosts_only_when_torn`: the ghost colours `#ff2a4a` and `#00e5ff` are absent at rest and after `hurt()`, present after `hit()` and `rankUp()`.
  - `ghosts_show_past_the_outline`: at `hitFx = 0.5`, the ghost's offset exceeds the outline's reach beside a stem, `6 * k * sqrt(1 + 0.18^2)`, by at least 2 units.
  - `outline_has_no_spikes`: for each letter, no point of the dark outline is further from the letter than a 6-unit mitred outline reaches.
  - `fill_follows_level`: shapes in the rank's colour are clipped at a top edge which at level 25 is lower on screen than at level 75, and at level 0 no filled area shows.

- [x] **Step 2: Run them.** Expected: the new ones FAIL, `draw` is nil.

- [x] **Step 3: Implement `draw` and `layout`,** following `meter(g)` in the mockup, with these differences because ImGui is not a canvas:
  - **Placement:** the box is 400 by 240 units, one unit is `screenH / 1440 * 1.35` pixels, its left edge is at `screenW * 0.98 - 400 units`, its top at `screenH * 0.36`.
  - **Window:** flags `NoDecoration + NoBackground + NoInputs + NoNav + NoSavedSettings + NoFocusOnAppearing + NoBringToFrontOnFocus + NoMove`. Draw through `GetWindowDrawList()`, inside one full-screen `PushClipRect(0, 0, screenW, screenH, false)`, so the window's own size does not cut the slam. Inner clips pass `true`.
  - **Order:** finish one letter before starting the next (dark outline, grey body, coloured fill, white level line, thin outline), so a later letter covers the one before.
  - **Dark outline:** built from `loops`, not from `pieces`, which would grow spikes: one 6-unit-wide rectangle on the outer side of each loop edge, plus one mitre quad at each outward corner, in the letter's own scale. Draw body and fill pieces pushed out by half a pixel, which closes hairlines.
  - **Thin outline:** `ImDrawListAddLine` along the loops, 2 units thick.
  - **No see-through letters:** overlapping pieces would show seams. The white flash blends the colours towards white instead, and ghosts are opaque, drawn only when `tear >= 0.03`, offset `6.2 * k + tear * 16` units, where `k` is the letter's current scale, so they start at the outline's edge. Streaks are single quads and may be transparent.
  - **Slices:** 9 bands when `tear() >= 0.03`, as in the mockup. Skip pieces that miss the band.
  - **Title:** size `38` units (ImGui sizes are line heights, so this matches the mockup's 28), top at 187 units, centred at 200. Width is `CalcTextSize(title) * size / GetFontSize()`.
  - **Colours:** from the mockup's `COL`, through `GetColorU32(r, g, b, a)`, once per colour per draw.

- [x] **Step 4: Run the tests and `luacheck .`** Expected: all ok, 0 warnings.

- [x] **Step 5: Look at it.** Turn the recorded calls into an SVG in the scratchpad (polygons with their clips) for all seven ranks at rest, S after a hit and SSS mid-slam, and compare with the mockup by eye. Fix what differs. Count the calls at SSS mid-slam and note the number in the commit body.

- [x] **Step 6: Commit** `feat: draw the rank letter as the meter`.

### Task 3: Wire it in and drop CPStyling

**Files:**
- Modify: `init.lua`, `README.md`, `CLAUDE.md`, `.github/workflows/ci.yml`, `docs/parking-lot.md`, `.claude/memory/run-init-lua-outside-the-game.md`
- Test: `tests/init_test.lua`

**Interfaces:**
- Consumes: `Meter.new()` and the methods of Tasks 1 and 2.
- Produces: the mod's returned object has a `meter` field, for tests.

- [x] **Step 1: Write the failing tests**, loading the real `init.lua` with the stubs from the memory file, plus the hooks of `registerForEvent` kept so that `onUpdate` and `onDraw` can be called. `GetMod` fails the test if called.
  - `works_without_other_mods`: combat starts, `onDraw` runs, the meter is drawn.
  - `dealing_damage_tears`: `OnHit` on a hostile NPC gives `meter.hitFx == 1` and style up by 21.
  - `rank_up_slams`: from 95, the same hit gives rank 1 and `meter.slam == 1`.
  - `no_slam_at_the_top`: rank 6 at 100, a hit gives `slam == 0` and `hitFx == 1`.
  - `being_hit_shakes`: `OnHit` on the player by an NPC gives `shake == 1`, `hitFx == 0`, style down by 12.
  - `fall_damage_shakes`, and `drain_and_heals_do_not_shake`.
  - `drain_rank_down_has_no_slam`: rank 2 at 0.01, one tick gives rank 1, `slam == 0`.
  - `combat_end_resets`: state 2 gives `level == 0`, nothing drawn.

- [x] **Step 2: Run them.** Expected: FAIL, `GetMod` was called.

- [x] **Step 3: Change `init.lua`.**
  - Remove `CPS`, `enabled`, the `GetMod` block, `styleBackgroundColours`, `styleColours` and the `colour` and `background` fields.
  - `dealtDamage` calls `hit()`; `tookDamage` calls `hurt()`; a successful `nextRank` in `increaseStyle` calls `rankUp()`, a successful `previousRank` in `reduceStyle` calls `rankDown()`; `resetStyleMeter` calls `reset()`.
  - `onUpdate` calls `meter:update(delta, styleRankPercentage, isDisplaying())` every frame, after the tick. `onDraw` is only `if displaying then meter:draw(rank, title) end`.

- [x] **Step 4: Remove CPStyling from the docs.** README: the requirement, and a line on running the tests. `CLAUDE.md`: the `GetMod()` bullet keeps its general lesson and loses the CPStyling part; "There is no committed test harness" and "Before pushing" now name `tests/run.py`. The memory recipe: `GetMod` is no longer needed, and the tests are committed. Parking lot: the scoring-test entry goes, since it is done. `compatibility-2x.md` keeps its one mention, since it records how that run was done.

- [x] **Step 5: Run the tests in CI.** One more job in `.github/workflows/ci.yml`, `test`, running `tests/run.py` with the pinned `lupa`.

- [x] **Step 6: Check.** Stage first, since `git grep` skips untracked files. `git grep -n -i -E 'cp ?styling|\bCPS\b' -- ':!docs' ':!.beads'` finds only `NEXT.md`, which Task 4 rewrites. Tests, `luacheck .`, `shellcheck scripts/update-deps.sh` and `./scripts/update-deps.sh --check` all pass.

- [x] **Step 7: Commit** `feat: replace the style bar with the rank letter and drop CPStyling`.

### Task 4: Put it in the game

Game mods folder: `I:\SteamLibrary\steamapps\common\Cyberpunk 2077\bin\x64\plugins\cyber_engine_tweaks\mods`

- [x] **Step 1: Check that the game is not running** (`Cyberpunk2077.exe`). If it is, ask the owner to close it.
- [x] **Step 2: Build the rank tour** in the scratchpad, as its own mod `style-rank-tour`: a copy of `meter.lua` and a small `init.lua` that, without any combat, steps D to SSS, 4 seconds each, with a hit every 0.7 s, one hurt per rank, then starts over. Run it against the stubs first.
- [x] **Step 3: Install.** Copy `init.lua`, `meter.lua`, `README.md`, `cet-kit/` into `mods/style-rank`, and the tour beside it. Compare hashes with the repo. Delete the old `CLAUDE.md` and `NEXT.md` there: they still mention CPStyling.
- [x] **Step 4: Delete `mods/CPStyling`,** as the owner asked. Leave `mods-2024/CPStyling`: it is part of the set-aside 2024 mods, and the old `stylish_combat` there uses it.
- [x] **Step 5: Hand off.** Keep cp77stylerank-93n open, with a note, until the owner has seen it in game. Commit a dirty `.beads/issues.jsonl` on its own, then update `NEXT.md` and commit it alone, subject starting `handoff:`. "Try this": start the game, watch the tour (it shows as soon as a save is loaded), delete `style-rank-tour`, then fight. "Tell me if": blurry or split letters, wrong size or place, hard to read in daylight, stutter on rank ups.
