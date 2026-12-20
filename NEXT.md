# NEXT

## Where we are
The mod works on game 2.51 for the basics, checked in the game: the meter fills, drains, hides in menus
and in the scanner, ignores normal landings and drops a little when a fall hurts you. The bar that
looked stuck was filling all along, in near-black on black; the two lowest ranks are brighter now.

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
Nothing has to be tested. The normal version is back in the game folder; restart the game to load it.
Next session is the new look for the meter: closer to Devil May Cry, with one big dramatic rank, and a
Cyberpunk 2077 feel. You will get two or three concrete looks to pick from.

## Things you might notice
- Entering stealth still wipes your rank. You chose to trial stealth not affecting the meter at all.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The meter still has its old look. Improving it is planned, starting with a short chat about style.
- The balance was set for 1.6 and is harsh on 2.x: in two fights the meter never left the lowest rank,
  because enemy hits come in bursts and each takes off more than half of what your own hit adds.

## Tell me if
- The bar ever stays away after you close the scanner. It happened once, after reloading the mods
  without restarting the game, and I did not find out why.
- The meter shows up while the quickhack list is open. I suspect it can.

## Housekeeping
- You can delete the probe's folder from the game's mods folder, and `trace.log` in the mod's folder.
- Your 2024 mods are still set aside in the game folder. Put them back, or update them, when you want.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: ricochets, real bosses, and how the higher ranks look.

## Feedback log
- 2026-12-20: The bar did not seem to go up, and once did not return after the scanner. After brighter
  colours and a game restart it fills, also after scanning. Direction for the new look: Devil May Cry
  rather than Ultrakill, with a Cyberpunk 2077 vibe.
- 2026-12-20: First run of the mod on 2.51. The meter appears, fills and drains; landings are fine; it
  hides in the menu, inventory and map; fast travel works. Decided: punish fall damage mildly, hide the
  meter in the scanner, and make the meter look better.
- 2026-12-20: The last change (the longer probe and its findings) was fine.
- 2026-12-20: Ran the probe three times (prologue, then a level 60 save). Body shot and headshot were
  told apart. Decided: try to separate automatic heals from your own, trial stealth not affecting the
  meter, and fix the landing bug next.
