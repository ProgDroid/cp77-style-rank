# Compatibility checklist for game 2.x

This mod was last worked on in August 2022, against game patch 1.6 and Cyber
Engine Tweaks ~1.19. On 2026-12-20 the game was at 2.51 and CET at 1.39.2. Patch 2.0
rewrote combat, health, perks and enemy scaling, so several of the hooks in
`init.lua` are landing on APIs that have since moved.

The combat hooks were checked in game on 2026-12-20 with the probe in
`tools/style-rank-probe/`; see "Probe findings". The mod itself had its first run
on 2.51 the same day; see "First run of the mod".

## Where the evidence comes from, and what it is worth

[RED4ext.SDK](https://github.com/WopsS/RED4ext.SDK) generates C++ headers
directly from the game's RTTI, so it is authoritative about which native types,
enum members and struct fields exist. Three caveats, and they matter:

- It does **not** cover anything declared in the game's scripts. `hitFlag` is
  one such enum, and this document once concluded from the native headers that
  no headshot flag existed. Before calling something absent, also search the
  [decompiled scripts](https://github.com/CDPR-Modding-Documentation/Cyberpunk-Scripts).

- The checkout used here carries no game-version string. It is demonstrably
  post-2.0 (`gamedataStatType` contains `RelicPerk`, added with Phantom
  Liberty's Relic tree) but the exact patch was not pinned.
- A field existing in RTTI does **not** prove Cyber Engine Tweaks exposes it to
  Lua under that name. RTTI tells us what to reach for; only the probe tells us
  whether the reach succeeds.

So treat everything below as "worth trying", not "known working", unless the
probe findings confirm it.

## Settled by reflection data

- [x] **`gamedataAttackType.Effect` still exists** (value 2). The guard in
      `OnHit` that filters out effect damage is still meaningful.
- [x] **`gamedamageAttackData` still carries `attackType` and `instigator`.**
      The two fields the scoring depends on most are intact.
- [x] **`gameHitEvent` still carries `attackData`.** The hook's core payload
      survives.

## Probe findings

### 2026-12-20, game 2.51, CET 1.39.2

Three short runs: the prologue, then a level 60 save twice. Script facts come from the
[decompiled game scripts](https://github.com/CDPR-Modding-Documentation/Cyberpunk-Scripts).

- **Hits on NPCs do reach the hook.** Two shots by V arrived with
  `selfIsPlayer false`: someone in the crowd (`IsCrowd` true) and a gang member
  (`IsHostile` true, rarity `Normal`). The design holds.
- **`OnHit` fires before damage is worked out.** It only queues the hit, so the
  headshot, critical and kill flags are not set yet. They are set by the time
  `ScriptedPuppet.DamagePipelineFinalized` runs.
- All six predicates and `GetNPCRarity()` work on NPCs. `IsBoss` and `IsVendor`
  have not been seen returning true.
- `hitColliderTag` was `None` and `hitComponent` the same value on every hit.
- **Landing hurt the meter; `init.lua` now ignores it** (confirmed in game).
  Some landings hit V with their own `PressureWave`, which costs no health, and it
  was punished as self-damage. The game's own hit prerequisites ignore exactly this
  case by default (`ignoreSelfInflictedPressureWave` in `genericHitPrereq.script`).
  Falls that do cost health use other attacks (`Attacks.HardLanding`,
  `VeryHardLanding`, `DeathLanding`), whose attack type is set in TweakDB, not in
  the scripts. See "First run of the mod" for how they are told apart.
- Combat state is `1` in combat, `2` out of it and `3` in stealth (the
  `gamePSMCombat` enum). Decided 2026-12-20: trial stealth not affecting the meter at
  all.
- From the scripts (`playerCombatController.script`): stealth means crouched with no
  enemy tracking V. Crouching in a fight stays `1`. So a fight that V slips out of while
  crouched goes to `3`, then back to `1` if they are found, or to `2` on standing up.
- **Combat state.** So in stealth the state alone cannot tell a fight won from one V
  slipped out of. The owner confirmed in game that the meter now lasts through stealth, and
  decided it must go once the fight is over, crouched or not. `enemies.lua` tells the two
  apart: once a second in stealth it looks for a living hostile within 100 m whose own
  state (`gamedataNPCHighLevelState`) is `Alerted` (searching) or `Combat`. With none, the
  fight is over. Dead enemies go to `Dead` and ones that give up to `Relaxed`. Standing up
  still ends the fight at once, as the game then reports `2`. The owner confirmed the
  behaviour in game the same day.
- `healthDifference` is new minus old, and appears to be a percentage: each load
  sends `100` at both low and high level. Regen ticks were 0.05 to 0.07, so
  `<= 1` filters them correctly. Damage is negative. An automatic heal arrived as
  a single `+32.9`, so `init.lua` does see real heals, and punishes ones the
  player did not trigger. Decided 2026-12-20: try to tell the two apart.
- **Headshots are readable.** A body shot and then a head shot gave
  `Headshot` false, then true, in `DamagePipelineFinalized`. The head shot also
  had `WasKillingBlow`. Shots that missed in between logged nothing.
- `triggerMode` told `SemiAuto` and `FullAuto` apart.
- Damage from a car lowered health without any `OnHit` on V.

### First run of the mod, 2026-12-20, game 2.51, CET 1.39.2, with CPStyling

One session, reported by the owner, with no errors:

- The meter appears when combat starts, fills on hits and drains slowly. Normal
  landings no longer drop it.
- It hides in the menu, inventory and map, and comes back on closing them. It
  ends with combat. Fast travel worked.
- It stayed up in the scanner. Decided: hide it there. The drain carries on, as it
  did before, because the fight does.
- A fall that cost health did not visibly lower it. Decided: it should, mildly.
  `init.lua` now reads `hitFlag.DealNoDamage` in `DamagePipelineFinalized`: the
  damage system sets it on self-hits that cost nothing, so a self `PressureWave`
  without it counts as fall damage, at half the cost of other self-damage.

Both were then confirmed in a traced run the same day, after a game restart:

- A fall that cost 19.7 health arrived as a self `PressureWave` without
  `DealNoDamage` and took 9 points. A harmless landing had the flag set.
- `DealNoDamage` is not set yet in `OnHit`, only once the pipeline has finalized.
- The meter hid in the scanner and came back on closing it, twice. In an earlier
  session, where the mods had been reloaded without a restart, it did not come
  back. The cause of that was not found.
- The bar looked as if it never filled, while the trace showed hits adding 21
  points each. The Dull fill (`#10141c`) was almost the same as its black
  background (contrast 1.14 to 1), so it only became visible after a rank up.
  With brighter colours the owner saw it fill, also after closing the scanner.
- In two traced fights the meter peaked at 56 and never left the lowest rank.
  Enemy hits cost 12 each and arrived in bursts, up to five in one second, against
  21 per hit by V. Worth knowing for the retune.

### The quest text, 2026-12-20, game 2.51, CET 1.39.2, at 3440x1440

Measured with a throwaway mod and two screenshots, for `quest_tracker.lua`:

- In CET the fields of `QuestTrackerGameController` have no `m_` prefix:
  `questTrackerContainer`, `QuestTitle`, `ObjectiveContainer`, `TrackedMappinContainer`.
- `GetDesiredSize()` works on its widgets. The interface is laid out 3840 by 2160, at
  scale 1, and fits the screen by height.
- The container was 219 high with two lines of quest text and 162 with one, so a line
  is 57. It starts about 681 from the top. Its parent panel was 274 for the same 219.
- The minimap ends 0.07 of the screen height from the right edge. The quest text starts
  0.366 from it. In combat the button hints started at 0.74 of the height.
- Every trace of a fight opened with a hit on a `crowd` target, and the owner had shot a
  cop: patrol cops are part of the crowd. The scripts treat them as police as well
  (`IsPrevention()`). Decided: shooting them keeps costing style.

Not seen in game yet: quest text longer than two lines, and other screen shapes.

## Still needs the game

Run the probe; it prints each of these and collects the distinct values.

### `PlayerPuppet::OnHit`

- [x] **Does it fire for hits on NPCs, not just on the player?** The mod relies
      on CET resolving `PlayerPuppet.OnHit` to the inherited
      `ScriptedPuppet::OnHit`, so that `self` can be an NPC. If the probe only
      ever reports `selfIsPlayer true`, style can only ever decrease, and the
      design needs rethinking rather than patching. **Check this first — most
      of the rest is moot if it fails.**
- [x] `self:IsBoss()` — still exists; not yet seen returning true.
- [x] `self:IsIncapacitated()` — gates the execution bonus.
- [x] `self:IsCrowd()` / `self:IsVendor()` — civilian punishment. Patrol cops count as crowd.
- [x] `self:IsHostile()` — surprise bonus.

### `PlayerPuppet::OnHealthUpdateEvent`

- [x] **Was the likeliest to be wrong; the threshold is fine (see findings).** The guard is `event.healthDifference <= 1`,
      meant to ignore passive regen. Post-2.0 health is a percentage of max
      rather than a flat pool, so a real heal may now be a small number and get
      filtered out, or regen ticks may exceed 1 and get punished. The probe
      prints raw values; pick the threshold from those.
- [ ] `entEntity.GetEntityID(self).hash` comparison against the player.
- Since 2026-12-20 a rise in health costs nothing and is only logged (`health`): it cannot say who
  healed. See the next section.

### Heals the player triggers, added 2026-12-20

- The heal button has two routes. Inhalers and injectors go through the use animation
      (`ConsumableUseEvents.OnUpdate`) to `ItemActionsHelper.UseHealCharge`. Healing cyberware, which is
      Blood Pump, goes straight from `EquipmentSystemPlayerData.WeaponManipulation` to
      `ItemActionsHelper.UseItem`, with no animation and another action (`UseAction`).
- [x] Why the owner's heals gave no `heal` line on 2026-12-21: V has Blood Pump (confirmed by the owner)
      and only the first route was hooked. With each step marked in the log, one heal gave
      `ProcessItemAction` in the same frame as the rise (+16.5), and no use animation, `UseHealCharge` or
      `UseHealChargeAction.CompleteAction`. The markers are gone again.
- [x] `Observe('ItemActionsHelper', 'UseItem;GameObjectItemID', ...)` charges Blood Pump. Seen 2026-12-21:
      two `heal` lines with `type=gamedataItemType : Cyb_HealingAbility`, 3.8 points at D and 7.5 at C as
      designed. The second had no `health` line, so a heal that restores little or nothing costs too.
      Sandevistan showed twice as `useitem` (type `Cyberware`) and cost nothing. Berserk and optical
      camo take the same route and were not tried. A press with no charges
      left never gets this far; the game stops it in `IsUsingConsumableRestricted`.
- [ ] `Observe('ItemActionsHelper', 'UseHealCharge;GameObjectItemID', ...)` fires for an inhaler or
      injector. Not seen in game: it needs Blood Pump taken out.
- [x] `UseConsumableEffector.ActionOn` / `RepeatedAction` (`autoheal` in the log) reach CET. Seen
      2026-12-21: six, each with a `health` line in the same frame (+32.9 five times, +41.0 once),
      and none cost style. Five came in the frame V was hit and one in the frame of a takedown, so
      they were automatic. Which cyberware or perk it was is not in the log.

### Repetition, added 2026-12-20

- [x] Seen 2026-12-21: every hit with a weapon read `item:`, three weapons told apart, two of them the same
      after switching away and back (the third was used once), and the pay fell and started again as designed.
      `attackData:GetWeapon()` and `weapon:GetItemID()` with `ItemID.GetTDBID`: the log's `weapon=`
      field should read `item:<hash>:<length>`, the same for every hit with one gun, also after
      holstering it and drawing it again. `entity:` means the item could not be read, `?` that the
      weapon could not be read at all (repetition is then off); no field means no weapon (grenades
      are expected to show none).

### `PlayerPuppet::OnCombatStateChanged`

- [x] Are the state values still `1` entering combat and `2` leaving? Yes. The code
      compares raw integers. The probe logs every transition.
- [ ] Going from stealth back into the same fight no longer replays the intro warning
      (checked with stubs). Not seen in game yet.

### CET kit (`cet-kit/GameUI.lua`)

Upstream declares `framework = '1.29.0'` while CET is at 1.39.2, and the file
has not changed materially since December 2023.

- [x] Meter hides in menus, inventory and map. Loading was not looked at on its own.
- [x] Meter hides in the scanner and comes back.
- [ ] **Scanner to quickhack switch.** From reading, not seen in game: 2.x swaps the two
      with `SwapGameContext`, which the kit does not observe, and the swap branch of its
      `updateContext` cannot be reached. The kit may then report the default state while
      the quickhack panel is open, so the meter could show there. The fix is upstream.
- [x] **Fast travel** worked without errors. The previously vendored copy carried three local
      workarounds on the `FastTravelSystem` observers that upstream does not
      have. Those are now gone. If fast travel throws in the CET console, that
      guard was load-bearing and the fix belongs upstream, not in `cet-kit/`.

## What the reflection data opened up for the roadmap

This is the useful surprise: most of the To Do list maps onto fields that
already exist, rather than needing to be derived.

### Wall bounced shots — `attackData.numRicochetBounces`

`gamedamageAttackData` carries this as an `int32_t`, not a boolean. So the
bonus can scale with bounce depth instead of being a flat flag, which is much
closer to the DMC/Ultrakill feel the mod is going for.

### Rate of fire — `attackData.triggerMode`

The `-- TODO check weapon type and add rate of fire modifier` in `init.lua` has
a direct answer. `gamedataTriggerMode` is:

```
Burst = 0, Charge = 1, FullAuto = 2, Lock = 3, SemiAuto = 4, Windup = 5
```

Full-auto spraying should plainly be worth less per hit than placed semi-auto
shots. `attackData.weapon` and `attackData.weaponCharge` are there too, so
charged-shot bonuses are available.

### Headshots — `attackData:HasFlag(hitFlag.Headshot)`

`hitFlag` is declared in the game's scripts, not in native code, which is why a
search of the native reflection data missed it. The damage system sets
`Headshot` after `OnHit` has fired, so read it with
`ObserveAfter("ScriptedPuppet", "DamagePipelineFinalized", ...)`. The same enum
has `WasKillingBlow`, `WeakspotHit` and `CriticalHit`. Confirmed in game on
2026-12-20 for `Headshot`, `WasKillingBlow` and `CriticalHit`.

### Boss factor — `gamedataNPCRarity`

Rather than a binary `IsBoss()`, the game has a ladder:

```
Boss, Elite, MaxTac, Officer, Rare, Normal, Trash, Weak
```

A rarity-scaled multiplier would be both more robust than `IsBoss()` and better
design — killing Trash should not pay like killing MaxTac.

### Repetition — `gamedataHitPrereqConditionType.ConsecutiveHits`

Done another way on 2026-12-20: the mod counts hits per weapon itself (see
`docs/superpowers/specs/2026-12-20-civilians-heals-repetition-design.md`). The game's own hit-prerequisite system has a `ConsecutiveHits`
condition, which suggests tracking consecutive same-weapon or same-attack-type
hits is an idiom the engine already supports.

That same enum also lists `SelfHit`, `TargetIsCrowd`, `TargetKilled`,
`DismembermentTriggered`, `WoundedTriggered`, `BodyPart` and `WeaponType` —
effectively a menu of scoring hooks worth reading before designing more.

## Running the probe

The order matters, because the probe stops logging detail early: after 25 hits
and after 15 health events. `IsBoss`, `IsCrowd`, `IsVendor` and
`IsIncapacitated` are only printed for those first 25 hits, so a full-auto
weapon can use them all up before the interesting targets. Reloading all mods
from the CET window starts both counts again; `probe-log.txt` is appended to,
never overwritten.

Update CET to a release that supports your game patch first. An old one will
not load, and the probe then does nothing.

1. Copy `tools/style-rank-probe/` into
   `<game>/bin/x64/plugins/cyber_engine_tweaks/mods/style-rank-probe`.
2. Bind **Style Rank probe: dump summary** under CET → Bindings.
3. Load a save and, in this order: lose some health and heal; hit one civilian;
   hit one tough enemy; then single shots to the head, the body and off a wall
   with a semi-auto weapon. Use a full-auto weapon last.
4. Press the dump hotkey.
5. Read `probe-log.txt` next to the probe's `init.lua`, and fill in the boxes
   above.

The probe changes nothing in game and reads every value through `pcall`, so a
field the patch removed reports as an error line instead of breaking the run.

## Scoring on 2.x

Since 2026-12-20 hits are scored in `ScriptedPuppet.DamagePipelineFinalized`, where the game has
set its flags, not in `OnHit`. The bonuses for surprise, bosses and downed enemies are read just
before the game's own function runs, because that function turns a neutral target hostile. The
rules and amounts are in `docs/superpowers/specs/2026-12-20-headshots-and-balance-design.md`.

Seen in the log on 2026-12-20 and 2026-12-21: `BreachHit`, `WeakspotHit`,
`ScriptedPuppet.RewardKiller` and `NPCPuppet.OnIncapacitated`. Not yet seen: `WasBlocked()` or
`WasDeflectedAny()` answering true, and `ScriptedWeakspotObject.DamagePipelineFinalized`.

Known doubts:

- `TankTurret` weak spots are not counted: the class has no function of its own to observe.
- A highlighted spot stopped by armour loses `BreachHit` but keeps `WeakspotHit`, so it may still
  count as precise.
- Non-lethal knock-outs reach `RewardKiller` (`nonlethal=true`, nine on 2026-12-21, all paid; eight of
  them also had the killing blow flag). Grapples are not seen yet.
  `hitFlag.FinisherTriggered` reaches CET (`finisher=true`, eight times on 2026-12-21), on a hit with no
  damage. With the animation (attack type 0) the enemy goes down 3 seconds later, 8.4 with Sandevistan on;
  the mod's clock does not slow down with the game's. A quick finisher
  (`StrongMelee`) kills in the same frame, and `RewardKiller` may name nobody. Since
  2026-12-21 `OnIncapacitated` pays too, if V damaged the enemy in the last 10 seconds. The log's
  `down` lines with `paid=false` show any that still pay nothing.

## Tuning, once it runs

The balance was retuned for 2.x on 2026-12-20, from two traced fights and simulations, not from
play. All the amounts sit together at the top of `init.lua`. Expect to revisit them after the first
session with the log. Repetition is in since 2026-12-20 (8 full hits per weapon, then 5% less each,
down to 70%), simulated together with the rapid-hit rule; tune the two together.
