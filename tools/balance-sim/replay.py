"""Replays a logged fight through the real init.lua and prints where the letter would have gone.

    uv run --no-project --with lupa==2.9 python tools/balance-sim/replay.py [--free-heal] [mod folder]

The fight is the last one in fights/2026-12-21.txt: 14 takedowns, 71 damaging hits taken, ending in
V's death. With the balance it was played with it peaked at S 86%, and this replay matched the log to
0.1 points. V's own heal at 187.6 s cost nothing then, because the mod missed Blood Pump; it is replayed
as a heal the player triggered, unless --free-heal is given. The mod folder defaults to this repo; point it at an altered copy to compare numbers.
"""

import re
import sys
from pathlib import Path

from lupa.luajit21 import LuaRuntime

START, END = 155, 213.3  # seconds in the log
RANKS = ["D", "C", "B", "A", "S", "SS", "SSS"]
FLAGS = {
    "noDamage": "DealNoDamage",
    "headshot": "Headshot",
    "breach": "BreachHit",
    "weakspot": "WeakspotHit",
    "killingBlow": "WasKillingBlow",
}

# Runs after the stubs at the top of sim.lua.
DRIVER = """
local game = loadMod()
game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
local api, t = {}, START

function api.to(when)
    while t + 1e-9 < when do
        local delta = math.min(1 / 60, when - t)
        game.events.onUpdate(delta)
        t = t + delta
    end
end

-- The log has no state from before the hit, but the bonus it earned tells which it was.
local function victim(id, factor, crowd)
    local it = entity(id == 1 and HERO or GANGER, id)
    it.IsIncapacitated = function() return factor == "1.2" end
    it.IsHostile = function() return factor ~= "1.1" end
    it.IsCrowd = function() return crowd end
    return it
end

function api.hit(id, factor, crowd, byV, kind, flags, weapon)
    local list = {}
    for flag in flags:gmatch("%a+") do table.insert(list, flag) end
    local event = attack(byV and HERO or GANGER, list, weapon)
    event.attackData.GetAttackType = function() return kind end
    land(game, victim(id, factor, crowd), event)
end

function api.reward(id, byV)
    game.before.ScriptedPuppet.RewardKiller(victim(id, "1", false), entity(byV and HERO or GANGER), 1, true)
end

function api.down(id) game.before.NPCPuppet.OnIncapacitated(victim(id, "1", false)) end

function api.heal() game.before.ItemActionsHelper["UseHealCharge;GameObjectItemID"]() end

function api.standing() return game.mod.styleRank.rank * 100 + game.mod.styleRankPercentage end

return api
"""


def show(standing: float) -> str:
    rank = min(int(standing // 100), 6)
    return f"{RANKS[rank]} {standing - 100 * rank:.0f}%"


def main() -> None:
    here = Path(__file__).resolve().parent
    folders = [arg for arg in sys.argv[1:] if arg != "--free-heal"]
    root = Path(folders[0] if folders else here.parent.parent).resolve().as_posix()
    heals = "--free-heal" not in sys.argv
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().package.path = f"{root}/?.lua"
    lua.globals().ROOT = root
    lua.globals().START = START
    sim = (here / "sim.lua").read_text(encoding="utf-8")
    api = lua.execute(sim[: sim.index("local ranks = {")] + DRIVER)

    peak, marks, mark = 0.0, [], START + 10
    log = (here / "fights/2026-12-21.txt").read_text(encoding="utf-8").splitlines()
    automatic = {line.split()[0] for line in log if line.split()[1] == "autoheal"}
    for line in log:
        event = re.match(r"([\d.]+) (hit|reward|down|health) (.*)", line)
        if not event or not START <= float(event[1]) <= END:
            continue
        if event[2] == "health" and (event[1] in automatic or not heals):
            continue
        field = dict(re.findall(r"(\w+)=(.*?)(?= \w+=|$)", event[3]))
        while float(event[1]) > mark:
            api.to(mark)
            marks.append(show(api.standing()))
            mark += 10
        api.to(float(event[1]))
        target, by_v = int(field["id"].rstrip("UL")), field.get("byV") == "true"
        if event[2] == "hit":
            weapon = re.search(r"item:(\d+)", field.get("weapon", ""))
            api.hit(
                target,
                field["factor"],
                field["IsCrowd"] == "true",
                by_v,
                int(re.search(r"\((\d+)\)", field["type"])[1]),
                " ".join(flag for name, flag in FLAGS.items() if field[name] == "true"),
                int(weapon[1]) if weapon else None,
            )
        elif event[2] == "health":
            api.heal()
        elif event[2] == "reward":
            api.reward(target, by_v)
        else:
            api.down(target)
        peak = max(peak, api.standing())
    print(
        f"peak {show(peak)}, end {show(api.standing())}, every 10 s: {', '.join(marks)}"
    )


if __name__ == "__main__":
    main()
