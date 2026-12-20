# Civilians, Heals and Repetition Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A shotgun blast on a civilian costs once, only heals the player triggers cost style, and repeating one weapon pays less.

**Architecture:** All three are scoring rules in `init.lua`. `hits.lua` gains one fact, the weapon. The temporary `hit_log.lua` records the new hooks so one play session shows whether they reach CET.

**Tech Stack:** Lua on LuaJIT (5.1 semantics), CET 1.39.2. Tests run on LuaJIT through Python's `lupa`.

**Spec:** `docs/superpowers/specs/2026-12-20-civilians-heals-repetition-design.md`

Revised after `docs/superpowers/reviews/2026-12-20-civilians-heals-repetition-plan-redteam.md` and the
final review: the heal hook is observed by its full name, `UseHealCharge;GameObjectItemID` (CET
observes a scripted static only by its full name), and `hit.weapon` is `Hits.unknown` when the weapon
cannot be read, so the log shows `weapon=?`; scoring treats it as no weapon.

## Global Constraints

- Everything is declared `local`: CET shares globals between mods. Never edit `cet-kit/`.
- Civilian cost stays 15 at D to 22.5 at SSS; a heal stays 0.75 of being hit; `fullHitInterval` stays 1 s.
- Repetition: 8 free hits, 5% less per hit after that, 70% at worst. Takedowns, civilian costs and being hit are not affected.
- Entity hashes are 64-bit cdata: key by `tostring(hash)`.
- Say "checked with stubs" for anything not seen in game.
- Before every commit: `uv run --no-project --with lupa==2.9 python tests/run.py` and `luacheck .`
- Commits go straight to `main`, as this repo does. No pushing without asking the owner.

## Review Focus

1. A shotgun blast that kills a civilian and the enemy behind it in one frame: one civilian cost, one hit pay. (Task 1)
2. A healing item used while the effector also fires an automatic heal: one cost, not two. (Task 2)
3. A weapon whose item cannot be read: the entity hash keys it, and drawing it again is not tested (Unknown, in the log). (Task 3)
4. Switching away from a weapon and back: the count starts again, from zero. (Task 3)
5. A weak spot hit on a robot: counts towards that weapon's repetition like any other hit. (Task 3)

---

### Task 1: A blast on a civilian costs once

**Files:** Modify `init.lua`, `tests/init_test.lua`

**Interfaces:** Produces `StylishCombat.sinceCivilianHit` (seconds, starts `math.huge`, advanced in `passTime`).

- [ ] **Step 1: Failing tests.**
  - `a_shotgun_blast_on_a_civilian_costs_once`: `frozen(0)`; 8 hits on `crowd()` in one frame → 35. `game.events.onUpdate(0.5)`, one more → 27.5.
  - `civilian_and_enemy_in_one_blast`: `frozen(0)`; in one frame a civilian hit then a ganger hit → `50 - 15 + 36 = 71`.
- [ ] **Step 2:** Run the suite: both fail (the blast gives 0 → 0 after rank-down floors, not 35).
- [ ] **Step 3:** In `hitNPC`, cost `atRank(civilianCost, rank) * math.min(1, sinceCivilianHit / fullHitInterval)`, then reset the timer.
- [ ] **Step 4:** Suite and `luacheck .` pass.
- [ ] **Step 5:** Commit `fix: a shotgun blast on a civilian costs once` with `cp77stylerank-r28` alone on a body line.

### Task 2: Only heals the player triggers cost style

**Files:** Modify `init.lua`, `tests/init_test.lua`

**Interfaces:**
- Consumes `HitLog.add(source, target, fields)`.
- Produces in the tests: hooks `game.before.ItemActionsHelper.UseHealCharge(executor, itemID)` (static: no `self`), `game.before.UseConsumableEffector.ActionOn(self, owner)` and `.RepeatedAction(self, owner)`.

- [ ] **Step 1: Failing tests.**
  - `a_healing_item_costs`: `frozen(0)`; `UseHealCharge(hero, {})` → 46.25, `meter.shake == 0`.
  - `other_heals_cost_nothing`: `frozen(0)`; `OnHealthUpdateEvent(entity(HERO), { healthDifference = 30 })` → 50; `UseConsumableEffector.ActionOn({}, hero)` → 50.
  - `heals_are_logged`: one of each of the three, `wait(game, 1.1)`; `logged(game, "heal")`, `"autoheal"` and `"health"` have one line each; the `health` line has `healthDifference=30`.
  - Change `drain_and_heals_do_not_shake` to heal through `UseHealCharge`.
