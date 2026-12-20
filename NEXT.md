# NEXT

## Where we are
The meter looks right and behaves right in stealth. New and not played yet: headshots and other aimed
shots pay extra, kills and knock-outs pay a bonus, spraying is worth much less, and the numbers are
retuned for 2.x so that a scrappy fight should land around B. It is already in the game folder, with a
temporary log of every hit.

Your first logged session (tonight) climbed from D to S in one fight. Headshots, the Relic's weak spots
and kills all paid as planned. Knock-outs, grapples and blocked bullets have not turned up in the log yet.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs only Cyber
  Engine Tweaks (1.39.2 for game 2.51).
- The checks are listed in `CLAUDE.md` under "Before pushing". They now include automated tests.

## How it behaves
The letter fills as you deal damage in combat, and drops when you are hit, heal, hit civilians or hurt
yourself falling. Ranking up slams the next letter in. Landing a hit tears it briefly into red and cyan
ghosts, and getting hit shakes it. It hides in menus and in the scanner; in the scanner it keeps
draining. When you hide, the letter stays while enemies search for you, and goes once the fight is over.

The scoring:
- A hit pays 36 points at D, down to 10 at SSS. Headshots, the vulnerable spots the Relic highlights and
  weak spots on robots and bosses pay half again. If any pellet of a shotgun blast hits the head, the
  whole blast counts as a headshot.
- Hits closer than a second apart pay in proportion, so holding the trigger earns about one hit a
  second.
- Killing or knocking out an enemy pays 40 at D, down to 15 at SSS, once per enemy, however it happens.
- Being hit costs 5 at D, up to 25 at SSS, at most once a second. Attacks you dodge, block or deflect
  cost nothing.
- The meter drains 1 point a second at D, up to 12 at SSS.

## Try this
1. Reload the mods from the Cyber Engine Tweaks window, outside a fight, or restart the game.
2. In one or two fights, try what the first log did not show: a knock-out with a non-lethal weapon, a
   grapple, and a bullet you block or deflect with a blade.
3. Count how many enemies you knocked out rather than killed, and tell me, with how the letter felt.
   `hits.log` in the mod's folder records the rest; it starts empty each time the mod loads, so copy it
   somewhere before reloading if a fight was interesting.
4. If you come across a quest with a lot of text, look at where the letter goes.

## Things you might notice
- The meter can change place when the quest text changes. That is on purpose.
- Shooting a patrol cop costs style, like a civilian. You chose that. Cops who come after you do pay.
- In a fast burst, some hits do not tear the letter. They still score. That is on purpose, or automatic
  weapons would keep it torn all the time.
- The title under the letter is in a plain, slightly soft font. A mod cannot load its own.
- Standing up after the enemies lose you ends the fight at once, even if they are still searching. The
  game itself reports the fight as over then.
- Automatic heals still lower your style. We will try to tell them apart from heals you trigger.
- Repeating the same attack is not penalised yet, and ricochets earn nothing extra.
- Firing faster than about one shot a second earns little more, even with headshots. That is on purpose:
  precision and takedowns are what climb.
- Shooting a civilian with a shotgun costs once per pellet, which can drop a whole rank.
- An enemy you wear down that then falls to something else (an ally, bleeding, a fire) pays no takedown
  bonus. It happened once in the first log.

## Tell me if
- A scrappy fight lands far from B, or the top ranks feel out of reach or too easy.
- Headshots, kills or knock-outs do not seem to pay.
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
- The fading of old hits and all of the new scoring were only checked outside the game.
- Highlighted spots, robot weak spots, knock-outs and blocked bullets come from reading the game's scripts;
  the log will show whether they arrive.

## Feedback log
- 2026-12-20: The last change went well.
- 2026-12-20: The headshot and balance work feels good after a first look; the logged session is next.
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
