# Shotgun on civilians, automatic heals, repeated attacks

Status: approved by the owner, 2026-12-20.
Issues: cp77stylerank-r28 (shotgun on civilians), cp77stylerank-zi9 (automatic heals),
cp77stylerank-4n4 (repetition).

Three small changes to the scoring, decided in one conversation. Each is checked with stubs
only until it is played.

## 1. A shotgun blast on a civilian costs once

**Why:** every pellet that hits a civilian costs style today, so one blast can drop a whole rank,
while hits on enemies are already paid by time.

**Rule:** a civilian hit less than 1 s after the last civilian hit costs in proportion to the gap,
the same rule as hits on enemies. One blast costs what one bullet does; spraying a crowd costs about
one hit a second. The cost itself is unchanged (15 at D to 22.5 at SSS).

**Approaches:** the same at-most-once-a-second limit as being hit (close in effect, but a different
rule from the one hits on enemies follow); once per civilian per second (needs a table of civilians,
and a blast into a crowd would still cost once per person). The owner took the rule that mirrors
hits on enemies.

## 2. Only heals the player triggers cost style

**Why:** an automatic heal (Biomonitor, Second Heart, perks) lowered style as if the player had
healed. Decided 2026-12-20: tell the two apart.

**What the scripts show:** `HealthUpdateEvent` carries only `value` and `healthDifference`, so a
health reading cannot say where a heal came from. Using a healing item goes through the
consumable state machine (`consumableTransitions.script`, the use animation) to the static
`ItemActionsHelper.UseHealCharge`; that is its only caller. The action it runs,
`UseHealChargeAction.CompleteAction`, is also reached by `UseConsumableEffector`
(`core/gameplay/effectors/useConsumableEffector.script`), which fires a heal item with no player
input. Which perks or cyberware use that effector is not in the scripts. The red-team review caught
this; the first draft observed `CompleteAction` and would have charged those automatic heals.

**Rule:** observe the static `ItemActionsHelper.UseHealCharge` by its full name,
`UseHealCharge;GameObjectItemID` (CET observes a scripted static only by its full name: the name,
then its parameters' types, as in its own example `IsSwimming;PlayerPuppet` for
`IsSwimming(player : weak<PlayerPuppet>)`; the callback gets no `self`). The plan review caught that
the short name would not fire. Each call costs what a heal costs today (0.75 of being hit), and does
not count towards the once-a-second limit. A rise in health costs nothing by itself. The temporary
hit log records each call (`heal`), each automatic use through the effector (`autoheal`), and each
rise in health above 1 (`health`), so one session shows which of them reach CET.

**Failure mode:** if CET never fires the hook (for example because the full name is spelled
differently), heals cost nothing. That is the safer mistake, and the log shows it as `health` lines with no
`heal` line.

**Added 2026-12-21:** healing cyberware (Blood Pump) takes over the heal button and never reaches
`UseHealCharge`; it goes to the static `ItemActionsHelper.UseItem` instead. The player still presses the
button, so it costs the same. That function also runs every other cyberware V activates, so the mod
charges only the item type `Cyb_HealingAbility`. `UseConsumableEffector` calls neither function, so
automatic heals stay free with Blood Pump too.

**Left out:** the old inhalers and injectors (`Items.Old_Inhaler`, `Items.Old_Injector`) go through
`ConsumeItem` instead, and so does food. They are rare in a fight and cost nothing.

## 3. Repeating one weapon stops paying full value

**Why:** as in Devil May Cry, doing the same thing over and over should earn less than mixing it
up. `repetitionModifier` was always 1.

**Approaches:** the same weapon (chosen by the owner); the same kind of attack (ranged, melee,
thrown), which is too coarse: a player who only shoots would always be marked down; a decay over
time with no reset, which does not reward switching; a bonus for the first hit after switching
(from the red-team review), which the owner called the same idea with a higher baseline.

**Strength:** the first rule agreed (5 free hits, 10% less a hit, half at worst) took about one
letter off every one-weapon fight in simulation, slow careful shooting included. The owner chose a
gentler one.

**Rule:**

- The first 8 hits with a weapon pay in full. Each hit after that pays 5% less, down to 70% at the
  14th. A hit with any other weapon starts the count again, for that weapon.
- Hits count by time, as their pay already does: a hit less than 1 s after the last one counts as
  the fraction of a second that passed. A shotgun blast is one hit; 3 s of spraying is about 3.
- The precision bonus multiplies the reduced pay. Takedowns, civilian costs and being hit are not
  affected.
- The weapon is `attackData:GetWeapon()` (`attackData.script`), told apart by its item record
  (`ItemID.GetTDBID(weapon:GetItemID())`), so that drawing it again is not a fresh weapon; its
  entity hash is the fallback. Two copies of one gun model therefore count as one weapon, which is
  how a player sees it. When neither can be read, the hit pays in full, the count is left as it
  was, and the log shows `weapon=?`. Grenades report
  no weapon (`WeaponGrenade` is not a `WeaponObject`), so they always pay in full; they are limited
  anyway.
- The count starts again with each fight.

**Expected effect,** simulated through the real `init.lua` (60 s fights, a takedown every 4 s and a
hit taken every 5 s; automatic fire 3.3 s on, 2 s reload; all assumed):

| Fight | Before | After |
|---|---|---|
| The traced fight on 2.51, rebuilt from its counts (approx.) | B, 22% | B, 22% |
| Headshot every second | SSS after 22 s | SSS after 32 s |
| Headshot every 2 s | SS, 53% | SS, 24% |
| Headshot every 3 s | SS, 14% | S, 61% |
| Body shot every second | SSS after 42 s | SS, 39% |
| Automatic fire | SS, 70% | SS, 20% |
| Any of these, switching weapons every 5 hits or each magazine | | unchanged |

The traced fight has only 8 hits, so it never reaches the first reduced hit; it says nothing about
faster fights. Precision still beats spraying. The simulation is `tools/balance-sim/`; rerun it
after any change to the amounts.

Reviews: `../reviews/2026-12-20-civilians-heals-repetition-design-redteam.md`,
`../reviews/2026-12-20-civilians-heals-repetition-plan-redteam.md`.
