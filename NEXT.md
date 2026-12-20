# NEXT

## Where we are
The new meter works in the game and you like the look: one big letter per rank, from D to SSS, that fills
up as you score. Its new place, in line with the minimap and clear of the quest text, is fine too. Your
rank now lasts through stealth, and the letter goes once the fight is over, even when you are crouched.
You confirmed both in the game, and the latest version is already in the game folder.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs only Cyber
  Engine Tweaks (1.39.2 for game 2.51).
- The checks are listed in `CLAUDE.md` under "Before pushing". They now include automated tests.

## How it behaves
The letter fills as you deal damage in combat, and drops when you are hit, heal, hit civilians or hurt
yourself falling. Ranking up slams the next letter in. Landing a hit tears it briefly into red and cyan
ghosts, and getting hit shakes it. Normal landings are free. It hides in menus and in the scanner; in
the scanner it keeps draining. Style from before a fight is forgotten 5 seconds after your last hit, so
the shot that opens a fight counts and older ones do not. When you hide, the letter stays while enemies
search for you, and goes about a second after the last one is dead or has given up.

## Try this
1. Hit an enemy without starting a fight, wait more than 5 seconds, then start one. The letter should
   start empty. The shot that opens a fight should still count.
2. If you come across a quest with a lot of text, or several goals, look at where the letter goes: below
   the text, or to the left of it when the text is very long.

## Things you might notice
- The meter can change place when the quest text changes. That is on purpose.
- Shooting a patrol cop costs style, like a civilian. You chose that. Cops who come after you do pay.
- In a fast burst, some hits do not tear the letter. They still score. That is on purpose, or automatic
  weapons would keep it torn all the time.
- The title under the letter is in a plain, slightly soft font. A mod cannot load its own.
- Standing up after the enemies lose you ends the fight at once, even if they are still searching. The
  game itself reports the fight as over then.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and headshots and ricochets earn nothing extra.
- The balance was set for 1.6 and is harsh on 2.x: in two fights the meter never left the lowest rank,
  because enemy hits come in bursts and each takes off more than half of what your own hit adds.

## Tell me if
- The letter hangs around after a fight, or vanishes as soon as you hide. If it vanishes, look for a line
  starting with `[Style Rank]` in the Cyber Engine Tweaks console.
- The shot that opens a fight does not count. From very far away, the fight may start too late for it.
- The letters look blurry, or show thin lines or gaps between their parts.
- The letter covers the quest text, the button hints or anything else.
- The letter is hard to read in daylight.
- The game stutters when you rank up or land many hits.
- The tearing is too much or too little.
- The meter ever stays away after you close the scanner. It happened once, after reloading the mods
  without restarting the game, and I did not find out why.
- The meter shows up while the quickhack list is open. I suspect it can.

## Housekeeping
- With the game closed, delete `style-rank-tour` and `style-rank-ruler` from the game's mods folder. Both
  are leftovers that do nothing. `trace.log` in the mod's folder can go too.
- Your 2024 mods are still set aside in the game folder, with their own copy of CPStyling, which the old
  version of this mod there uses.
- A full screenshot is the quickest way to report something about the look. The meter can now be drawn over
  it without starting the game.
- The planned work is in Beads: `bd ready` shows what can start now.

## Known rough edges
- Not checked on 2.x: ricochets, real bosses, and the higher ranks in a real fight.
- The meter's place was only measured at 3440x1440.
- The fading of old hits was only checked outside the game.

## Feedback log
- 2026-12-20: The letter going at the end of a fight in stealth: confirmed in game.
- 2026-12-20: The meter now works in stealth. Decided: once the fight ends the letter goes, crouched or not.
- 2026-12-20: The moved meter is fine. No long quest text seen yet.
- 2026-12-20: The new look is really good. It covered the quest text and lined up with nothing; moved, and
  the new place was confirmed with two lines of quest text. Starting a fight by shooting a normal enemy
  gives style straight away. Decided: shooting cops keeps costing style.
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
