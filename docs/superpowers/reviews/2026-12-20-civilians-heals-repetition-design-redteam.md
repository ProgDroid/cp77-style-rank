# Red-team review: civilians, heals and repetition design

Reviewed 2026-12-20: `../specs/2026-12-20-civilians-heals-repetition-design.md`, against `init.lua`,
`hits.lua`, `docs/compatibility-2x.md`, the balance spec it builds on, and the decompiled game scripts.
The owner's three choices (per-weapon repetition, civilian cost by time, charging heals on the item-use
action) are taken as given. Objection 1 does not reopen the third choice. It shows that the hook the spec
names does not do what the spec says.

Verdict: the civilian change is fine as written. The heal change, as specified, will probably go on
charging the automatic heal that issue `zi9` was filed for. The repetition change acts as a hidden retune
of a balance the owner has just said feels good, and it keys weapons by an identity that may not last.

How sure each claim is:

- **Scripts**: read in the decompiled scripts. Paths are relative to `scripts/`.
- **Code**: read in this repo.
- **Simulated**: a scratch model of the balance rules (described under objection 2). It is not the
  balance spec's own simulation, which was not kept.
- **Unknown**: neither source settles it.

## The three objections

### 1. The heal hook is reached by an automatic heal path (b: a requirement assumed, not established)

The spec says (section 2): "Biomonitor and Second Heart are stats and status effects worked out natively;
no script path of theirs reaches that action." The scripts contain a class whose only job is to fire that
action automatically.

**Scripts:** `core/gameplay/effectors/useConsumableEffector.script` 1-34:

- `UseConsumableEffector extends Effector`, with `ActionOn` and `RepeatedAction` (both `export`). Each
  calls `ExecuteAction(owner)`.
- `ExecuteAction` reads the player's active consumable
  (`EquipmentSystem.GetData(owner).GetActiveConsumable()`). For a `Cyb_HealingAbility` (Blood Pump) it
  takes the `Use` action. For anything else (inhalers, injectors) it takes
  `ItemActionsHelper.GetUseHealChargeAction`.
- It then calls `ItemActionsHelper.SetupItemAction(...)`, which builds `new UseHealChargeAction`
  (`cyberpunk/items/actions/itemActionsHelper.script` 262-263), and then `action.ProcessRPGAction`.
- `BaseScriptableAction.ProcessRPGAction` (`cyberpunk/devices/core/baseDeviceActions.script` 480-501)
  calls `CompleteAction` directly when the cost is paid and the activation time is 0. That is the function
  the spec observes.
- This path never calls `IsPossible`, which the player path does
  (`itemActionsHelper.script` 197-209).

An effector is attached to items, perks and cyberware by TweakDB records. The scripts declare the record
type (`UseConsumableEffector_Record`, `core/data/tweakDBRecords.script` 9873) but contain no TweakDB data.
So **which items or perks use it is Unknown from the scripts.** A grep for `Biomonitor` finds nothing in
the scripts. That shows Biomonitor is defined in TweakDB. It does not show that Biomonitor's healing is
native. TweakDB effectors run script classes such as this one. An effector that uses the health item in
the heal slot by itself is exactly what an automatic heal would be built from.

What makes this the strongest objection:

- The issue exists because of one observed automatic heal: a single `healthDifference` of `+32.9`
  (`docs/compatibility-2x.md` 81-83). What produced it was never recorded. If it was this effector, the
  spec charges exactly the case it was written to exempt.
- The spec's stated failure mode ("if CET never fires the action, heals cost nothing. That is the safer
  mistake") is the wrong way round. The likelier mistake is that it fires for both kinds of heal, and
  nothing in the planned log tells the two apart.
- Second Heart is not native either. It is scripted (`cyberpunk/player/psm/highLevelTransitions.script`
  779 applies `BaseStatusEffect.SecondHeart`; `cyberpunk/player/playerListeners.script` 621-637 switches
  god mode). The spec's conclusion still holds for it, because a grep finds no `UseHealCharge` call there.

**Fix, without reopening the owner's choice:** charge at the caller, not inside the action.

- `ItemActionsHelper.UseHealCharge` has exactly one call site, the player's consumable state
  (`cyberpunk/player/psm/consumableTransitions.script` 226). Observing that static function charges only
  heals the player pressed for. Whether CET 1.39.2 can observe a static script function is Unknown, so try
  it in the same session.
- Fallback: observe `UseConsumableEffector.ActionOn` and `RepeatedAction`, set an "automatic" flag there,
  and have the `CompleteAction` observer skip the charge when the flag is set.
