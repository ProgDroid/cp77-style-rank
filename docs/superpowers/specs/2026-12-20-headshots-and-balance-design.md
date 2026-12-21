# Headshots and balance

Status: approved by the owner, 2026-12-20.
Issues: cp77stylerank-9q7 (headshots), cp77stylerank-3xq (retune), cp77stylerank-edl (rate of fire).

## Why

The letter should show how well V is fighting, as in Devil May Cry. Today it does not: two
traced fights on 2.51 never left D, while an automatic weapon would reach SSS in about 7 seconds
with one reload (calculated, not seen in game).

Asked for by the owner:

- Headshots pay extra, and so do other spots the player has to aim for.
- A scrappy fight should land around B. Taking some fire is unavoidable and should be forgiven.
- Where kills count, knocking an enemy out counts as well.
- Precision should beat spraying when everything else is equal.

Not in scope: repetition, ricochets, enemy rarity, automatic heals. Each has its own issue.

## Approaches

1. **Keep paying per hit, with rules for bursts, precision and takedowns. Chosen by the owner.**
   Small, and every signal it needs is in the game's scripts.
2. **Only change the numbers.** Cannot work: any value that suits careful shooting makes
   automatic fire absurd, because every bullet pays in full.
3. **Pay by the share of an enemy's health taken.** Treats all weapons alike, but a headshot that
   kills pays the same as any other kill, and it needs damage values nobody has checked in CET.

## Rules

Amounts run in a straight line from D to SSS.

| | D | SSS | Before |
|---|---|---|---|
| A hit on an enemy | +36 | +10 | +21 to +15 |
| An enemy killed or knocked out | +40 | +15 | nothing |
| Being hit | -5 | -25 | -12 to -18 |
| Drain per second | -1 | -12 | -3 to -13 |

- **Precise hits pay 1.5 times.** That is a headshot (`hitFlag.Headshot`), a vulnerable spot the
  game highlights (`BreachHit`), or a weak spot (`WeakspotHit`). They do not add up. The game flags
  headshots for ranged and thrown attacks only; the highlighted spots count for melee too.
- **Rapid hits are paid by time.** A hit less than 1 s after the last one pays in proportion to the
  gap, so holding the trigger earns about what one body shot a second does. This covers automatic
  fire and shotgun pellets without looking at the weapon. 0.5 s let spraying win; 2 s was turned
  down by the owner as too long, since magazines already limit spraying.
- **Being hit costs at most once a second.** An attack that was dodged, blocked or deflected, or that
  the game marks as doing no damage, costs nothing. The game does not mark blocked and deflected
  ones, so check `WasBlocked()` and `WasDeflectedAny()` as well.
- **Takedowns** count however they happen, quickhacks and bleeding included, once per enemy per
  fight, and are not reduced by rapid fire. Civilians, vendors and patrol cops pay nothing.
- A hit by V that the game marks as doing no damage pays nothing.
- The bonuses for surprise, bosses and finishing a downed enemy stay. So does the cost of hitting
  civilians. Falls, heals and self-damage keep their share of the "being hit" amount, so they get
  cheaper at low ranks.

**Changed on 2026-12-21:** being hit costs up to 35 at SSS instead of 25. In the second logged session V
took 71 damaging hits in 58 seconds, died, and still peaked at S 86%. The owner found S roughly earned but
the scoring a bit generous. Replaying that fight (`tools/balance-sim/replay.py`):

| Change | That fight peaks at | The 34-second traced fight | A headshot every 2 s |
|---|---|---|---|
| None | S 86% | B 22% | SS 24% |
| Being hit 5 to 35 (chosen) | S 59% | B 15% | SS 8% |
| Being hit 5 to 45 | S 50% | B 10% | S 73% |
| Drain 1 to 16 | S 62% | B 13% | S 68% |
| Hits and takedowns pay 10% less | S 57% | B 5% | S 95% |

It is the only one of these that leaves a fight without being hit alone. Heals, falls and self-damage are
shares of the same amount, so they cost more at high ranks too.

## What it should do

Simulated. "Your fight" is the 34-second traced one: 8 hits landed, 17 taken, of which 12 cost health.
The others last 60 seconds, with a takedown every 4 s and a hit taken every 5 s, unless stated.
Automatic fire is 9 hits a second for 3.3 s, then 2 s to reload; those figures are assumed.

