# Red-team review: headshots and balance design

Reviewed 2026-12-20: `../specs/2026-12-20-headshots-and-balance-design.md`, in its version with the 1 s
rapid-hit window and the 60 s table, against `init.lua`, the decompiled game scripts, the in-game trace
and the simulation behind the table.

Verdict: the direction holds and the table reproduces exactly. Three things should change before code is
written: where takedowns come from, the weak spot hook, and how rapid fire is paid.

How sure each claim is:

- **Scripts**: read in the decompiled scripts. Paths are relative to `scripts/`.
- **Trace**: seen in game, in the 2.51 trace.
- **Simulated**: run through the spec's own simulation (`sim5.py`, config `NEW`), changing only what is
  stated.
- **Unknown**: neither source settles it.

## The three objections

### 1. The takedown rule needs a new, unseen hook, when the hook the design already uses carries a kill flag (a)

The spec adds `RewardKiller`, per-enemy memory and a double-fire rule. `hitFlag.WasKillingBlow` is
available in `DamagePipelineFinalized`, the hook every other rule here uses, and it has **already been
seen in CET** (`docs/compatibility-2x.md` lines 84-86 and 218-219). The spec never mentions it.

What the scripts say about the flag (`cyberpunk/damage/statPoolsManager.script` 187-222):

- It is set when the damage exceeds the health that is left. There is no lethal or non-lethal test, so a
  hit that knocks an enemy out should set it too. That has not been seen in game.
- Damage over time and quickhack damage go through the same pipeline. The trace shows such ticks arriving
  as `Effect` hits with V as instigator. The handler must read the flag before it drops `Effect` hits.
- The instigator is on the hit itself, so credit is exact.

`RewardKiller` is weaker on credit. `FindAndRewardKiller` (`core/entity/gameObject.script` 1617-1683)
picks **at random** among the sources in the damage history, and that history is cleared whenever damage
arrives in a later frame (1567-1583). It only holds the last frame in which the enemy was hurt.

It is also not established that it covers every knock-out, which is an owner requirement. `HandleDefeated`
is its only route for defeats (`cyberpunk/puppet/scriptedPuppet.script` 428-430), reached from the
`Defeated` status effect (2469-2477). The other ways to be down:

| Status effect type | Script path to `RewardKiller` |
|---|---|
| `Defeated` | Yes |
| `DefeatedWithRecover` (fist fights, `NPCPuppet.script` 3754-3757) | None found (2478-2480) |
| `AndroidTurnOff` | None found (2484-2490) |
| `Unconscious` | None found (2481-2483) |

The non-lethal knock-out applies the record `BaseStatusEffect.Unconscious` (`NPCPuppet.script` 3761-3765).
Its type is set in TweakDB, not in the scripts, so whether it takes the first or the last row is
**unknown**. If it is the last, non-lethal weapons pay no takedown at all.

What the flag alone would miss: takedowns without a damage hit, such as grapples, synced finishers (their
hit carries `DealNoDamage`, `cyberpunk/player/psm/finisher.script` 143) and System Collapse. The game
records one point of damage for grapples and System Collapse so that they can be credited, but a grapple
ends in the same `Unconscious` effect as above or in a kill, so `RewardKiller` may not see all of them.

**Change:** score takedowns from `WasKillingBlow` first. Log `RewardKiller` beside it for one session, and
add it only for what the flag is seen to miss. Remember each enemy either way: a downed enemy can keep a
sliver of health (`NPCPuppet.script` 49-54), so a second killing blow is possible.

### 2. The weak spot hook names a class that does not have the function (b)

"How" says to observe `WeakspotObject`. That class does not declare `DamagePipelineFinalized`
(`core/gameplay/weakspot.script` 93-109). The override is on its subclass, `ScriptedWeakspotObject` (136,
664-678).

`CLAUDE.md` records what CET does in this situation: observing `PlayerPuppet.OnHit` resolves to the
inherited function and catches NPCs. By the same rule this hook lands on
`GameObject.DamagePipelineFinalized`, and `ScriptedPuppet`'s version calls that through `super`
(`scriptedPuppet.script` 4933-4938). So every ordinary hit on an NPC, and every hit on V, would reach the
weak spot handler as well.

The consequence, if the handler does what the spec says and counts a precise hit:

- The inner call finishes first, so the 1.5 times payment lands first. The ordinary handler then runs with
  a gap of about 0 s and pays about nothing.
- Every body shot pays as a headshot, and the headshot bonus is invisible. Simulated: body shots at 1 per
  second reach SSS at 24 s, the same as headshots.

If CET does not resolve it that way, the hook never fires and weak spots pay nothing. Both outcomes are
wrong. Which one happens has not been seen in game.

The tests would not catch it: the stub's `Observe(_, name, callback)` ignores the class and keeps one
callback per function name (`tests/init_test.lua` 26), and `HasFlag` gives the same answer for every flag
(64). As it stands, a second `DamagePipelineFinalized` hook silently replaces the first.

**Change:** observe `ScriptedWeakspotObject`, return early when the target is a puppet, and make the stub
key hooks by class and answer per flag. `TankTurret` also extends `WeakspotObject`
(`cyberpunk/vehicles/tankTurret.script` 71) without an override, so it needs its own decision. Also
unknown: for internal weak spots the script swaps `evt.target` to the owner before queueing the hit
(`weakspot.script` 632-640), so whether the weak spot, the owner or both get the finalized call needs a
trace.

### 3. Paying by time makes shots per second the score, and precision only wins for fast shooters (c)

The 1 s window pays the trigger as one full body shot every second. A headshot pays 1.5, so precision beats
spraying only when headshots land **more often than one every 1.5 s**. The table's headshot row assumes one
every second with no misses. Simulated with the table's own conditions (60 s, a takedown every 4 s, hit
every 5 s):

| Shooting | Peak |
|---|---|
| Automatic, 9 body hits per second | SS 87 |
| All headshots, one every 1 s | SSS after 24 s |
| All headshots, one every 1.5 s | SSS after 57 s |
| All headshots, one every 1.75 s | SS 66 |
| All headshots, one every 2 s | SS 41 |
| All headshots, one every 3 s | S 90 |
| All headshots, 2, 3 or 5 per second | SSS after 24 s, no better than one per second |

The owner's traced fight has 8 hits in 34 s, about one every 4 s. At that pace perfect aim loses to holding
the trigger, with equal takedowns and equal incoming fire. Revolvers and bolt-action rifles sit on the
wrong side of the line.

The rule also flattens what it was not aimed at: fast melee counts as spraying, and several enemies caught
by one grenade pay as one hit.

In six months this meets the open issues for repetition (`cp77stylerank-4n4`) and rarity
(`cp77stylerank-4tr`). Repetition is a second rule against the same spraying, applied to an amount that has
already been flattened by time, so tuning either one moves the other.

**Change, cheapest first:** give rapid hits a lower ceiling than one body shot per second, for example
half, or do not shrink precise hits by time. Then add the headshot-every-2-s row to the table and tune
until it beats automatic fire.

## Fixed check: two facts side by side

| Sentence in the spec | What a reader infers | Verdict |
|---|---|---|
| "8 hits landed, 17 taken" | All 17 cost style, and these are all the events | **Unsupported.** Decomposed below. |
| "The same takedowns ... and the same incoming fire ..., so only the shooting differs" | The ranking shows precision against spraying | **Unsupported.** The rows also differ in rate (1 and 9 per second) and assume no misses. See objection 3. |
| Automatic "SS" beside body shots "SS" | Neither gets to SSS | **Unsupported.** The run stops at 60 s. Over 120 s, automatic fire reaches SSS at 64 s. Hit every 8 s instead of 5, it does so at 46 s. |
| "which the game calls for kills and defeats alike. It can fire twice" | Every knock-out is covered, and double firing is the only risk | **Unsupported.** See the table in objection 1. |
| "`BreachHit`, `WeakspotHit` and `RewardKiller` ... have not been seen in CET. Only `Headshot` has" | Everything else the design relies on has been seen | **Unsupported.** Decomposed below. |
| "costs at most once a second. An attack the game marks as doing no damage ... costs nothing" | A hit that does not hurt V is free | **Unsupported, and the trace disagrees.** See "Other findings". |
| "headshots for ranged and thrown attacks only; the highlighted spots count for melee too" | Melee players can earn the bonus normally | **Unsupported.** It needs a breach that is being tracked (`core/components/cwBreachComponents.script` 102-110). What makes one appear is not in the scripts. |
| "never left D, while a steady automatic weapon would reach SSS in about 4 seconds" | The weapon makes the difference | **Weak.** The first is measured under heavy fire, the second calculated with one hit every 5 s. |

