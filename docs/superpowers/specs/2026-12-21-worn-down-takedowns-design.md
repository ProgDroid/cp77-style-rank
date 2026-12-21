# Takedowns of enemies V wore down

Decided by the owner on 2026-12-21 (cp77stylerank-8iw).

## The rule

An enemy that goes down within 10 seconds of V last damaging it pays the takedown bonus, whoever or
whatever finished it. The rest is as in `2026-12-20-headshots-and-balance-design.md`: once per enemy per
fight, and never for civilians.

- Damage over time from V (bleeding, burning, quickhacks) counts as damaging it, so the 10 seconds run
  from the last tick. Hits that did no damage do not count.
- A new fight forgets who was worn down.

## Why 10 seconds

The first `hits.log` (2026-12-20) had one such enemy: V's last hit at 290.157 s, down at 299.663 s, so
9.5 seconds. That is one case, and it only just fits. If a later log shows `down` lines with `paid=false`
for hostile enemies V hit a little earlier, make `wornDownDuration` in `init.lua` longer.

The same log had another hostile enemy go down unpaid that V had never hit. It still pays nothing.

## How the mod knows

- `ScriptedPuppet.RewardKiller` with a killer who is not V. This is what the logged case sent.
- `NPCPuppet.OnIncapacitated`, which says nothing about who did it. The scripts show no `RewardKiller`
  for some knock-outs (see `../reviews/2026-12-20-headshots-and-balance-design-redteam.md`), so this may
  also be what makes non-lethal weapons pay. Not seen in game yet.