| Fight | Peak before | Peak after |
|---|---|---|
| Your fight, half the hits taking someone down | D | B, 23% |
| Your fight, no takedowns | D | C, 44% |
| Headshot every second | SS, 2% | SSS after 21 s |
| Headshot every 2 s | B, 16% | SS, 72% |
| Headshot every 3 s | C, 5% | SS, 28% |
| Body shot every second | SS, 2% | SSS after 41 s |
| Automatic fire | SSS after 7 s | SS, 75% |
| A precise takedown every 3 s, never hit | C, 75% | SSS after 51 s |

So precision wins down to about one headshot every 2 seconds. Slower than that, it needs the
takedowns that a slow, heavy weapon brings.

## How

- Hits are scored in `DamagePipelineFinalized` instead of `OnHit`, for both sides: the precision and
  no-damage flags are not set before that.
- Takedowns come from two places, and the mod remembers each enemy so that it pays once.
  `hitFlag.WasKillingBlow` on the finalized hit has been seen in CET and credits the right attacker;
  read it before `Effect` hits are dropped, so that quickhacks and bleeding count.
  `ScriptedPuppet.RewardKiller(killer, killType, ...)` is for takedowns without a damaging hit, such
  as grapples. The scripts do not show that it fires for every knock-out.
- Weak spots on machines and bosses can be separate objects. Observe `ScriptedWeakspotObject`, which
  declares the function, not its parent `WeakspotObject`: that would resolve to the inherited one and
  could count every body shot as precise. Return early when the target is a puppet.
- The test stub keeps one hook per function name and gives one answer for every flag. It must tell
  classes and flags apart first, or it would hide both mistakes above.
- The first version writes a log of each hit and takedown, with the flags and the class of the
  target. It is removed once the open points below are settled.
- The amounts sit together at the top of `init.lua`, so that tuning is one edit.

## Finishers, added 2026-12-21

**Why:** the owner asked for a bonus. A finisher paid the takedown only (32 at B), less than half of a
headshot kill (73), and the letter drained 14 points during the 3 seconds of animation.

**What the game does:** `FinisherAttackEvents.ApplyFinisher` (`finisher.script`) queues a fake hit with
`DealNoDamage` and `FinisherTriggered`, plays the animation and marks the enemy for death. The mod
skipped that hit, because it does no damage.

**Rule:** that hit pays like an aimed hit, once per enemy, in full however soon after the last hit, and
leaves the rapid-hit and repetition counts alone. The takedown pays when the enemy dies, as before. So a
finisher is worth a headshot kill: 94 at D, 73 at B, 30 at SSS.

**Nothing lowers the letter during the animation** (the owner's request, after playing the first version:
the drain ate the bonus). That covers the drain and being hit, since V is locked in place and cannot
dodge; three of six animations in the log had a hit that cost 15 to 20. It lasts from the hit with the
flag until that enemy goes down, 3.0 to 3.1 seconds in all six, and at most 20 if the game never says so.
The limit was 5 at first, but Sandevistan slows the animation too: one took 8.4 seconds, and the letter
drained for the last 3.4 of them.

**Seen in the log of 2026-12-21, eight finishers:**

- Quick finishers carry the flag too (attack type `StrongMelee`) and kill in the same frame. One of the
  two was credited to nobody and paid no takedown, so starting a finisher now counts as wearing the
  enemy down.
- One began 0.06 seconds after the blow that knocked the enemy out. The first version paid nothing extra
  for that; now it pays the aimed hit, and the takedown is not paid again.

## Not known until it is played

The log should settle these in one session with a kill, a non-lethal knock-out, a grapple and a
highlighted spot:

- Whether `BreachHit`, `WeakspotHit`, `RewardKiller` and the weak spot objects reach CET. They are read
  from the scripts; `Headshot`, `DealNoDamage` and `WasKillingBlow` have been seen in game.
- Whether the killing blow flag and `RewardKiller` together catch every knock-out.
- Whether the bonus for hitting a downed enemy can fire at all. `IsBoss` has not been seen true either.
- How many hits were takedowns in a real fight; "half" is an assumption.

Expect a round of tuning after that session. Repetition (cp77stylerank-4n4) will press on the same
spraying as the rapid-hit rule, so tune the two together.

Review: `../reviews/2026-12-20-headshots-and-balance-design-redteam.md`.
