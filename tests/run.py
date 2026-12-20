"""Runs every tests/*_test.lua on LuaJIT, the Lua that Cyber Engine Tweaks uses.

    uv run --no-project --with lupa==2.9 python tests/run.py

A test file returns a table of name = function; a test fails by raising.
The game is stubbed, so this proves the mod's own logic, not the game's behaviour.
"""
import sys
from pathlib import Path

from lupa.luajit21 import LuaError, LuaRuntime

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    ran = failed = 0
    for path in sorted((ROOT / "tests").glob("*_test.lua")):
        lua = LuaRuntime(unpack_returned_tuples=True)
        lua.globals().package.path = f"{ROOT.as_posix()}/?.lua"
        try:
            tests = lua.execute(path.read_text(encoding="utf-8"))
        except LuaError as error:
            print(f"FAIL {path.name}: did not load: {error}")
            failed += 1
            continue
        for name in sorted(tests):
            ran += 1
            try:
                tests[name]()
                print(f"ok   {path.stem}.{name}")
            except LuaError as error:
                failed += 1
                print(f"FAIL {path.stem}.{name}: {error}")
    print(f"{ran} tests, {failed} failed")
    return 1 if failed or not ran else 0


if __name__ == "__main__":
    sys.exit(main())
