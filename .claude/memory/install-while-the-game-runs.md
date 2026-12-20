---
name: install-while-the-game-runs
description: the owner is happy to have mod files replaced while Cyberpunk is running and reloads the mods in game; do not make them close it first
metadata:
  type: feedback
---

Copy changed files straight into the installed mod folder, even with the game running,
then say what to try. The owner reloads the mods from the Cyber Engine Tweaks window.

**Why:** on 2026-12-20 I held an install back until the game was closed, as an old plan
said to. The owner answered "replace it, I'll reload the mods within the game", and had
tested it in game by their next message.

**How to apply:**

- The folder is named in `docs/superpowers/plans/2026-12-20-meter-look.md`, Task 4. Copy
  every changed `.lua` file, new ones first, and compare them with the repo afterwards.
- Tell them to reload outside a fight: the mod only learns of a fight when it starts.
- A restart is still needed when a reload could be the cause of what is being chased; see
  [[trace-in-game-before-fixing]].
