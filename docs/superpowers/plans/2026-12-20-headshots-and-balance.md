# Headshots and Balance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pay precise hits and takedowns extra, stop rapid fire and enemy bursts from dominating, and retune the meter for 2.x.

**Architecture:** Scoring moves from `OnHit` to `DamagePipelineFinalized`, where the game's flags are set. A new `hits.lua` turns a game event into a plain table, so `init.lua` scores facts and never touches flags. A temporary `hit_log.lua` writes those facts to a file for the first play session.

**Tech Stack:** Lua on LuaJIT (5.1 semantics), CET 1.39.2. Tests run on LuaJIT through Python's `lupa`.

**Spec:** `docs/superpowers/specs/2026-12-20-headshots-and-balance-design.md`

Revised after `docs/superpowers/reviews/2026-12-20-headshots-and-balance-plan-redteam.md`.

## Global Constraints

- Everything is declared `local`: CET shares globals between mods. Never edit `cet-kit/`.
- The look, the titles, the messages, and when the meter shows, hides and ends do not change.
- Amounts run in a straight line from D (rank 0) to SSS (rank 6): hit 36 to 10, takedown 40 to 15, being hit 5 to 25, drain 1 to 12 per second. Hitting a civilian keeps its current cost, 15 to 22.5.
- Precise hits pay 1.5 times, once. A hit pays in full 1 s after the last one. Being hit costs at most once per second.
- Falls and heals cost 0.75 of "being hit", self-damage 1.5: the same shares as now, so cheaper at low ranks and dearer at high ones. Falls and self-damage count towards the once-a-second limit, heals do not.
- Entity hashes are 64-bit cdata: as table keys they compare by identity, so use `tostring(hash)`.
- Say "checked with stubs" for anything not seen in game.
- Run before every commit: `uv run --no-project --with lupa==2.9 python tests/run.py` and `luacheck .`
- Commits go straight to `main`, as this repo does. No pushing without asking the owner.

## Review Focus

1. A shotgun blast (8 pellets in one frame, the last one kills): pays one hit and one takedown. (Task 3)
2. An enemy knocked out, then finished: one takedown. (Task 3)
3. A kill by bleeding or quickhack (`Effect`): a takedown, but no hit pay. (Task 3)
4. V dies, so the game credits V's killer: nothing is paid and nothing raises. (Task 3)
5. The log cannot be written: scoring carries on, with one line in the console. (Task 4)
6. An opening shot turns a neutral enemy hostile before the hit is scored: it still earns the surprise bonus. (Task 1)

---

### Task 1: Score finalized hits

Same amounts as today. Only the place where hits are read changes.

**Files:**
- Create: `hits.lua`
- Modify: `init.lua`, `tests/init_test.lua`

**Interfaces:**
- Produces `Hits.read(target, event)` from `require("hits")`. Returns nil when `target`, `event`, its `attackData` or the instigator is nil, or when V is neither target nor instigator. Otherwise:
  `{ type, effect, byV, onV, noDamage, stopped, precise, headshot, breach, weakspot, killingBlow }`. All but `type` are booleans. `effect` is attack type `Effect`; `stopped` is `WasBlocked() or WasDeflectedAny()`; `precise` is any of `headshot`, `breach`, `weakspot`.
- Produces in the tests:
  - `game.before[class][name]` for `Observe` and `game.after[class][name]` for `ObserveAfter`. Either raises if the same pair is hooked twice. Update the existing tests to them.
  - `attack(by, attackType, flags)`: `flags` is a list of flag names. `HasFlag` answers per flag, through a stubbed `hitFlag` whose values are the names. `WasBlocked()` and `WasDeflectedAny()` answer from `WasBlocked` and `WasDeflected`.
  - `land(game, target, attackData)`: fires the before hook of `ScriptedPuppet.DamagePipelineFinalized`, then `target.duringHit()` if the target has one, then the after hook.
  - `entity` hashes are real `uint64_t` values (`ffi.new("uint64_t", n)`), a new one for every read, as CET gives.

- [ ] **Step 1: Change the stubs and existing tests** to the interface above, with every hit going through `land`. Replace `attack(..., true)` by `attack(..., { "DealNoDamage" })`.

