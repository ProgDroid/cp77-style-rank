---
name: trace-in-game-before-fixing
description: For a bug seen only in game, hand the owner a tracing copy of init.lua instead of guessing; on 2026-12-20 it cleared the suspected change and found a colour problem
metadata:
  type: project
---

On 2026-12-20 the meter "stopped going up" right after a scoring change. The
change looked guilty. A tracing copy showed the number rising by 21 per hit: the
fill was almost the same colour as its background.

**Why:** the stubbed run in [[run-init-lua-outside-the-game]] checks the number, not
what is drawn, and the owner sees only what is drawn. One traced run split the two,
and confirmed fall damage and the scanner at the same time.

**How to apply:** generate the copy from the real `init.lua` with a script, never by
hand, so it plays the same.

- Replace `Observe(` / `ObserveAfter(` with wrappers that log the hook, its key
  fields, and the meter before -> after. Read each field through `pcall`.
- Log every `GameUI.Observe` state with active, shown and paused.
- Append to `trace.log` with `io.open(..., "a")`, closing it after each line. CET's
  own logs lag behind, so an empty one proves nothing.
- Run the stubbed cases against the copy before handing it over.
- Give the owner one copy command and short numbered steps, and have them restart the
  game. Check the process start time: after a mod reload without a restart, the bar
  once failed to return from the scanner, cause unknown.
- Afterwards put the normal `init.lua` back.
