# Red-team review: headshots and balance plan

Reviewed 2026-12-20: `../plans/2026-12-20-headshots-and-balance.md`, against its spec, `init.lua`, the
decompiled game scripts and the 2.51 trace. Tasks 1 to 3 and a reduced Task 4 log were also carried out in a
scratch copy of the repo, to see whether the plan's own checks come out as it says.

Verdict: the amounts and the order of checks work. Three things should change before work starts: when the
surprise bonus is read, the test list, and what the log records.

How sure each claim is:

- **Ran**: seen by running the scratch copy, or a query on the trace.
- **Scripts**: read in the decompiled scripts, paths relative to `scripts/`. Not seen in game.
- **Unknown**: neither settles it.

## The three objections

### 1. The surprise bonus is read after the hit has already made the target hostile (b)

The spec says the surprise bonus stays. Plan line 61 scores it "as today", but from
`ObserveAfter('ScriptedPuppet', 'DamagePipelineFinalized')` instead of `OnHit`. The hooked function itself
changes the answer (**Scripts**):

1. `ScriptedPuppet.DamagePipelineFinalized` calls `PuppetDamagePipelineFinalized`
   (`cyberpunk/puppet/scriptedPuppet.script` 4933-4947).
2. That calls `TargetTrackingExtension.OnHit` (`core/components/targetTrackingComponent.script` 623-697).
3. That calls `TryChangingAttitudeToHostile`, which makes a neutral, aggressive target hostile to V
   (`core/ai/actions/aiActionHelper.script` 249-285).
4. Only then does `ObserveAfter` run, and `IsHostile()` says true.

So an ordinary opening shot on a neutral enemy loses its bonus. Step 2 returns early for a killing blow
(line 657), a quickhack hit or a target that is not aggressive, so those keep it.

No check would show this:

- **Ran:** with the surprise, boss and downed lines all deleted from the scratch `init.lua`, no further test
  fails. Neither the existing tests nor the plan's lists cover any of the three, and the stub's `IsHostile`
  always says true.
- **Ran:** in the trace, all 15 direct hits by V on living targets outside the crowd paid exactly 21, so the
  bonus has not been seen in game even today.
- The log in Task 4 does not record `IsHostile`, so the play session would not reveal it either.

**Change:** read `IsHostile()` before the original function runs, for example in an `Observe` on the same
function that keeps the answer for the `ObserveAfter`. Add one test per bonus, including a target whose
`IsHostile` changes between the two hooks. `IsIncapacitated` has the same question of timing (**Unknown**).

### 2. The plan's tests do not come out as it says, and its edits to the existing ones are incomplete (a)

All **Ran**, following the plan's text.

- **One listed edit cannot work.** Line 83 says the opening-hit tests need "fewer hits for a rank".
  `a_rank_from_before_the_fight_fades` (`tests/init_test.lua` 191-197) lands its hits in one frame. Under the
  new rule only the first pays, so the total is 36 whatever the number. With every listed amount changed, the
  result is `61 tests, 1 failed`, and it is this one. It needs 3 hits with a second between them.
- **Task 1, step 3 expects failures that do not happen.** Of the four new tests, three pass against today's
  `init.lua`, because nothing scores a gun hit from the finalized hook yet. Only `hits_are_read_once` fails.
  They prove something only after step 4.
- **Task 4 cannot pass luacheck with the files it lists.** Replacing `io.open` in a test gives
  `setting read-only field 'open' of global 'io'`, four times in the scratch copy. `.luacheckrc` is not among
  the files to change.
- **The 64-bit key rule is not tested.** Lines 20 and 104 require `tostring(hash)`, but the stub's hashes are
  plain Lua values (line 105). With `tostring` removed, all the plan's tests still pass, while a test with a
  real `uint64_t` gets 90 instead of 50: the same enemy pays twice.
