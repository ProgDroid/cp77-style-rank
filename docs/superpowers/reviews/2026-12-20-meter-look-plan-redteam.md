# Red-team review: new meter look plan

Reviewed 2026-12-20: `../plans/2026-12-20-meter-look.md` against its spec, the mockup, `init.lua` at
`7ae376b`, the CET 1.39.2 source and Dear ImGui 1.91.1-docking (the version CET's `xmake.lua` pins).

Verdict: the architecture, the bindings and the scoring hooks hold. Three drawing rules do not give the
approved look, and the plan's own tests would pass anyway. All three are small edits to the plan.

"Demonstrated" means simulated outside the game from the plan's and mockup's numbers. Nothing here was
seen in game. Sizes in px are at 1440p.

## The three objections

### 1. On a hit, the ghosts stay behind the outline for most of the effect (a) - demonstrated

Task 2, "No see-through letters", makes ghosts opaque, offsets them `tear * 22` units, and lets them
vanish behind the dark outline. That outline is 6 letter units wide, about 7 box units beside a stem at
the usual 1.15 scale. A hit peaks at `tear = 0.45`, so the ghost moves 9.9 units at most and is hidden
again once `tear` falls below about 0.32.

Letter geometry stepped at 60 fps, counting a ghost as visible when at least 1 px shows beside a stem:

| Event | Mockup | Plan |
|---|---|---|
| Hit, S: time visible | 0.20 s (0.14 s at 25% opacity or more) | 0.05 s, 3 frames |
| Hit, S: widest strip | 7.0 units, 9.5 px | 2.6 units, 3.5 px |
| Hit, S: exposed area summed over the effect | 10,100 | 730 |
| Slam, S: time visible | 0.38 s | 0.25 s |

The spec asks for ghosts and tearing on a hit for "about 0.2 seconds", and the ghosts are half of what
the owner picked. If "units" is read as the letter's own units, a hit still shows them for only 0.067 s.

`ghosts_only_when_torn` cannot catch this: it checks that the ghost colours were drawn, not that
anything of them is left uncovered.

**Smallest fix.** Start the ghost at the outline's edge: offset `6.2 * k + tear * 16` box units, where
`k` is the letter's current scale, drawn only when `tear >= 0.03`. Same simulation: visible 0.18 s on a
hit (peak 7.3 units) and 0.38 s on a slam, still opaque, still no seams. Add a test: at `hitFx = 0.5`,
the ghost's offset exceeds the outline's reach beside a stem (`6 * k * sqrt(1 + 0.18^2)`) by at least
2 units.

### 2. Pushing each piece outwards does not make the letter's outline; it grows spikes (b) - demonstrated

Task 2, "Dark outline", pushes every edge of every convex piece out by 6 units with mitred corners. That
equals the letter's outline only if no cut ends at an outward corner. Where one does, the piece's corner
is sharper than the letter's, so its mitre shoots past the outline.

I hand-split four letters, one of them two ways. Every split passes the plan's two geometry tests (0
mismatches over 2,240 grid points, all convex). Compared with a true 6-unit mitred outline:

| Split | Spikes | Furthest past the outline |
|---|---|---|
| D, ring of quads | 7 | 9.5 units, 14.8 px |
| D, slabs | 2 | 9.0 units, 14.0 px |
| C | 8 | 6.1 units, 9.5 px |
| A | 2 | 18.4 units, 28.6 px (two horns on top) |
| S | 16 | 6.6 units, 10.2 px |

B was not tried. A split that only cuts at right angles into the middle of edges would avoid spikes, but
the plan does not ask for one, and "the first test is the judge" accepts all of the above. Step 5's look
at an SVG would probably catch A and S; it never shows D, C or B, and D is the rank seen most.

**Smallest fix.** Build the dark outline from `loops`, not from `pieces`: one 6-unit-wide rectangle on
the outer side of each loop edge, plus one mitre quad at each outward corner. All are convex. The same
check gives 0.00 excess and 0.00 missing area for every split above, with 18 to 32 quads per letter.
Keep the piece-push for the half-pixel hairline fix, where a spike is under a pixel or two. Have Step 5
render all seven ranks at rest, not only A.

