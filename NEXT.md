# NEXT

## Where we are
The mod was last tested on game patch 1.6 and has not been checked on 2.x. The code passes its
lint checks, but nobody knows yet which combat hooks still work. The next step needs you in the game.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs Cyber
  Engine Tweaks and CPStyling.
- The checks: `luacheck .`, `shellcheck scripts/update-deps.sh` and
  `./scripts/update-deps.sh --check`. There are no automated tests.

## How it behaves
A style meter fills as you deal damage in combat, and drops when you are hit, heal or hit civilians.
That is how it worked on 1.6.

## Try this
1. Update Cyber Engine Tweaks to a release that supports your game patch (1.39.2 for 2.51).
2. Copy `tools/style-rank-probe/` into the same mods folder, as `style-rank-probe`.
3. Bind "Style Rank probe: dump summary" in the CET bindings.
4. Lose some health and heal. Then hit one civilian, then one tough enemy, then take single shots at
   the head, the body and off a wall. Use a full-auto weapon last: the probe only details the first
   25 hits.
5. Press the hotkey. The results are in `probe-log.txt`, next to the probe's `init.lua`.

## Things you might notice
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The balance was set for 1.6, so the meter may feel off on 2.x.
- The probe only reads values. It changes nothing in the game.

## Tell me if
- The probe ever reports a hit where `selfIsPlayer` is false. If it never does, the meter can only go
  down, and the design has to change.
- Anything throws in the CET console, especially during fast travel.

## Housekeeping
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Everything about 2.x is unverified. The open questions are in `docs/compatibility-2x.md`.

## Feedback log
_Your answers to the session-start question, dated, newest first._