- **The log's state leaks between tests.** `loadMod` clears `quest_tracker` and `enemies` from
  `package.loaded`, and the plan does not say to add `hit_log`. Its unwritten lines, its timer and its
  "already reported" flag then carry over, so both log tests depend on the order they run in. Every other
  test also writes a real `hits.log` in the repo (69 lines in one run of the scratch copy). Git ignores it, so nobody would
  notice.

The rest of the arithmetic is right: 86, 31, 45, 46.25, 49.9 then 46.15, 59.35, 36, 72, 62.5, 72.5, 50 and
65. Holding the trigger adds 38.9, inside 36 to 40.

**Change:** correct the opening-hit edit, say which new tests fail at first, use a `uint64_t` in the stub,
clear `hit_log` and stub `io.open` in `loadMod`, and add `.luacheckrc` to Task 4.

### 3. The log cannot settle the questions it exists for, and nothing makes it go away (a, c)

The spec wants one play session to settle its open points, and asks for "the flags and the class of the
target" (spec line 92). Task 4, step 3 lists the fields, and the class is missing. Set against those points:

| Open point in the spec | Can the planned log settle it? |
|---|---|
| `BreachHit`, `WeakspotHit`, `RewardKiller` reach CET | Yes, if they happen |
| Weak spot objects reach CET | Only in part. The handler returns early for a puppet or an owner that is not one, and the plan does not say to log before that. "Never fired" and "fired and was dropped" then look the same |
| The two sources together catch every knock-out | No. A knock-out that both miss writes no line of its own |
| The downed bonus can fire | Yes, through `IsIncapacitated` |
| `IsBoss` is ever true | No, it is not logged |
| How many hits were takedowns | Yes, for those that were caught |

The third is an owner requirement. The hand-over asks "how the letter felt", not how many enemies were
knocked out, so there would be no number to compare the log with.

In six months: the file grows by every hit, with no limit, in every install, since the README has players
copy the whole repo. Its removal goes to the parking lot, although `CLAUDE.md` says that planned work goes in
Beads and that the parking lot is read only when scoping. Going by their titles, none of the 7 open issues covers it (**Ran**,
`bd list`).

**Change:** log before any early return, and add the class, `IsBoss`, `IsHostile` and the attack type of weak
spot hits. Ask the owner to count the knock-outs, or have the mod note when an enemy V hit becomes
incapacitated without having paid. File the removal as an issue that blocks closing the balance work.

## The claims the plan rests on

| Claim | How it was tested | Result |
|---|---|---|
| All 32 hits by V on dead targets carried `DealNoDamage` (line 61) | Counted in the trace | True, but 31 are `Effect` hits, which the next check drops anyway. See the fixed check |
| The bonuses work "as today" from the new hook (line 61) | Followed the hooked function in the scripts; deleted the bonuses in the scratch copy | False for surprise. Objection 1 |
| The listed edits are all that the existing tests need (line 83) | Applied exactly those edits | False. Objection 2 |
| The new tests fail before the change (line 59) | Ran them against today's `init.lua` | False for three of four |
| The spec's table comes from these amounts | Ran the simulation behind it | True, all eight rows, before and after |
| `WasKillingBlow` on a weak spot means "only the part broke" (line 115) | Read `statPoolsManager.script` 187-222 and `weakspot.script` 221-224, 632-640 | Not established. See "Other findings" |

Could not be run, because each needs the game: whether `IsHostile` changes within one hit on a live neutral
enemy, whether CET delivers `RewardKiller` and the weak spot hook, and which object gets the finalized call
for an internal weak spot.

## Fixed check: two facts side by side