- [ ] **Step 2: Add failing tests.**
  - `hits_are_read_once`: `game.before.PlayerPuppet.OnHit == nil`.
  - `harmless_attacks_cost_nothing`: for each of `DealNoDamage`, `WasBlocked`, `WasDeflected`, a hit by a ganger on V leaves 50 at 50 and `meter.shake == 0`.
  - `harmless_hits_pay_nothing`: V hits a ganger with `DealNoDamage`: 50 stays 50.
  - `friends_fighting_do_not_score`: a ganger hits another ganger: 50 stays 50.
  - `surprise_boss_and_downed_pay_extra`: at rank 0 a plain hit adds 21, a neutral target 23.1, a boss 31.5, a downed enemy 25.2.
  - `surprise_is_read_before_the_hit_lands`: a neutral target that turns hostile in `duringHit` still adds 23.1. The same for a target that becomes downed in `duringHit`: 21, not 25.2.

- [ ] **Step 3: Run the tests.** Expected: `hits_are_read_once`, both bonus tests and the existing tests that land a hit fail. The other three new tests pass already, because nothing scores a gun hit here yet; they count from step 4 on.

- [ ] **Step 4: Implement.** `hits.lua` as above. In `init.lua`, drop the `OnHit` observer. An `Observe` on `ScriptedPuppet.DamagePipelineFinalized` works out the factor from `IsHostile`, `IsBoss` and `IsIncapacitated` before the game reacts to the hit, since the function itself turns a neutral target hostile. Then let one `ObserveAfter('ScriptedPuppet', 'DamagePipelineFinalized', ...)` score everything, in this order: nil result or `noDamage`: stop; `effect`: stop; on V and `stopped`: stop; on V by V with `PressureWave`: fall; on V: being hit, 1.5 times if by V; otherwise vendor or crowd: `hitNPC()`; otherwise `dealtDamage(factor)` with the factor kept from before. The `IsDead()` check goes, so that a killing hit cannot be mistaken for a hit on a body: the scripts mark every hit on a dead puppet `DealNoDamage` (`DeathCheck`, `damageSystem.script` 747-762).

- [ ] **Step 5: Run the tests and luacheck.** Expected: 0 failed, 0 warnings.

- [ ] **Step 6: Commit** `refactor: score hits once the game has worked them out`.

### Task 2: New amounts, rapid fire and precision

**Files:**
- Modify: `init.lua`, `tests/init_test.lua`

**Interfaces:**
- Consumes: `Hits.read` fields `precise`, `stopped`; test helpers `land`, `attack`, `wait`.
- Produces in `init.lua`: `local function atRank(range, rank)`, linear over `{ atD, atSSS }`; methods `StylishCombat:dealtDamage(factor, precise)`, `StylishCombat:tookDamage(factor)`, `StylishCombat:earn(amount)`. `earn` raises style and restarts the 5-second wait that forgets style from outside a fight.

- [ ] **Step 1: Write the failing tests.** Each uses `fight(rank, 50)` unless it says otherwise.
  - `amounts_at_both_ends`: a hit adds 36 at rank 0 and 10 at rank 6; being hit takes 5 and 25; 0.1 s of drain takes 0.1 and 1.2.
  - `precise_hits_pay_half_again`: at rank 6, `Headshot`, `BreachHit`, `WeakspotHit` alone, and `Headshot` with `WeakspotHit`, each add 15.
  - `rapid_hits_pay_by_time`: rank 6, paused so that nothing drains. Hit, `onUpdate(0.25)`, hit: 10, then 2.5 more. After `onUpdate(1)`, a hit adds 10.
  - `one_precise_pellet_makes_the_blast_precise`: rank 6, eight hits in one frame add 15 when one of them is a headshot, whether it is the first, the last or every one of them, and 10 when none is.
  - `holding_the_trigger_is_worth_one_hit_a_second`: rank 6 at 20, paused, 9 hits a second for 3 s add between 36 and 40.
  - `a_burst_costs_one_hit`: five hits on V in one frame at rank 0 take 5 in total; after 1 s of `onUpdate`, the next one takes 5 again.
  - `civilians_still_cost_the_same`: a crowd target takes 15 at rank 0 and 22.5 at rank 6, and does not slow down the next paid hit.
  - Update the amounts in the existing tests: `dealing_damage_tears` 86, `rank_up_slams` 31, `being_hit_shakes` 45, `fall_damage_shakes` 46.25, `drain_and_heals_do_not_shake` 49.9 then 46.15, `stealth_leaves_the_meter_alone` 59.35, `surprise_boss_and_downed_pay_extra` 36, 39.6, 54 and 43.2, `surprise_is_read_before_the_hit_lands` 39.6 and 36, and the opening-hit tests (36; two hits 72). `a_rank_from_before_the_fight_fades` needs three hits with `wait(game, 1)` between them, as hits in one frame now pay as one.