- [ ] **Step 2:** Run: they fail (no such hooks; the health event still costs).
- [ ] **Step 3:** In `onInit`: `Observe('ItemActionsHelper', 'UseHealCharge;GameObjectItemID', ...)` (full name; see the revision note) calls `healed()` and logs `heal` against `Game.GetPlayer()`. `Observe('UseConsumableEffector', 'ActionOn' / 'RepeatedAction', ...)` logs `autoheal` only. `OnHealthUpdateEvent` keeps its guards but only logs `health` with `healthDifference`; it no longer calls `healed()`. Comment each with the spec's reason.
- [ ] **Step 4:** Suite and `luacheck .` pass.
- [ ] **Step 5:** Commit `feat: only heals the player triggers cost style` with `cp77stylerank-zi9`.

### Task 3: Repeating one weapon pays less

**Files:** Modify `hits.lua`, `init.lua`, `tests/init_test.lua`

**Interfaces:**
- Produces `hit.weapon` from `Hits.read`: a string key, or nil when the attack has no weapon or it cannot be read. Key: `"item:<hash>:<length>"` from `ItemID.GetTDBID(weapon:GetItemID())`, else `"entity:" .. tostring(entEntity.GetEntityID(weapon).hash)`, each tried under `pcall`.
- Produces `StylishCombat:dealtDamage(factor, precise, weapon)`; state `lastWeapon` (string or nil) and `sameWeaponHits` (number), both cleared by `reset()`. `repetitionModifier` and its use in `baseIncrease()` go.
- Produces in the tests: `attack(by, attackType, flags, weapon)`, where `weapon` is `{ item = n }` (readable item), `{ id = n }` (entity only) or nil; `GetWeapon()` returns nil for nil. A stub `ItemID.GetTDBID` returns its argument; the item answers `{ hash = n, length = 1 }`.

- [ ] **Step 1: Failing tests.** Pay is measured from 0 at D each time (`styleRankPercentage = 0` before each hit, `wait(game, 1)` between), so 36 is full pay.
  - `repeating_a_weapon_pays_less`: 15 hits with `{ item = 1 }` pay 36 ×8, then 34.2, 32.4, 30.6, 28.8, 27, 25.2, 25.2.
  - `another_weapon_starts_again`: 9 hits with item 1 (9th = 34.2), one with item 2 = 36, one with item 1 = 36.
  - `rapid_hits_count_by_time`: item 1, first hit, then 28 hits 0.25 s apart (counts 8 in all), then after `wait(1)` one hit pays 34.2.
  - `an_unreadable_weapon_pays_in_full`: 8 hits item 1; a hit whose `GetWeapon` raises pays 36; the next item 1 hit pays 34.2.
  - `the_entity_keys_a_weapon_without_an_item`: 9 hits with `{ id = 9 }`: 9th pays 34.2.
  - `a_headshot_multiplies_the_reduced_pay`: 9th hit with item 1 is a headshot: 51.3.
  - `takedowns_are_not_reduced`: after 14 hits with item 1, a killing headshot pays `25.2 * 1.5 + 40`.
  - `a_new_fight_starts_the_count_again`: 9 hits, combat ends and starts again, next hit 36.
  - `weapons_are_logged`: the `hit` line has `weapon=item:1:1`.
- [ ] **Step 2:** Run: they fail.
- [ ] **Step 3:** Implement. The modifier, with `share = math.min(1, sinceHit / fullHitInterval)` and `count` the weapon's hits after adding `share`: `math.max(0.7, math.min(1, 1 - 0.05 * (count - 8)))`. It multiplies `lastHitPay`, so the precise top-up for a later pellet of the same blast uses the reduced pay. Constants at the top of `init.lua` beside the balance.
- [ ] **Step 4:** Suite and `luacheck .` pass. Run the scratch simulation against the repo: rows match the spec's table.
- [ ] **Step 5:** Commit `feat: repeating one weapon pays less` with `cp77stylerank-4n4`.

### Task 4: Docs and install

- [ ] Update NEXT.md ("How it behaves", "Try this", "Things you might notice", "Tell me if") and `docs/compatibility-2x.md` (the new hooks, unseen in game).
- [ ] Copy changed `.lua` files into the game's `mods/style-rank` and compare hashes with the repo.
- [ ] Commit docs; hand off.
