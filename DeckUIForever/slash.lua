local D = DeckUIForever

-------------------------------------------------------------------
-- /df: the slash command
-------------------------------------------------------------------
-- Split out of panel.lua and turned from one long if-chain into tables
-- (quality check 2026-12-01, step 7). The order of the asking stays what
-- the chain did: a word of its own first, then a word with something
-- after it, then a debug report, then a page of the settings by name.
-------------------------------------------------------------------
local function Say(text) print("DeckUIForever: " .. text) end

-- whole commands
local COMMANDS = {
    unlock = function() D.SetUnlocked(true) end,
    lock   = function() D.SetUnlocked(false) end,
    reset  = function() D.ResetPositions() end,
    device = function() D.PrintDevice() end,
    deck   = function() D.SetDevice("deck") end,
    pc     = function() D.SetDevice("pc") end,
    auto   = function() D.SetDevice("auto") end,
    ["decktest on"]  = function() D.SetDeckTest(true) end,
    ["decktest off"] = function() D.SetDeckTest(false) end,
    decktest = function() D.PrintDeckTest() end,
    sync   = function() D.PrintSync() end,
    camera = function() D.PrintCamera() end,
    cvars  = function() if D.PrintCVars then D.PrintCVars() end end,
    build  = function() D.PrintBuild() end,
    errors = function() D.ShowErrors() end,
    [""]   = function() D.ToggleConfig() end,
    start   = function() D.ToggleConfig("General") end,
    modules = function() D.ToggleConfig("General") end,
    general = function() D.ToggleConfig("General") end,
    -- every page with its fine-tuning, or the important options only
    all = function()
        D.SetShowAll(not DeckUIForeverDB.showAllOptions)
        Say("the settings show " .. (DeckUIForeverDB.showAllOptions and "all options." or "the important options."))
    end,
    questing = function()
        if D.PrintQuesting then D.PrintQuesting() else Say("switch on the Questing module (/df, Start page) for /df questing.") end
    end,
    -- the Pad module's report on Blizzard's controller bar
    pad = function()
        if D.PrintPad then D.PrintPad() else Say("switch on the Pad module (/df, Start page) for /df pad.") end
    end,
}

-- a command with words after it: the pattern, what it needs, the handler
-- with the rest; one whose function is missing falls through to the pages
local PREFIXES = {
    { match = "^vibrate", rest = "^vibrate%s*(.*)$", run = function(rest) D.TestVibration(rest) end },
    { match = "^watch",   rest = "^watch%s*(.*)$",   needs = "AuctionWatchCommand", run = function(rest) D.AuctionWatchCommand(rest) end },
    { match = "^ah%s+%S", rest = "^ah%s+(.*)$",      needs = "AuctionCheck",        run = function(rest) D.AuctionCheck(rest) end },
}

-- the debug reports of files a game's .toc may leave out
local DEBUG_COMMANDS = {
    bars = "PrintBars", layout = "PrintLayout", ah = "PrintAuction", plates = "PlatesDebug",
    targetarrow = "TargetArrowDebug", softtarget = "PrintSoftTarget", rolls = "PrintLootRolls", totems = "PrintTotems",
    cooldowns = "PrintCooldownManager", apis = "PrintApis", combat = "PrintCombat", chat = "PrintChat", stats = "PrintStats",
    gamepad = "PrintGamepad",
}

local function Debug(msg)
    local fn = D[DEBUG_COMMANDS[msg]]
    if fn then fn() else Say("/df " .. msg .. " is not part of DeckUIForever in this game.") end
    -- the Bars module adds its own lines to /df bars
    if msg == "bars" and D.PrintModuleBars then D.PrintModuleBars() end
end

SLASH_DECKUIFOREVER1 = "/df"
SlashCmdList.DECKUIFOREVER = function(msg)
    msg = (msg or ""):lower():trim()
    if COMMANDS[msg] then return COMMANDS[msg]() end
    for _, p in ipairs(PREFIXES) do
        if msg:match(p.match) and (not p.needs or D[p.needs]) then return p.run(msg:match(p.rest)) end
    end
    if DEBUG_COMMANDS[msg] then return Debug(msg) end
    -- /df raid, /df bags, ...: open that page
    local page = D.FindPage(msg)
    if page then
        D.ToggleConfig(page)
    else
        Say("no page \"" .. msg .. "\". Pages: " .. D.PageList())
        D.ToggleConfig()
    end
end