### 3. Automatic fire still keeps the letter torn, and its test cannot tell (b) - demonstrated

Task 1 lowers the restart threshold from 0.3 to 0.15 because 0.3 "would leave automatic fire torn too
much of the time". Run on LuaJIT for the plan's own case, 15 hits a second at 60 fps for 2 s:

| | Threshold 0.3 | Threshold 0.15 |
|---|---|---|
| Frames with `hitFx < 0.3` (the test, needs 20%) | 33.3% | 33.3% |
| Frames drawn in slices (`tear() >= 0.03`) | 91.7% | 91.7% |
| Restarts in 2 s | 10 | 10 |

The two are identical because hits land every 4 frames and the effect is above both thresholds at frame
8 and at zero by frame 12. The same holds at 30, 45, 72, 90, 120 and 144 fps. They differ at 12, 20 and
30 hits a second, which the plan does not test.

The larger problem is that "calm" is measured on the wrong quantity. Drawing slices the letter whenever
`tear() >= 0.03`, which is `hitFx >= 0.067`, not 0.3. At 60 fps the letter is whole for one frame in
twelve, at 5 hits a second as much as at 15. Just under the test's calm limit, slices can still be about
6 px off. So Review Focus 2 ("calm part of the time, never torn throughout") passes on paper while the
effect runs back to back. No threshold fixes that, and "lower the restart threshold" is the plan's only
remedy. Fixing objection 1 makes it more visible, since the ghosts will then show throughout too.

**Smallest fix.** Add a rest: `hit()` restarts only when `hitFx == 0` and at least 0.15 s have passed
since it got there. Simulated at 5 to 20 hits a second and 30, 60 and 144 fps, the letter is then whole
for 45% to 58% of frames, in stretches of 0.15 s or more. Change the test to count frames with
`tear() < 0.03`, require 40%, and run it at 5, 10, 15 and 20 hits a second. This tightens the spec's
"mostly faded" rule, so tell the owner; its stated purpose is what the fix delivers.

## Premises checked

The plan lists none. These are the ones it rests on.

| # | Premise | How it was tested | Result |
|---|---|---|---|
| 1 | Pushing pieces out gives the letter's outline | Geometry, five splits | **False** (objection 2) |
| 2 | A 0.3 threshold is worse than 0.15 for automatic fire | LuaJIT simulation | **False** for the case the plan tests (objection 3) |
| 3 | Ghosts behind an opaque outline "vanish by themselves" at the end of the effect | Geometry per frame | **False**: on a hit they vanish about a quarter of the way through (objection 1) |
| 4 | CET 1.39.2 binds every call and window flag Task 2 names, and `PushClipRect` takes `false` | Search of `sol_imgui.h` | True |
| 5 | The scoring numbers in Task 3's tests | Real `init.lua` on LuaJIT with stubs | True: 50 to 71 on a hit, 95 to 16 at rank 1, 100 stays 100 at rank 6, 50 to 38 when hurt, rank 2 at 0.01 drains to rank 1 |
| 6 | The resting meter fits at all four screen sizes | Letter bounds with outline | True for the letters: the tightest is SSS at 1280x800, 55 px from the right edge |

Also fine:

- `require("meter")` resolves inside the mod's own folder, and modules are cached per full path, so the
  tour's copy cannot collide with the real one.
- Clip rectangles are truncated to whole pixels the same way on both sides of a band, so slices leave no
  gaps. The renderer supports large meshes, so the number of shapes is not a correctness risk.
- A title size of 38 does match the mockup's 28: the Noto Sans file CET ships has a line height of
  1.362 em, read from the font, and 28 x 1.362 = 38.1.
- At the first instant of an SSS slam the letters pass the right screen edge by 53 to 91 px (SS by up to
  8). The approved mockup uses the same placement, so this is not an objection.

Not run, because only the game can show it: real sharpness and hairlines, frame cost through CET's
bindings, whether `onUpdate` keeps ticking while a menu pauses the game (the source shows a main-thread
task, and I saw no pause check, which is suggestive, not proof), and real hit rates of automatic weapons
on 2.51.

## What breaks in 6 months (c)

