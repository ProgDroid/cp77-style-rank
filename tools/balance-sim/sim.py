"""Runs simulated fights through the real init.lua and prints the peak rank of each.

    uv run --no-project --with lupa==2.9 python tools/balance-sim/sim.py [mod folder]

The mod folder defaults to this repo. Point it at an older copy to compare before and after a
change. The fights and their assumptions are listed at the bottom of sim.lua; see
.claude/memory/simulate-balance-like-the-game.md for how to keep the rows comparable.
"""

import sys
from pathlib import Path

from lupa.luajit21 import LuaRuntime

here = Path(__file__).resolve().parent
root = Path(sys.argv[1] if len(sys.argv) > 1 else here.parent.parent).resolve().as_posix()
lua = LuaRuntime(unpack_returned_tuples=True)
lua.globals().package.path = f"{root}/?.lua"
lua.globals().ROOT = root
print(lua.execute((here / "sim.lua").read_text(encoding="utf-8")))
