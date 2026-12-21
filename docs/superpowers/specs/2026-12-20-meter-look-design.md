# The style meter's new look

Status: approved by the owner on 2026-12-20. Issue: cp77stylerank-93n.
Mockup: `2026-12-20-meter-look-mockup.html`, next to this file. Open it in a browser. It is the
reference for letter shapes, colours, sizes and timing.

## Why

The meter is a progress bar with a small title. The owner wants it closer to Devil May Cry, with one
big, dramatic rank and a Cyberpunk 2077 feel.

## What you will see

- One big slanted letter per rank: D, C, B, A, S, SS, SSS. They match the seven existing titles, from
  "Dull" to "SMOKIN' SEXY STYLE". The title sits under the letter in white.
- **The letter is the meter.** It fills from the bottom in the rank's colour, with a white line at the
  level. The empty part is dark grey with a thin outline. There is no separate bar.
- **Ranking up:** the letter slams in from almost twice its size, with a white flash, streaks, red and
  cyan ghosts, and slices torn sideways. It settles in about 0.4 seconds.
- **Landing a hit:** a brief, smaller version of the ghosts and tearing, about 0.2 seconds.
- **Getting hit:** a short sideways shake, without ghosts.
- **Ranking down:** the letter changes with no slam.
- Otherwise it is still.

## Rules

- After a hit effect the letter rests for 0.15 seconds before another hit can start one, so automatic
  weapons leave it whole about half the time. Every hit still scores, and a rank up always slams.
- The level glides to its new value instead of jumping.
- Size follows screen height only, so the letter keeps its shape on 16:9 and on ultrawide. It ends at
  the minimap's right edge, between the quest text and the button hints. A slam grows leftwards from
  there. (Changed on 2026-12-20, after the first look in game: it covered the quest text.)
- Quest text varies per quest. When it is long the meter slides down, and when it is too long for that the
  meter moves to the left of it. (Added on 2026-12-20.)
- When the meter hides or resets, running effects are dropped.

## Not changing

Scoring, drain, when the meter shows and hides, the titles, and the game's own messages, including the
one that shows the title on a rank up. (That one was removed on 2026-12-21: the owner found the meter
visible enough without it.)

## Approaches

Looks, shown to the owner as a mockup on 2026-12-20:

1. The letter fills up. Closest to Devil May Cry; the exact level is harder to read.
2. A solid plate with a segmented bar. Easiest to read; covers the most and is the least dramatic.
3. A glitching letter with a thin bar. Strongest Cyberpunk feel; busiest in a fight.

**Picked: 1, with the ghosts and tearing of 3 only on hits and rank ups.**

Ways to draw the letters (agent's call):

- **Shapes drawn in code (chosen).** Sharp at any resolution, no files to ship, and the fill and
  slices come from clipping. Only five letters are needed.
- Images. Any lettering would be possible, but they blur when scaled, and each has to be made and
  shipped.
- CET's own font. Its letters are plain and turn blurry at this size, and a mod cannot load another.

## Calls made by the agent, for the owner to correct

- **CPStyling is no longer needed.** `init.lua` uses it only to draw the bar, so the new meter drops
  it: one less mod to install. Approved by the owner, who also asked to remove it from the README and
  from the game folder. Remove it there together with installing the new version: the current one
  switches itself off without it.
- The title stays in CET's plain font, so it will look a little soft, as it does now.

## For the builder

Read in the CET 1.39.2 source (`src/sol_imgui/sol_imgui.h`, `src/scripting/Texture.cpp`), not yet tried
in game:

- Filled shapes are `ImDrawListAddQuadFilled` and `ImDrawListAddTriangleFilled`, so letter outlines must
  be split into convex pieces. Smoothed edges can leave hairlines between pieces; overlap them.
- `ImGui.PushClipRect` takes upright rectangles and acts on the current window's draw list. The slam is
  larger than the resting letter, so the window must be big enough or the clip must not intersect it.
- `ImDrawListAddText` takes a font size. There is no blur and no rotated image.
- `GetColorU32` with four floats returns the packed colour the draw calls take.
- The window must not take mouse input while the CET overlay is open.
- `onDraw` gets no time step; advance the effects in `onUpdate`.
- Put shapes, effects and drawing in their own file beside `init.lua`, with everything `local`.

## Checking it

- Outside the game, on LuaJIT with stubs: effects start and fade as described, every colour, style and
  clip push has its pop, and letters stay inside their window at each rank.
- In game, by the owner: sharpness, hairlines, size and position, readability in daylight, and frame
  rate during a rank up. For the higher ranks, hand over a temporary copy that steps through all seven,
  since fights on 2.x have not left the lowest rank yet.
