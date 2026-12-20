# NEXT

## Where we are
Your probe runs showed that the combat side still works on game 2.51: hits on NPCs, headshots, heals,
fire modes and combat states can all be read. The mod itself has not been run on 2.x yet.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs Cyber
  Engine Tweaks (1.39.2 for game 2.51) and CPStyling.
- The checks: `luacheck .`, `shellcheck scripts/update-deps.sh` and
  `./scripts/update-deps.sh --check`. There are no automated tests.

## How it behaves
A style meter fills as you deal damage in combat, and drops when you are hit, heal or hit civilians.
That is how it worked on 1.6.

## Try this
Nothing new to try yet. Next session starts with the jump landing bug: some landings lower your style
as if you had hurt yourself. After that, the mod gets its first run on 2.51.

## Things you might notice
- Entering stealth still wipes your rank. You chose to trial stealth not affecting the meter at all.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The balance was set for 1.6, so the meter may feel off on 2.x.

## Tell me if
- Nothing to judge until the landing fix is in and the mod is running.

## Housekeeping
- You can delete the probe's folder from the game's mods folder.
- Your 2024 mods are still set aside in the game folder. Put them back, or update them, when you want.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: whether the meter hides in menus, fast travel, ricochets and real bosses.

## Feedback log
- 2026-12-20: Ran the probe three times (prologue, then a level 60 save). Body shot and headshot were
  told apart. Decided: try to separate automatic heals from your own, trial stealth not affecting the
  meter, and fix the landing bug next.