- [ ] **Step 2: Run them.** Expected: FAIL on the old amounts.

- [ ] **Step 3: Implement.**
  - The ranges, `preciseFactor`, `fullHitInterval = 1` and `hurtInterval = 1` sit together at the top of `init.lua` and replace the `base*` values. `baseIncrease`, `baseDecrease` and `baseTickReduction` use `atRank`. `repetitionModifier` stays, unused, for its own issue.
  - `onUpdate` adds `delta` to `sinceHit`, `sinceHurt` and `sinceEarned`, whether or not a fight runs. All three start at `math.huge`.
  - `dealtDamage` multiplies by `math.min(1, sinceHit / fullHitInterval)`, then sets `sinceHit = 0`. The tear effect plays on every hit, as now.
  - The first precise hit in the same frame as a paid one (`sinceHit == 0`) that was not precise adds the missing half of that payment. Remember that payment and whether it was precise.
  - `tookDamage` returns at once when `sinceHurt < hurtInterval`, shake included.

- [ ] **Step 4: Run the tests and luacheck.** Expected: 0 failed, 0 warnings.

- [ ] **Step 5: Commit** `feat: pay for precision and retune the meter for 2.x`, with `cp77stylerank-edl` alone on a line in the body.

### Task 3: Takedowns and weak spots

**Files:**
- Modify: `init.lua`, `tests/init_test.lua`

**Interfaces:**
- Consumes: `Hits.read` field `killingBlow`; `StylishCombat:earn(amount)`; `atRank`.
- Produces: `StylishCombat:tookDown(target)`. Pays the takedown amount unless the target is V, a vendor or crowd, or is already in `self.downed`, keyed by `tostring(entEntity.GetEntityID(target).hash)`. `reset()` empties `self.downed`.
- Test stub: `entity(kind, id)`, where the same kind and id give equal hashes; `IsPuppet()` is true, and false for a weak spot object, which has `GetOwner()` and none of the `ScriptedPuppet` methods.

- [ ] **Step 1: Write the failing tests.** Rank 0 at 10, paused, unless it says otherwise.
  - `a_kill_pays_a_takedown`: a hit with `WasKillingBlow` gives 10 + 36 + 40 = 86.
  - `a_shotgun_kill_pays_once`: seven plain hits and one with `WasKillingBlow` in one frame: 86.
  - `bleeding_out_counts`: an `Effect` hit with `WasKillingBlow`: 50. An `Effect` hit without it: 10.
  - `a_grapple_counts`: `ScriptedPuppet.RewardKiller(target, V, 1, true)`: 50.
  - `one_takedown_per_enemy` (the hashes are new `uint64_t` values each time, so this also guards `tostring`): killing blow, then `RewardKiller`, then another killing blow from `Effect`, same id: 86. A second enemy with another id then adds 40, starting from a fresh 10.
  - `a_new_fight_forgets_who_was_down`: after `OnCombatStateChanged` 2 and 1, the same id pays again.
  - `nobody_else_is_paid`: `RewardKiller` with a ganger as killer, with nil as killer, with V as target, and with a crowd or vendor target killed by V: 10 each time.
  - `a_weak_spot_object_is_precise`: `ScriptedWeakspotObject.DamagePipelineFinalized` on a part owned by a ganger, rank 6 at 50: adds 15. With `WasKillingBlow` it still adds 15, since only the part broke.
  - `an_ordinary_hit_is_not_a_weak_spot`: the weak spot hook fired with a puppet as target changes nothing.
  - `a_weak_spot_without_a_living_owner`: owner nil, an owner that is dead, or one that is not a puppet: changes nothing and does not raise.