**The 17 hits taken.** By cost: 9 are charged and 8 fall inside the one-second limit. By effect: 12 have a
matching health loss in the trace and 5 have none. Both sum to 17. The simulation also charges 2 heals,
which the spec does not list. The 8 hits landed are 7 ranged and 1 quick melee. One more, on a crowd target
just before combat began, is left out.

**The signals used.**

- Seen in CET: `Headshot`, `DealNoDamage`, and `WasKillingBlow`, which the spec does not use.
- Not seen, listed in the spec: `BreachHit`, `WeakspotHit`, `RewardKiller`.
- Not seen, **not listed**: the weak spot object hook, `IsBoss` returning true, and the bonus for finishing
  a downed enemy.

## Do the numbers reproduce?

Yes, all six rows, before and after. The claim that the 0.5 s window let spraying win also reproduces:
18 s against 24 s. What the table does not show:

- **"Your fight" reaches B in its last half second.** With every second hit a takedown, the simulated meter
  first shows B at 33.6 s of 34 and ends 3 points into it. It spends the fight in D and C.
- **The result depends on which hits were takedowns.** Across all 70 ways to pick 4 takedowns from 8 hits,
  57 peak at B and 13 at C. With 3 takedowns, 23 of 56 reach B.
- **The trace only has whole seconds.** The simulation spreads hits evenly inside each second. Bunching them
  instead gives B 62 rather than B 3, because the one-second limit then absorbs more.

So B is plausible for that fight, but it sits on the boundary and is not a margin.

## Other findings

- **Blocked and deflected attacks still cost style.** The game zeroes their damage without setting
  `DealNoDamage` (`cyberpunk/damage/damageSystem.script` 3143 and 3256). That flag is set earlier, for
  dodges (642-652), evasion, invulnerability and attacks with no damage to begin with. Deflecting bullets
  with a blade would lower the letter. `WasBlocked()` and `WasDeflectedAny()` are on the attack data; check
  them too.
- **The trace already shows hits without damage or flag.** At 17:26:02 five hits on V were finalized with
  `noDamage=false` and no health loss was logged for them. The cause is unknown. Dropping them moves the
  fight from B 3 to B 11.
- **The spec does not say what `DealNoDamage` means for V's own hits.** Hits on friendly, invulnerable or
  already dead targets carry it (`damageSystem.script` 702-763, 2429-2434). They should pay nothing.
- **The move out of `OnHit` looks safe for killing hits.** The current code skips targets that are
  `IsDead()`, which could have dropped every killing hit once scoring runs after the damage. In the trace,
  both fights that ended in the same second as V's last hit still show `dead=false` when that hit is
  finalized. That points the right way but is not proof: the trace does not mark which hits killed.
- **The bonus for finishing a downed enemy may never fire.** Downed enemies get `InvulnerableAfterDefeated`
  (`NPCPuppet.script` 3774), and the `IsDead()` check comes before the bonus. Whether a downed enemy reads
  as dead is unknown. Log both before saying that the bonus stays.
- **Confirmed as written:** headshots are flagged for ranged, direct and thrown attacks only
  (`damageSystem.script` 602-610); a breach hit is never also a headshot (`cwBreachComponents.script`
  89-92); dodged attacks get `DealNoDamage`; NPC hits do reach `ScriptedPuppet.DamagePipelineFinalized`,
  because the `NPCPuppet` override calls `super` (3298).

## One trace that settles most of this

Log, for each finalized hit by V: the class of the target, `Headshot`, `BreachHit`, `WeakspotHit`,
`WasKillingBlow`, `DealNoDamage`, `IsDead` and `IsIncapacitated`. Log each `RewardKiller` call with its
target, killer and kill type. For hits on V, add `WasBlocked()` and `WasDeflectedAny()`. Use sub-second
times. One session with a lethal kill, a non-lethal knock-out, a grapple and a deflected bullet answers the
unknowns in objection 1 and replaces the "half" assumption with a count.
