# NEXT

## Where we are
The jump landing bug is fixed: landing on your feet should no longer lower your style. I checked it
outside the game with the game's side faked, not in the game itself. The mod as a whole has still not
been run on 2.x.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs Cyber
  Engine Tweaks (1.39.2 for game 2.51) and CPStyling.
- The checks: `luacheck .`, `shellcheck scripts/update-deps.sh` and
  `./scripts/update-deps.sh --check`. There are no automated tests.

## How it behaves
A style meter fills as you deal damage in combat, and drops when you are hit, heal or hit civilians.
That is how it worked on 1.6.

## Try this
The mod's first run on game 2.51, with CPStyling installed:
1. Load a save and start a fight. The style meter should appear and fill as you deal damage.
2. Jump and land a few times mid-fight. The meter should only drain at its usual slow pace.
3. Drop from high enough to lose some health, and see whether the meter takes a hit.
4. Open the menu, the map and the scanner, and fast travel once. Watch whether the meter hides, and
   whether the Cyber Engine Tweaks console shows errors.

## Things you might notice
- Entering stealth still wipes your rank. You chose to trial stealth not affecting the meter at all.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The balance was set for 1.6, so the meter may feel off on 2.x.

## Tell me if
- A normal landing still knocks the meter down.
- A fall that hurts you lowers the meter or not, and which you would want. It may no longer count.
- The meter never appears, stays up in menus, or the console shows errors.

## Housekeeping
- You can delete the probe's folder from the game's mods folder.
- Your 2024 mods are still set aside in the game folder. Put them back, or update them, when you want.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: whether the meter hides in menus, fast travel, ricochets and real bosses.

## Feedback log
- 2026-12-20: The last change (the longer probe and its findings) was fine.
- 2026-12-20: Ran the probe three times (prologue, then a level 60 save). Body shot and headshot were
  told apart. Decided: try to separate automatic heals from your own, trial stealth not affecting the
  meter, and fix the landing bug next.
