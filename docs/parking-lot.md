# Parking lot

Ideas that are out of scope for the current work. One bullet per idea: the idea, the date, where it
came from, and a pointer to a detail doc when there is one.

- 2026-12-20: commit a small scoring test (the real `init.lua` on LuaJIT with the CET API stubbed) and
  run it in CI. Came from fixing the landing bug, where a throwaway version reproduced it. Recipe:
  `.claude/memory/run-init-lua-outside-the-game.md`.
- 2026-12-20: report the missing `SwapGameContext` handling to psiberx/cp2077-cet-kit, once it has been
  seen to matter in game. Came from reading the kit while chasing the scanner bug; details in
  `docs/compatibility-2x.md` under the CET kit.
- 2026-12-20: keep the script that builds a tracing copy of `init.lua` in `tools/`. Came from the bug
  where the bar looked empty; a throwaway version found it. What it logged:
  `.claude/memory/trace-in-game-before-fixing.md`.