- Either way, log three fields on each `heal` line: who called (PSM or effector), the executor, and the
  item's TweakDB id. One session then settles which items are automatic. Without those fields the log
  shows that the action fired, but not who fired it.
- Or read it in the CET console:
  `for _, r in ipairs(TweakDB:GetRecords("gamedataUseConsumableEffector_Record")) do print(r:GetID()) end`.

### 2. Repetition as specified cuts one-weapon fights by about one letter. A switch bonus gives most of the value without that (a: a simpler design)

Most Cyberpunk fights are fought with one weapon. Under the spec's rule, about 10 seconds of shooting
with one weapon brings every later hit down to half pay. The rule does not change which play style comes
out on top. It lowers all of them.

**Simulated.** The model uses the rules in `init.lua`: the pay and cost ranges, the 1 s proportional
window, precision ×1.5, a takedown every 4 s, a hit taken every 5 s, 60 s fights, and automatic fire at
9 hits a second for 3.3 s with 2 s reloads. Repetition is applied as the spec describes: the count goes up
by `min(1, sinceHit)` per hit, pay is 1 up to a count of 5, then 10% less for each count above 5, and
never below 0.5. The model's baseline matches the balance spec's fast rows (headshot every 1 s reaches SSS
at 22 s, against 21 in the spec; body shot every 1 s reaches SSS at 42 s, against 41). It reads about
11 points low on the slow rows (headshot every 2 s gives SS 61%, against SS 72% in the spec). So read the
changes between columns, not the exact letters.

| Fight (60 s) | Without repetition | With repetition |
|---|---|---|
| Headshot every 1 s | SSS, reached at 22 s | SS, 53% |
| Headshot every 2 s | SS, 61% | S, 55% |
| Headshot every 3 s | SS, 17% | S, 28% |
| Body shot every 1 s | SSS, reached at 42 s | SS, 11% |
| Automatic fire with reloads | SS, 63% | S, 56% |
| Headshot every 1 s, switching weapon every 10 s | SSS, reached at 22 s | SSS, reached at 24 s |

- Every one-weapon row drops by about one letter. The ranking between rows is the same as before:
  headshots every 2 s and spraying are as close with the rule as without it. So the rule makes no new
  distinction between play styles. Its only distinguishing effect is resetting the count on a switch.
- The time-weighted count makes it worse for the precise shooter. A headshot every second adds 1 to the
  count each second. Automatic fire with reloads adds about 0.6 a second (3.3 counts per 5.3 s cycle). The
  careful shooter's pay drops faster than the sprayer's.
- The owner's latest feedback (`NEXT.md`, handoff `0466108`) is that the first logged session climbed to
  S and felt good. This rule takes about a letter off that.

**Simpler alternative:** keep `repetitionModifier` at 1. Pay a switch bonus instead: the first hit with
a weapon other than the one that landed the last hit pays extra, for example ×1.25. It is still per
weapon, as the owner chose. It needs one stored key, with no counter, no curve and no time-weighting. It
rewards mixing weapons, leaves the one-weapon curve the owner has just approved alone, and can be tuned
without re-running the whole balance table. If repetition later turns out to be needed, add the decay
then, using evidence from the log.

### 3. Weapon identity is keyed to a spawned entity, and the gaps all fail open (c: the 6-month collision)

The spec keys weapons by "`attackData:GetWeapon()`, told apart by its entity hash", and "when it cannot be
read, the hit pays in full and the count is left as it was".

- **`GetWeapon()` is nil for grenades. Scripts:** `cyberpunk/damage/preAttack.script` 52-57 sets the
  weapon only if `EffectScriptContext.GetWeapon(ctx)` casts to `WeaponObject`. `WeaponGrenade extends
  ItemObject` (`cyberpunk/items/combat_gadgets/fragGrenade.script` 36), not `WeaponObject`
  (`cyberpunk/items/weapon.script` 77), so that cast gives nil for a grenade. The same holds for anything
  else that is not a weapon object: explosive barrels, a car hitting someone. Under the spec those hits
  pay in full forever and never count. Grenades never reset the count either, although they are the
  clearest case of mixing it up.
- **Melee, fists and thrown weapons do carry a weapon.** `meleeTransitions.script` 3406 and
  `finisher.script` 147 call `SetWeapon`. `damageSystem.script` 2058 calls `GetWeapon().IsThrowable()` on
  V's hits, so thrown weapons arrive as a `WeaponObject`. Whether a thrown knife that comes back is the
  same entity is Unknown.
