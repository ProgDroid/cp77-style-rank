# NEXT

## Where we are
The meter has its new look: one big letter per rank, from D to SSS, that fills up as you score. It is
installed in your game, but nobody has seen it there yet. So far it has only run outside the game.
The mod no longer needs CPStyling, and CPStyling is gone from the game's mods folder.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs only Cyber
  Engine Tweaks (1.39.2 for game 2.51).
- The checks are listed in `CLAUDE.md` under "Before pushing". They now include automated tests.

## How it behaves
The letter fills as you deal damage in combat, and drops when you are hit, heal, hit civilians or hurt
yourself falling. Ranking up slams the next letter in. Landing a hit tears it briefly into red and cyan
ghosts, and getting hit shakes it. Normal landings are free. It hides in menus and in the scanner; in
the scanner it keeps draining.

## Try this
1. Start the game. A small extra mod, the rank tour, runs through all seven letters on its own, about
   four seconds each, with a few hits and one shake. Look at it in a dark place and in daylight.
2. Close the game and delete the folder `style-rank-tour` from the game's mods folder.
3. Start the game again and get into a fight. That is the real meter.

## Things you might notice
- The tour shows whether or not you are fighting. It is only there to show the letters.
- In a fast burst, some hits do not tear the letter. They still score. That is on purpose, or automatic
  weapons would keep it torn all the time.
- On the jump to SS or SSS the letters start partly off the right edge, for a blink.
- The title under the letter is in a plain, slightly soft font. A mod cannot load its own.
- Entering stealth still wipes your rank. You chose to trial stealth not affecting the meter at all.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The balance was set for 1.6 and is harsh on 2.x: in two fights the meter never left the lowest rank,
  because enemy hits come in bursts and each takes off more than half of what your own hit adds.

## Tell me if
- The letters look blurry, or show thin lines or gaps between their parts.
- The size or the place is wrong, or the letter is hard to read in daylight.
- The game stutters when you rank up or land many hits.
- The tearing is too much or too little.
- The meter ever stays away after you close the scanner. It happened once, after reloading the mods
  without restarting the game, and I did not find out why.
- The meter shows up while the quickhack list is open. I suspect it can.

## Housekeeping
- Delete `style-rank-tour` from the game's mods folder once you have seen it. `trace.log` in the mod's
  folder can go too.
- Your 2024 mods are still set aside in the game folder, with their own copy of CPStyling, which the old
  version of this mod there uses.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: ricochets, real bosses, and the new look.

## Feedback log
- 2026-12-20: The last change was fine. Picked the new look: the letter itself fills up, with red and cyan
  ghosts and tearing only on hits and rank ups.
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
