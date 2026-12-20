# NEXT

## Where we are
The mod had its first run on game 2.51 and it worked, with no errors. Since then two things changed:
falls that hurt you now lower your style a little, and the meter hides in the scanner. Those two have
only been checked outside the game.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs Cyber
  Engine Tweaks (1.39.2 for game 2.51) and CPStyling.
- The checks: `luacheck .`, `shellcheck scripts/update-deps.sh` and
  `./scripts/update-deps.sh --check`. There are no automated tests.

## How it behaves
A style meter fills as you deal damage in combat, and drops when you are hit, heal, hit civilians or
hurt yourself falling. Normal landings are free. It hides in menus and in the scanner; in the scanner
it keeps draining.

## Try this
The new `init.lua` is already in the game folder. Restart the game first.
1. In a fight, fill the meter at least halfway, then fall far enough to lose health. It should drop by
   about a tenth.
2. Open the scanner mid-fight. The meter should disappear, and come back when you close it.
3. Start a fight from the scanner if you can. The meter should only appear once you close it.
4. Check that komorebi now leaves the game's window alone.

## Things you might notice
- Entering stealth still wipes your rank. You chose to trial stealth not affecting the meter at all.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The meter still has its old look. Improving it is planned, starting with a short chat about style.
- The balance was set for 1.6, so the meter may feel off on 2.x.

## Tell me if
- A painful fall does not move the meter. I worked that one out from the game's scripts, so it is the
  one most likely to be wrong.
- The fall penalty feels too soft or too harsh. An enemy hit costs a bit more than a fall.
- The meter still shows in the scanner, or does not come back afterwards.

## Housekeeping
- You can delete the probe's folder from the game's mods folder.
- Your 2024 mods are still set aside in the game folder. Put them back, or update them, when you want.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: ricochets and real bosses.

## Feedback log
- 2026-12-20: First run of the mod on 2.51. The meter appears, fills and drains; landings are fine; it
  hides in the menu, inventory and map; fast travel works. Decided: punish fall damage mildly, hide the
  meter in the scanner, and make the meter look better.
- 2026-12-20: The last change (the longer probe and its findings) was fine.
- 2026-12-20: Ran the probe three times (prologue, then a level 60 save). Body shot and headshot were
  told apart. Decided: try to separate automatic heals from your own, trial stealth not affecting the
  meter, and fix the landing bug next.
