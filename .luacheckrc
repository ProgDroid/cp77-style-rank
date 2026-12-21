-- Cyber Engine Tweaks runs mods on LuaJIT and injects the game API as globals.
std = "luajit"

-- Vendored upstream code; verified by scripts/update-deps.sh --check, not linted.
exclude_files = { "cet-kit/" }

read_globals = {
    -- CET mod lifecycle and helpers
    "registerForEvent",
    "registerHotkey",
    "registerInput",
    "GetMod",
    "GetSingleton",
    "GetDisplayResolution",
    "GetVersion",

    -- CET hooking API
    "Observe",
    "ObserveAfter",
    "Override",
    "NewObject",
    "NewProxy",
    "EnumValueFromString",

    -- Game API
    "Game",
    "GameDump",
    "TweakDB",
    "TweakDBID",

    -- ImGui bindings
    "ImGui",
    "ImGuiCond",
    "ImGuiCol",
    "ImGuiStyleVar",
    "ImGuiWindowFlags",

    -- RED4 engine types used by this mod
    "entEntity",
    "inkWidgetRef",
    "gamedataAttackType",
    "gamedataNPCHighLevelState",
    "hitFlag",
    "ItemID",
    "RPGManager",
    "gamedataItemType",

    -- Logging
    "spdlog",
}

-- The tests put stubs where the game would put these.
files["tests/"] = {
    globals = {
        "io",
        "Game", "GetDisplayResolution", "GetMod", "ImGui", "ImGuiCond", "ImGuiWindowFlags",
        "Observe", "ObserveAfter", "entEntity", "inkWidgetRef", "print", "gamedataAttackType", "gamedataNPCHighLevelState", "hitFlag",
        "ItemID", "RPGManager", "gamedataItemType", "registerForEvent",
    },
}

-- The balance simulation stubs the game the same way, and is handed ROOT by sim.py.
files["tools/balance-sim/"] = {
    globals = {
        "io",
        "Game", "GetDisplayResolution", "ImGui", "ImGuiCond", "ImGuiWindowFlags",
        "Observe", "ObserveAfter", "entEntity", "inkWidgetRef", "print", "gamedataAttackType", "gamedataNPCHighLevelState", "hitFlag",
        "registerForEvent",
    },
    read_globals = { "ROOT" },
    max_line_length = false,
}