- **Whether the entity hash survives holstering and drawing again is Unknown.** The scripts do not
  settle it. A holstered weapon is taken out of `AttachmentSlots.WeaponRight` (`player.script` 2508-2571
  handles `ItemRemovedFromSlot` for it) and is not visible on V. That suggests the object is despawned and
  a new dynamic entity is made when it is drawn again, but that is not confirmed. If it is so:
  - Putting the weapon away and drawing it again would reset the count for free.
  - So would anything that holsters automatically: ledge climbs, vehicles, some animations.
  - The hit log could not show this unless it records the hash.
- **The 6-month collision:** the parking lot and `docs/compatibility-2x.md` already list more per-weapon
  features: rarity, `triggerMode`, bonuses for ricochets and charged shots. Each one will need a stable
  weapon identity. If the identity is an entity hash now, every later feature inherits the same
  holstering and nil gaps. All the gaps fail open: unreadable means full pay, and a new entity means a
  reset. The temporary hit log is the only thing that would detect them, and it is due to be removed. The
  heal hook is the same: if a game patch moves the call, heals become free, and nothing reports it once
  the log is gone.

**Fix:** key by item identity, `weapon:GetItemID()` (its TweakDB id and seed), not by entity hash. Log
both for one session, holstering at least once, to confirm which one stays the same. Treat a nil weapon
as its own kind of attack: the attack type (`Thrown`, `Explosion` and so on) is already in `hits.lua`.
Then a grenade resets the count and can itself be counted, and does not escape the rule.

## Fixed check: pairs of facts and what a reader will infer from them

| # | Sentence (spec) | Facts set side by side | What a reader infers | Status |
|---|---|---|---|---|
| F1 | §2 "Using a healing item goes through … `UseHealChargeAction` declares `CompleteAction`. Biomonitor and Second Heart are stats and status effects worked out natively; no script path of theirs reaches that action." | The player path reaches the action (true, scripts). Biomonitor is not in the scripts (true; a grep finds nothing). | `CompleteAction` fires only for heals the player triggers. | **Unsupported, and contradicted** by `UseConsumableEffector` (objection 1). "Worked out natively" is also wrong for Second Heart, which is scripted. |
| F2 | §2 Why: "an automatic heal (Biomonitor, Second Heart, perks) lowered style" | One automatic heal of +32.9 was observed (true). Three sources are named. | The observed heal came from one of the named sources, and the hook would tell it apart. | **Unsupported.** The `+32.9` was never attributed to anything (`compatibility-2x.md` 81-83). |
| F3 | §2 "`HealthUpdateEvent` carries only `value` and `healthDifference`, so a health reading cannot say where a heal came from." | The event has two fields (true: `cyberpunk/player/playerEvents.script` 58-62). | Health readings cannot tell heals apart, so the item action is the only signal there is. | The first half holds. The "only signal" part is unsupported: status effects and the effector are other signals (objection 1). |
| F4 | §2 Left out: "the old inhalers and injectors … go through `ConsumeItem` instead, and so does food. They are rare in a fight and cost nothing." | The old items' route (true, `consumableTransitions.script` 220-223). "Rare" (not measured). | All the ways to heal are now listed: `UseHealCharge` is charged and `ConsumeItem` is exempt. | **Unsupported.** "And so does food" is only partly true: food and drink go through `EatItem`, `DrinkItem` or `ConsumeItem` depending on their tags (`player.script` 2660-2673). Breakdown below. |
| F5 | §3 Expected effect: "the owner's traced fight on 2.51 (8 hits in 34 s, one weapon) loses little." | 8 hits in 34 s (true, balance spec). One weapon. | Repetition costs little in real play. | **Unsupported.** It is true for that fight: hits 6, 7 and 8 pay 0.9, 0.8 and 0.7, so 0.6 of 8 hit-pays (7.5% of hit income) is lost, if every hit was more than 1 s apart, which is Unknown. That fight is the slowest one on record (about one hit every 4 s) and never left the low letters. The later session that reached S was not used. Simulated faster fights lose about a letter (objection 2). |
| F6 | §1 Approaches: "the same once-a-second limit as being hit (a crowd sprayed for 3 s would cost once)" | The hurt limit exists (true, `init.lua` 433-441). | The limit would make 3 s of spraying cost once, so it is very different from the chosen rule. | **False as stated.** `tookDamage` resets `sinceHurt` only when it charges, so a 3 s spray is charged at about t = 0, 1 and 2: three times, about the same as the chosen rule. The two options differ only for separate shots less than 1 s apart. The owner chose between two options described as very different that are nearly the same. The choice is still fine, but the description should be corrected. |
| F7 | §3 "A shotgun blast is one hit; 3 s of spraying is about 3." | The time-weighted count (as defined). | The count equals the seconds spent firing. | Slightly off. A burst that starts from rest counts its first hit as 1, plus 26 more at 1/9 each: about 3.9, not 3. |
| F8 | §1 Why: "every pellet that hits a civilian costs style today" | The code charges per hit (true, `init.lua` 360-361). Enemy hits are paid by time (true). | In the game, each pellet arrives as its own `DamagePipelineFinalized` on the same civilian. | **Unverified premise.** Issue `r28` came from a code review, and no log in `compatibility-2x.md` shows pellets. It is likely enough that the fix is still worth having, and it costs little. |
| F9 | §3 "The first 5 hits … pay in full. Each hit after that pays 10% less, down to half at the 10th." | — | — | Adds up: 0.9, 0.8, 0.7, 0.6, 0.5 for hits 6 to 10. |