- [ ] **Step 2: Run them.** Expected: FAIL, `RewardKiller` and the weak spot class are not hooked.

- [ ] **Step 3: Implement.** In the finalized handler, after the nil check and before `noDamage` and `effect` stop it: V's `killingBlow` on someone else calls `tookDown`. Score the hit first when both apply, so that the hit is paid at the rank it was made. Observe `ScriptedPuppet.RewardKiller` and `ScriptedWeakspotObject.DamagePipelineFinalized`. The latter returns when `self:IsPuppet()` or the owner is nil, dead or not a puppet, then scores the owner through the same path as any other hit, as precise and without a takedown.

- [ ] **Step 4: Run the tests and luacheck.** Expected: 0 failed, 0 warnings.

- [ ] **Step 5: Commit** `feat: pay for kills, knock-outs and weak spots`.

### Task 4: Log, install and hand over

**Files:**
- Create: `hit_log.lua`
- Modify: `init.lua`, `tests/init_test.lua`, `.luacheckrc` (let `tests/` set `io.open`), `README.md`, `docs/compatibility-2x.md`, `NEXT.md`

**Interfaces:**
- Produces, from `require("hit_log")`: `HitLog.add(source, target, fields)`, `HitLog.update(delta)`.

- [ ] **Step 1: Write the failing tests.** `loadMod` clears `hits` and `hit_log` from `package.loaded` and stubs `io.open` with one that collects lines, so no test writes a real file.
  - `hits_are_logged`: a headshot by V on a ganger, then 1 s of `onUpdate`: the file holds one line with the source `hit`, `headshot=true`, `killingBlow=false` and the meter before and after.
  - `dropped_hits_are_logged_too`: a `DealNoDamage` hit, and a weak spot call whose owner is nil, each leave a line.
  - `an_unpaid_knock_out_is_visible`: `NPCPuppet.OnIncapacitated` on an enemy that never paid leaves a `down` line with `paid=false`; after a killing blow it says `paid=true`.
  - `a_broken_log_does_not_stop_scoring`: `io.open` returns nil: the hit still pays and `#game.printed == 1` after three hits and 3 s.

- [ ] **Step 2: Run them.** Expected: FAIL, module `hit_log` not found.

- [ ] **Step 3: Implement.** Lines are kept in memory and written to `hits.log` in the mod folder once a second. The file starts empty each time the mod loads, so it cannot grow for ever. Log before any early return. Each line has the seconds since the mod loaded to three decimals, the source (`hit`, `weakspot`, `reward`, `down`), the target's id and class (`GetClassName().value`), every field of the hit, `IsDead`, `IsIncapacitated`, `IsHostile`, `IsBoss`, crowd and vendor, and rank and percentage before and after. Read the target through `pcall`; a target that lacks a method logs `?`. `reward` adds the kill type and whether V was the killer. `down` comes from an `Observe` on `NPCPuppet.OnIncapacitated` and says whether that enemy has paid. The header says the file is temporary and names the spec.

- [ ] **Step 4: Run all four checks** from `CLAUDE.md`. Expected: all pass.

- [ ] **Step 5: Docs.** README: the status line and the To Do entry for headshots. `compatibility-2x.md`: where hits are scored, which signals are read from the scripts only, and the tuning section. Remaining doubts to write down there: `TankTurret` weak spots are not counted, and a highlighted spot stopped by armour may still count as precise.

- [ ] **Step 6: Commit** `chore: log hits for the first session with the new balance`.

- [ ] **Step 7: Install.** Copy `hits.lua`, `hit_log.lua`, then `init.lua` to the mod folder named in `docs/superpowers/plans/2026-12-20-meter-look.md`, and compare every root `.lua` file there with the repo.

- [ ] **Step 8: Hand over.** Beads: close cp77stylerank-edl; keep 9q7 and 3xq open until the owner has played. File an issue to remove `hit_log.lua` once the spec's open points are settled, blocking 3xq. Then update `NEXT.md` and commit it alone, subject starting `handoff:`. "Try this": a headshot, a highlighted spot, a kill, a non-lethal knock-out, a grapple and a deflected bullet, then say how many enemies were knocked out rather than killed, and how the letter felt.
