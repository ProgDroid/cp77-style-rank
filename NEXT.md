# NEXT

## Where we are
The meter looks right, and after a third logged session that reached S you said the balance feels good.
Headshots, the Relic's weak spots, kills, non-lethal knock-outs, enemies you wore down and the slow drop
for repeating a weapon all work as planned in game. Healing yourself costs a little style, Blood Pump
included; heals that happen by themselves cost nothing. The mod still writes a temporary log of every hit.

A finisher now pays as much as a headshot kill, and nothing lowers the letter while its animation plays.
You have seen both work. New, not played yet, already in the game folder: the letter also stands still for
the whole animation when Sandevistan slows it down.

## How to run
- The mod: copy the repo into `<game>/bin/x64/plugins/cyber_engine_tweaks/mods`. It needs only Cyber
  Engine Tweaks (1.39.2 for game 2.51).
- The checks are listed in `CLAUDE.md` under "Before pushing". They now include automated tests.

## How it behaves
The letter fills as you deal damage in combat, and drops when you are hit, heal yourself, hit
civilians or hurt yourself falling. Ranking up slams the next letter in. Landing a hit tears it briefly into red and cyan
ghosts, and getting hit shakes it. It hides in menus and in the scanner; in the scanner it keeps
draining. When you hide, the letter stays while enemies search for you, and goes once the fight is over.

The scoring:
- A hit pays 36 points at D, down to 10 at SSS. Headshots, the vulnerable spots the Relic highlights and
  weak spots on robots and bosses pay half again. If any pellet of a shotgun blast hits the head, the
  whole blast counts as a headshot.
- Hits closer than a second apart pay in proportion, so holding the trigger earns about one hit a
  second.
- A weapon's first 8 hits pay in full. After that each hit with it pays 5% less, down to 70% from the
  14th. A hit with any other weapon, a blade or your fists included, starts the count again. Kills and
  knock-outs always pay in full.
- Hitting a civilian costs 15 at D, up to 22.5 at SSS, counted by time like your hits: one shotgun blast
  costs once.
- Healing yourself, with an inhaler, an injector or Blood Pump, costs a little. Heals that happen by
  themselves (cyberware, perks) cost nothing.
- Killing or knocking out an enemy pays 40 at D, down to 15 at SSS, once per enemy, however it happens.
  It also pays when something else finishes an enemy you damaged in the last 10 seconds.
- A finisher pays like a headshot kill: about half as the blade goes in, the rest when the enemy dies.
  During the animation the letter does not drain, and being hit costs nothing.
- Being hit costs 5 at D, up to 35 at SSS, at most once a second. Attacks you dodge, block or deflect
  cost nothing.
- The meter drains 1 point a second at D, up to 12 at SSS.

## Try this
1. Reload the mods outside a fight, then do a finisher with Sandevistan on. The letter should stand still
   until the enemy dies. `hits.log` in the mod's folder records it; it starts empty each time the mod
   loads, so tell me before reloading.
2. If it comes up: a grapple, or a shotgun blast that catches a civilian.
3. If you come across a quest with a lot of text, look at where the letter goes.

## Things you might notice
- The meter can change place when the quest text changes. That is on purpose.
- Shooting a patrol cop costs style, like a civilian. You chose that. Cops who come after you do pay.
- In a fast burst, some hits do not tear the letter. They still score. That is on purpose, or automatic
  weapons would keep it torn all the time.
- The title under the letter is in a plain, slightly soft font. A mod cannot load its own.
- Standing up after the enemies lose you ends the fight at once, even if they are still searching. The
  game itself reports the fight as over then.
- Ricochets earn nothing extra.
- Grenades always pay in full: the game does not say which grenade a hit came from.
- The second jump of a finisher comes when the game counts the enemy as dead, at the end of the
  animation. That can be a moment after the blow looks deadly.
- A quick finisher, without the long animation, pays the same, all at once.
- Healing costs style even when you are at full health.
- Old inhalers and injectors, and food, cost nothing when you use them.
- Firing faster than about one shot a second earns little more, even with headshots. That is on purpose:
  precision and takedowns are what climb.
- The letter can jump when an enemy you shot a moment ago falls to something else (an ally, a fire).
  That is the new rule. If it takes longer than 10 seconds, it pays nothing.

## Tell me if
- Berserk or optical camo lowers the letter. Neither has been tried.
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
- Sticking to one gun feels punishing, or switching feels pointless.

## Housekeeping
- With the game closed, delete `style-rank-tour` and `style-rank-ruler` from the game's mods folder. Both
  are leftovers that do nothing. `trace.log` in the mod's folder can go too.
- Your 2024 mods are still set aside in the game folder, with their own copy of CPStyling, which the old
  version of this mod there uses.
- A full screenshot is the quickest way to report something about the look. The meter can now be drawn over
  it without starting the game.
- The planned work is in Beads: `bd ready` shows what can start now.
- Balance changes can now be tried outside the game: `tools/balance-sim/` runs the mod's real scoring
  through a set of made-up fights and prints the rank each reaches. It can also replay your fight of
  2026-12-21.

## Known rough edges
- Not checked on 2.x: ricochets, real bosses, and the higher ranks in a real fight.
- The meter's place was only measured at 3440x1440.
- The fading of old hits and all of the new scoring were only checked outside the game.
- Inhalers and injectors have not been seen in the log, because your V heals with Blood Pump.
- Grapples and blocked or deflected bullets come from reading the game's scripts and have not been seen in
  the log. Your V cannot block bullets with a blade, so that one may stay open.

## Feedback log
- 2026-12-21: The letter standing still during a finisher looks and feels good. The second jump feels a bit
  late; accepted, since it waits for the enemy to die.
- 2026-12-21: The finisher bonus works, but the letter drained during the animation, so it ended about where
  it started. Decided: the letter stands still during the animation.
- 2026-12-21: A longer fight (three minutes, 125 hits taken, best S 67%) feels good, so the balance stays.
  Asked for: a finisher should give bonus points.
- 2026-12-21: Healing with Blood Pump now lowers the letter, and Sandevistan does not. Confirmed in game.
- 2026-12-21: Started a fight, took fall damage and healed: the mod missed it again, and the log showed why.
  V has Blood Pump installed.
- 2026-12-21: Played a fight with more weapons. S felt roughly earned, but the scoring may be a bit too
  generous. Used a healing item twice (the mod missed both). V cannot block bullets with a blade and gets
  shot in melee. Decided: no more message from the game on a rank up, the meter shows it well enough.
- 2026-12-21: The civilians, heals and repetition change is not tested yet; the logged session will
  come when there is time. Decided: an enemy you damaged in the last 10 seconds pays the takedown
  bonus when something else finishes it.
- 2026-12-20: Decided: a shotgun blast on a civilian costs once; only healing items you use cost style;
  repeating one weapon pays less, in the gentler version (8 full hits, then 5% less each, 70% at worst).
  A bonus for switching was turned down as the same idea with a higher baseline.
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