| Sentence | What a reader infers | Verdict |
|---|---|---|
| "all 32 hits by V on dead targets carried `DealNoDamage` here, and a killing hit must still pay" (line 61) | Shooting a body never pays, so the `IsDead()` check is safe to drop | **Unsupported by the count.** Decomposed below |
| "Every rule in the spec maps to a task" beside its list (line 156) | Nothing in the spec is left out | **Unsupported.** Missing: the target's class in the log, and any check that the surprise, boss and downed bonuses stay |
| "the two places the red team found wrong. Task 3 has a test for each" (line 157) | Everything the earlier review raised is dealt with | **Unsupported.** Decomposed below |
| "Falls and heals cost 0.75 of 'being hit', self-damage 1.5, as now" (line 19) | They cost what they cost now | **Unsupported.** Only the shares stay. A fall goes from 9 to 3.75 at D, is the same at A (11.25), and goes from 13.5 to 18.75 at SSS. The spec mentions only the cheaper half. Falls also fall under the one-second limit, and heals do not |
| "compare by identity, so use `tostring(hash)`" beside a stub with plain hashes (lines 20, 105) | The tests guard the rule | **Unsupported.** Objection 2 |
| "`Headshot`, `DealNoDamage` and `WasKillingBlow` have been seen in game" beside the four that have not (spec, line 101) | Those seven are all the signals | **Unsupported.** `WasBlocked()` and `WasDeflectedAny()` have not been seen either, and neither list has them |

**The 32 hits on dead targets.** 31 `Effect` and 1 `QuickMelee`, which sum to 32. None is a gunshot. The plan
drops `Effect` hits anyway, so one hit is all the evidence for the rule. The scripts do support it for
puppets: `DeathCheck` (`cyberpunk/damage/damageSystem.script` 747-762) marks every hit on a dead target. They
do not support it for weak spot objects, whose `IsDead()` is about the part, not the owner
(`core/gameplay/weakspot.script` 221-224). An unbroken part on a dead enemy would not be marked, and the plan
scores the owner without asking whether it is dead. In the scratch copy, five such shots at SSS added 75.
Several bosses destroy their own weak spots, so how often this can happen is **unknown**. Checking
`owner:IsDead()` in that handler costs one line.

**What the earlier review found wrong.** Three objections:

- Where takedowns come from: covered by Task 3.
- The class the weak spot hook names: covered by Task 3.
- How rapid fire is paid: settled by the owner in the spec.

Of its other findings, blocked and deflected attacks are covered by Task 1. `TankTurret`, which extends
`WeakspotObject` without its own function and "needs its own decision", appears in neither the spec nor the
plan.

## Other findings

- **A shotgun headshot depends on the order of the pellets.** The first pellet takes the whole second's pay.
  **Ran**, at SSS: first pellet to the head and seven to the body adds 15; first to the body and seven to the
  head adds 10. The same goes for a precise shot right after any other hit. The window is settled, but paying
  a burst at its best hit would keep it. If it stays, the log should be read with this in mind.
- **A glancing hit on armour can count as precise.** A highlighted spot sets both `BreachHit` and
  `WeakspotHit` (`core/components/cwBreachComponents.script` 118-122). When armour stops the hit, the game
  removes `BreachHit` but not `WeakspotHit` (`cyberpunk/damage/statPoolsManager.script` 75-82), so `precise`
  stays true.
- **Killing through an internal weak spot.** For those, the script makes the owner the target of the hit
  (`weakspot.script` 632-635), and `WasKillingBlow` is worked out from the target's health. The flag then
  means that the enemy died. If the weak spot hook gets that call, "without a takedown" leaves the kill to
  `RewardKiller`, which has not been seen in CET.
- **"Copy every `.lua` file"** (line 150) also matches `tests/` and `tools/style-rank-probe/init.lua`. Name
  the files: the ones in the root, and `cet-kit/`.

## Commands

```sh
# hits by V on dead targets, by type
grep DamagePipelineFinalized trace.log | grep "targetV=false byV=true dead=true" \
  | sed -E 's/.*AttackType : ([A-Za-z]+) .*noDamage=([a-z]+).*/\1 \2/' | sort | uniq -c
#   31 Effect true, 1 QuickMelee true

# what each direct hit by V paid
grep " OnHit " trace.log | grep "targetV=false byV=true dead=false crowd=false"
#   14 Ranged and 1 QuickMelee at +21, 1 Effect at 0

# in the scratch copy, after each change
uv run --no-project --with lupa==2.9 python tests/run.py
luacheck .
```
