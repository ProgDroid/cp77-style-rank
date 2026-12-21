# Style Rank

A Cyber Engine Tweaks mod for Cyberpunk 2077. Lua on LuaJIT (5.1 semantics),
loaded by CET at runtime. `tests/` runs the real `init.lua` and `meter.lua` on
LuaJIT with the CET API stubbed (background in
`.claude/memory/run-init-lua-outside-the-game.md`): add a failing test first for any
change to scoring or drawing. Only the game proves what the game sends.

## Before pushing

```sh
uv run --no-project --with lupa==2.9 python tests/run.py
luacheck .
shellcheck scripts/update-deps.sh
./scripts/update-deps.sh --check
```

All four run in CI.

## Decision records

Designs and decisions go in `docs/superpowers/specs/`, one dated file each. Open
ideas go in `docs/parking-lot.md`; work that is actually planned goes in `bd`.

## cet-kit/ is vendored — never edit it by hand

Those files are copied from psiberx/cp2077-cet-kit, pinned by commit and
SHA-256 in `deps.lock`. `scripts/update-deps.sh --check` fails if they drift,
and CI runs it.

This rule exists because it was broken once: a local patch to `GameUI.lua` sat
unreviewed for years and contained a nil dereference. A fix belongs upstream,
then re-pin with `--upgrade`. Do not patch in place, even for one line.

## CET runtime constraints

- **Globals are shared across every installed CET mod.** Declare everything
  `local`. A bare assignment leaks into other people's mods.
- **`GetMod()` only resolves during `onInit` or later**, and returns nil if the
  dependency is absent. The mod needs no other mod today. If that changes, guard the
  result rather than indexing it, and gate the per-frame handlers on it.
- **Observing `PlayerPuppet.OnHit` also catches NPCs**, because CET resolves it
  to the inherited `ScriptedPuppet::OnHit`. The scoring depends on this — `self`
  is not always the player.
- **`OnHit` fires before damage is worked out.** Headshot, critical and kill
  flags are not set yet. Read them with
  `ObserveAfter("ScriptedPuppet", "DamagePipelineFinalized", ...)`.
- **Observe the class that declares the function.** A class that only inherits it
  resolves to the parent, so `WeakspotObject` would catch every hit on anyone;
  `ScriptedWeakspotObject` is the one to name. Check in the decompiled scripts.
- **A hooked function can change what you read in `ObserveAfter`.** The game's own
  `DamagePipelineFinalized` turns a neutral target hostile, so read the target's state
  in an `Observe` on the same function.
- **A scripted static function is observed by its full name**, or the hook never fires and only
  CET's `scripting.log` says so (`Function ... does not exist`): the name, `;`, then the
  parameter types with `weak<>`/`ref<>` dropped.
  `UseHealCharge(executor : weak<GameObject>, itemID : ItemID)` is
  `UseHealCharge;GameObjectItemID`. Instance methods take the short name.
- **A silent hook with the right name means the game took another route.** The heal button runs
  `UseHealCharge` for an inhaler and `UseItem` for Blood Pump. List the callers with
  `tools/redscript_callers.py`, which reads the installed game.
- **`onUpdate`'s delta does not slow down with the game.** Sandevistan stretched a 3 second
  animation to 8.4, so end a wait on a game event and keep a time limit only as a fallback.
- **Entity hashes are 64-bit cdata:** as table keys each read is a new key. Key by
  `tostring(hash)`.
- **`IsCrowd()` does not mean civilian.** Cops on patrol are part of the crowd too.
  Shooting them costs style on purpose (the owner's decision, 2026-12-20).
- **Script fields lose their `m_` prefix in CET:** `m_questTrackerContainer` in the
  decompiled scripts is `questTrackerContainer` in Lua.
- **Look game APIs up in the decompiled scripts**
  (`CDPR-Modding-Documentation/Cyberpunk-Scripts`), not only in the native RTTI
  headers, which leave out everything the scripts declare.

## Compatibility status

The mod first ran on game patch 2.51 on 2026-12-20: a few short sessions, no errors.
Bosses, ricochets and balance are unchecked there, so **do not describe it as fully
working on 2.x**. Findings and open questions are in `docs/compatibility-2x.md`.

## Pushing workflow files

Changes under `.github/workflows/` need the GitHub `workflow` token scope.
Cloud sessions do not have it — both `git push` and the GitHub MCP tools fail
with "Insufficient scope". Leave those edits to a local checkout.


<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:6cd5cc61 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for all DURABLE task tracking: file the issue before writing the code. TodoWrite is a different layer and is NOT banned here; see "Task tracking vs. execution structure" below.
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd` for WORK STATE only. Memory is files, not `bd remember`; see "Task tracking vs. execution structure" below.

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/SYNC_CONCEPTS.md for details and anti-patterns.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.
<!-- END BEADS INTEGRATION -->

## Task tracking vs. execution structure

<!-- This section sits deliberately OUTSIDE the managed Beads block: `bd setup claude`
     rewrites the lines between the BEGIN/END markers wholesale. -->

The generated Beads block bans `TodoWrite`. **That ban is overridden here**, which the block
itself sanctions: *"Explicit user or orchestrator instructions override this Beads block."*

| | Owns | Lifetime |
|---|---|---|
| **bd** | what work exists, dependencies, what is ready next | across sessions |
| **TodoWrite / TaskCreate** | how a procedure gets followed — the checklist a skill hands you | within the turn |

Banning `TodoWrite` does not move that state into bd; it deletes it, and with it the
enforcement mechanism of every skill that hands you a checklist (systematic debugging,
test-driven development, verification before completion). **File the issue before writing
the code**, then use `TodoWrite` for the procedure.

**bd owns work state only; memory stays in files**, never `bd remember`.

### After any `bd setup claude` or beads upgrade

The managed block is regenerated and the ban comes back. Check it:

```sh
sh .beads/check-block.sh     # 0 = ok, 1 = the override was clobbered, 2 = UNKNOWN
```

It is a script rather than a grep line in this file on purpose: a probe written inside the
file it probes matches its own documentation (see the script's header).

## Working rules

- **Parking lot.** An idea that is out of scope for the current work goes to
  `docs/parking-lot.md` (dated, with where it came from); that includes anything a spec or plan
  would call "deferred" or "later" — the spec or plan may point at the entry but must not be the
  only place it lives. Read `docs/parking-lot.md` when scoping or brainstorming the next piece of
  work, not at session start. Notes about ANOTHER project don't go here: use
  `sb add --project <x> "…"` once the `sb` CLI provides it; until then put them in that project's
  parking lot if reachable, else tell the user.

## Session routine

- **Handoff.** This repo follows the `handoff` skill (`NEXT.md` plus `handoff:` commits); read it for the rules.
- Session start: ask the `.claude/handoff.json` question (default: "How did the last change go?") and log the dated answer in `NEXT.md`'s feedback log.
- Then show what changed since the newest commit whose subject starts `handoff:`.
- Session end: update `NEXT.md` and commit it on its own, with a subject starting `handoff:`.
- A squash merge to the default branch also gets a subject starting `handoff:`.