F1 is the same finding as objection 1. F6 is a factual error in the record of a decision, but it does not
outweigh objections 2 or 3, because the chosen civilian rule works either way.

### Breakdown for F4: every way health can go up, and what the spec does with it

There are 7 ways, found in the scripts:

| # | Route | Who triggers it | Under the spec |
|---|---|---|---|
| 1 | Consumable state → `ItemActionsHelper.UseHealCharge` → `UseHealChargeAction` (`consumableTransitions.script` 226) | Player | Charged, as intended |
| 2 | `UseConsumableEffector` → `UseHealChargeAction` (`useConsumableEffector.script` 26) | Automatic | **Charged, not intended** |
| 3 | `UseConsumableEffector` → `Use` action on a `Cyb_HealingAbility` (Blood Pump) (`useConsumableEffector.script` 23) | Automatic | Free; the spec does not mention it |
| 4 | Consumable state → `ConsumeItem` for `Old_Inhaler` and `Old_Injector` (`consumableTransitions.script` 220-223) | Player | Free, named in the spec |
| 5 | Food, drink and alcohol through `EatItem`, `DrinkItem` or `ConsumeItem`, including items used up automatically when a stack overflows (`player.script` 2660-2673) and items used straight from loot (`cyberpunk/managers/rpgManager.script` 3106-3121) | Player or automatic | Free, named only as "food" |
| 6 | Second Heart: a status effect and god mode, scripted (`highLevelTransitions.script` 779, `playerListeners.script` 621-637) | Automatic | Free, because a rise in health costs nothing on its own |
| 7 | Regeneration from stats and perks (native) | Automatic | Free, for the same reason |

7 routes = 2 charged (1 intended and 1 not) + 2 named as exempt + 3 the spec does not mention (2 free by
the health-rise rule, plus Blood Pump's automatic use). One more is Unknown: Blood Pump used by hand. It
goes through the same consumable state (`consumableTransitions.script` 130-133 checks `BloodPump`) and
reaches line 226. Whether that ends in `UseHealChargeAction` depends on whether its TweakDB record has a
`UseHealCharge` action, which the scripts cannot show. If it has none, a heal the player triggers is
free.

## The questions the review was asked to check

- **Can Biomonitor, Second Heart or any automatic heal reach `UseHealChargeAction.CompleteAction`?** Some
  automatic path can. `UseConsumableEffector` reaches it (Scripts, objection 1). Which TweakDB records use
  that effector is Unknown. Second Heart cannot (Scripts).
- **Is a CET `Observe` on a class that overrides `CompleteAction` sound?** Yes, by this repo's own rule
  (observe the class that declares the function). `UseHealChargeAction` declares an override
  (`useHealCharge.script` 4). It is reached by a virtual call from the scripted
  `BaseScriptableAction.ProcessRPGAction`. No class extends `UseHealChargeAction` (a grep for
  `extends UseHealChargeAction` finds nothing). The observer should still check `self:GetExecutor()` is
  the player. Being sound does not make it discriminating: see objection 1.
- **Can `GetWeapon()` be nil for melee, fists or thrown weapons?** For melee and finishers, no: they set
  it explicitly. For thrown weapons it is set (`damageSystem.script` 2058). Fists: Unknown from the
  scripts. They go through the same melee path, which sets the weapon object, but whether fists are a
  `WeaponObject` is TweakDB data. **For grenades it is nil** (Scripts, objection 3).
- **Are `WeaponObject` entity hashes stable across holstering and drawing again?** Unknown. The scripts
  show the weapon leaving its slot, which suggests a new entity, but not whether the entity is pooled.
  Key by `GetItemID()` and log both.

## Not in dispute

- The civilian rule: per-civilian-timer proportional cost. It is cheap, mirrors the enemy rule, and has
  no gap found.
- "A rise in health costs nothing by itself" is right whatever happens with objection 1.
- Counting the precision bonus on the reduced pay, and leaving takedowns and costs out of repetition, are
  both consistent with the balance spec.