Below the three above, but worth a line in the plan.

- **CI never runs the new tests.** Task 3 commits a suite and parks running it. Demonstrated in a
  throwaway clone: flipping the sign in `increaseStyle`, so that hits lower the score, still gives
  `luacheck` 0 warnings, and neither other CI job looks at scoring. A weekly workflow opens pull requests
  that change `cet-kit/`, with nothing exercising `init.lua` beside it. Fix: add one CI job that runs
  `tests/run.py`, pushed from a local checkout, since workflow files need that. Those tests stub the kit,
  so they guard our logic, not the kit's behaviour.
- **`lupa` is unpinned** in the run command. Pin a version that has `lupa.luajit21`.
- **A stub that accepts any ImGui name hides typos.** Make the test stub raise on a function or flag
  outside an explicit list copied from CET 1.39.2.

## Smaller gaps

- **Task 3, Step 5's search gives a false clean.** `git grep` skips untracked files. The plan's own test
  name `works_without_cpstyling` matches the pattern, so the search passes before `git add` and finds a
  second file after it. Demonstrated in the clone. Rename the test (`works_without_other_mods`) and stage
  before searching.
- **Task 4 leaves CPStyling mentions in the game folder.** The installed mod folder is an older copy of
  the whole repo. Step 3 overwrites `README.md` and `init.lua`, but the installed `CLAUDE.md` and
  `NEXT.md` also mention it, and the owner asked for the references to go from the game folder. Delete
  those two copies.
- **`pieces_are_convex_and_clockwise` only checks that all signs agree.** All counter-clockwise would
  pass, and ImGui needs clockwise for outward smoothing. Assert the sign.
- **`rank_down_has_no_slam` can pass without testing anything** if run on a fresh meter, where `slam` is
  already 0. Call `rankUp()` first, then `rankDown()`.
- **Task 3 lists `docs/compatibility-2x.md` as modified, but Step 4 leaves it alone.** Drop it from the
  list, or say what changes.

## Fixed check: facts set side by side

| Sentence | What a reader infers | Holds? |
|---|---|---|
| Plan, Task 1: the threshold is 0.15; "the mockup's 0.3 would leave automatic fire torn too much of the time" | 0.15 was measured and is better | **Unsupported**, and false for the tested case. Covered by objection 3. |
| Plan, Task 3 Step 5: the search "finds only `NEXT.md`, which Task 4 rewrites" | Nothing else that matters mentions CPStyling | **Unsupported.** See the sum below. |
| Spec: hand over a tour "since fights on 2.x have not left the lowest rank yet" | Higher ranks have never appeared on 2.x | **Unsupported, harmless.** `compatibility-2x.md` records it for two traced fights, not for the untraced first session. Say "in the two traced fights". The tour is right either way. |
| Plan, Task 4: leave the 2024 CPStyling copy; "the old `stylish_combat` there uses it" | Nothing in the live mods folder needs it once the new version is in | Holds: in the live folder only CPStyling itself and this mod mention it. |
| Plan, Task 3: `compatibility-2x.md` "keeps its one mention" | Every other mention in `docs/` goes | **Unsupported, harmless**: the plan and spec keep 9 matching lines. |
| Spec: "Only five letters are needed", beside seven ranks | The five letters cover all seven | Holds: D, C, B, A and S are five ranks; SS and SSS reuse S. 5 + 2 = 7. |
| Spec: CET's font is blurry at this size "and a mod cannot load another" | Text has to be drawn as shapes or be soft | Holds as far as searched: the ImGui bindings have `PushFont`, and a search for `AddFont` found nothing there. |

**The search, decomposed.** 28 tracked lines match today:

- 16 that Task 3 removes: `init.lua` 14, `README.md` 1, `CLAUDE.md` 1.
- 1 left for Task 4: `NEXT.md`.
- 11 hidden by the search's exclusions: plan 8, spec 1, `compatibility-2x.md` 1, `.beads/issues.jsonl` 1.

16 + 1 + 11 = 28. The plan then adds at least one more, the test name above, and this review adds its
own under `docs/`. The installed copies of `CLAUDE.md` and `NEXT.md` are outside the repo, so no
`git grep` sees them.
