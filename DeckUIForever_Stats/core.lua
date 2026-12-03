local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- DeckUIForever Stats: a character's statistics in one window
-------------------------------------------------------------------
-- Owner's wish 2026-12-02 ("kannst du das Fenster nachbauen?", a
-- screenshot of a statistics window from the wowforever community):
-- an overview of the game's statistics in six boxes with what changed
-- this session in green, the game's statistics categories for dungeons,
-- PvP and skills, every character side by side, and the same numbers
-- for a targeted or inspected player (the game's achievement comparison).
--
-- Nothing here is counted by us: every number is GetStatistic's or
-- GetComparisonStatistic's. data.lua says which statistic is which, this
-- file finds them (by English name, else by ID), reads them, keeps the
-- session's start for the green numbers and a snapshot per character for
-- the Characters tab. window.lua draws the overview, pages.lua the rest.
-------------------------------------------------------------------
local STATS = ns.STATS

local function CharKey()
    return UnitName("player") .. "-" .. (GetRealmName() or "")
end
ns.CharKey = CharKey

-------------------------------------------------------------------
-- The game's statistics: walked once, by category
-------------------------------------------------------------------
ns.index = {}      -- statistic id -> { name, cat }
ns.cats = {}       -- list of { id, name, parent }
ns.catById = {}
ns.resolved = {}   -- STATS key -> { ids = {...}, how = "name"|"id"|nil }
local walked = false

local function Lower(s) return type(s) == "string" and s:lower() or "" end

local function Walk()
    if walked then return end
    if not (GetStatisticsCategoryList and GetCategoryNumAchievements and GetAchievementInfo) then return end
    local ok, list = pcall(GetStatisticsCategoryList)
    if not ok or type(list) ~= "table" then return end
    walked = true
    local byName = {}
    for _, cat in ipairs(list) do
        local name, parent = GetCategoryInfo(cat)
        local c = { id = cat, name = name or ("Category " .. cat), parent = parent, stats = {} }
        ns.cats[#ns.cats + 1] = c
        ns.catById[cat] = c
        local n = GetCategoryNumAchievements(cat, true) or 0
        for i = 1, n do
            local id, sname = GetAchievementInfo(cat, i)
            if id and sname then
                ns.index[id] = { name = sname, cat = cat }
                c.stats[#c.stats + 1] = id
                local key = Lower(sname)
                byName[key] = byName[key] or id
            end
        end
    end
    ns.byName = byName
end
ns.Walk = Walk

local function Resolve(key)
    if ns.resolved[key] then return ns.resolved[key] end
    Walk()
    local def, r = STATS[key], { ids = {} }
    local byName = ns.byName or {}
    for _, name in ipairs(def.names or {}) do
        if byName[name] then
            r.ids[1], r.how = byName[name], "name"
            break
        end
    end
    if def.find and (def.sum or not r.how) then
        local found = {}
        for id, info in pairs(ns.index) do
            if Lower(info.name):find(def.find) then found[#found + 1] = id end
        end
        table.sort(found)
        if #found > 0 then
            if def.sum then r.ids = found else r.ids = { found[1] } end
            r.how = "name"
        end
    end
    if not r.how then
        for _, id in ipairs(def.ids or {}) do
            -- a known statistic of the game, whatever its name in this language
            local ok, aid = pcall(GetAchievementInfo, id)
            if ok and aid then
                r.ids[1], r.how = id, "id"
                break
            end
        end
    end
    -- only cache once the categories were there to search
    if walked then ns.resolved[key] = r end
    return r
end
ns.Resolve = Resolve

-------------------------------------------------------------------
-- Reading a value: the game hands a text ("1,562", "--", coin icons)
-------------------------------------------------------------------
local COINS = { Gold = 10000, Silver = 100, Copper = 1 }

-- the text as a number (copper for money); nil for "--" and the like
local function Parse(text)
    text = D.Ask(text)
    if type(text) ~= "string" or text == "" then return nil end
    if text:find("|T") then
        local total, any = 0, false
        for num, coin in text:gmatch("([%d%.,%s]+)|T[^|]-(%a+)Icon") do
            local n = tonumber((num:gsub("%D", "")))
            local mult = COINS[coin]
            if n and mult then total, any = total + n * mult, true end
        end
        if any then return total end
    end
    if text:find("|A:") then
        -- the atlas form of the coins ("|A:coin-gold:...|a")
        local total, any = 0, false
        for num, coin in text:gmatch("([%d%.,%s]+)|A:[^|]-coin%-(%a+)") do
            local n = tonumber((num:gsub("%D", "")))
            local mult = COINS[coin:sub(1, 1):upper() .. coin:sub(2):lower()]
            if n and mult then total, any = total + n * mult, true end
        end
        if any then return total end
    end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if not plain:find("%d") then return nil end
    return tonumber((plain:gsub("%D", "")))
end
ns.Parse = Parse

local function Read(id, other)
    local f = other and GetComparisonStatistic or GetStatistic
    if not f then return nil end
    local ok, text = pcall(f, id)
    if not ok then return nil end
    return Parse(text)
end

-- a STATS key's value for you, or for the compared player (other = true)
function ns.Value(key, other)
    local r = Resolve(key)
    if #r.ids == 0 then return nil end
    local total
    for _, id in ipairs(r.ids) do
        local v = Read(id, other)
        if v then total = (total or 0) + v end
    end
    return total
end

-- a statistic by id, for the category pages
function ns.ValueById(id, other)
    return Read(id, other)
end
function ns.RawById(id, other)
    local f = other and GetComparisonStatistic or GetStatistic
    if not f then return nil end
    local ok, text = pcall(f, id)
    return ok and D.Ask(text) or nil
end

-------------------------------------------------------------------
-- Text
-------------------------------------------------------------------
local function Number(n)
    if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
    return tostring(n)
end
ns.Number = Number

-- "3,437g", "14g 58s", "5s 30c", "0c" - short like the screenshot
local function Money(c)
    c = math.floor(c or 0)
    local g, s, cp = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    if g >= 100 then return Number(g) .. "g" end
    if g > 0 then return s > 0 and ("%dg %ds"):format(g, s) or (g .. "g") end
    if s > 0 then return cp > 0 and ("%ds %dc"):format(s, cp) or (s .. "s") end
    return cp .. "c"
end
ns.Money = Money

function ns.Text(key, v)
    if v == nil then return "—" end
    if STATS[key] and STATS[key].money then return Money(v) end
    return Number(v)
end

-------------------------------------------------------------------
-- This session's start, for the green "+N"
-------------------------------------------------------------------
local function AllValues()
    local t = {}
    for key in pairs(STATS) do t[key] = ns.Value(key) end
    return t
end

function ns.Delta(key, v)
    local me = DeckUIForeverStatsDB and DeckUIForeverStatsDB.chars[CharKey()]
    local base = me and me.session and me.session[key]
    if not (v and base) or v <= base then return nil end
    return v - base
end

-------------------------------------------------------------------
-- The snapshot of this character, for the Characters tab
-------------------------------------------------------------------
local function Snapshot(newSession)
    if not DeckUIForeverStatsDB then return end
    local key = CharKey()
    local old = DeckUIForeverStatsDB.chars[key] or {}
    local _, class = UnitClass("player")
    local values = AllValues()
    local snap = {
        name = UnitName("player"), realm = GetRealmName(), class = class,
        race = UnitRace("player"), level = UnitLevel("player"),
        updated = time(), v = values,
        session = (not newSession) and old.session or nil,
    }
    -- the session starts with the first values the game hands out
    if not snap.session then
        local any = false
        for _ in pairs(values) do any = true break end
        if any then snap.session = values end
    end
    DeckUIForeverStatsDB.chars[key] = snap
end
ns.Snapshot = Snapshot

local pending = false
function ns.RequestSnapshot()
    if pending then return end
    pending = true
    C_Timer.After(3, function()
        pending = false
        Snapshot()
        if ns.Refresh then ns.Refresh() end
    end)
end

-------------------------------------------------------------------
-- Comparing with another player (Target, or Blizzard's inspect)
-------------------------------------------------------------------
ns.other = nil      -- { name, level, race, class, classFile, guid } while shown
local asked         -- the guid we wait for

function ns.CanCompare(unit)
    return SetAchievementComparisonUnit and UnitExists(unit) and UnitIsPlayer(unit)
        and not UnitIsUnit(unit, "player") and (not CanInspect or CanInspect(unit))
end

function ns.Compare(unit)
    unit = unit or "target"
    if not ns.CanCompare(unit) then
        print("DeckUIForever Stats: target a player close to you to see their statistics.")
        return false
    end
    if ClearAchievementComparisonUnit then pcall(ClearAchievementComparisonUnit) end
    local guid = D.Ask(UnitGUID(unit))
    local localizedClass, classFile = UnitClass(unit)
    ns.pending = {
        name = UnitName(unit), level = UnitLevel(unit), race = UnitRace(unit),
        class = localizedClass, classFile = classFile, guid = guid, unit = unit,
    }
    asked = guid or true
    local ok = pcall(SetAchievementComparisonUnit, unit)
    if not ok then
        asked, ns.pending = nil, nil
        print("DeckUIForever Stats: the game would not compare with that player.")
        return false
    end
    return true
end

function ns.CompareMe()
    ns.other, ns.pending, asked = nil, nil, nil
    if ClearAchievementComparisonUnit then pcall(ClearAchievementComparisonUnit) end
    if ns.Refresh then ns.Refresh() end
end

-------------------------------------------------------------------
-- Startup and events
-------------------------------------------------------------------
local DEFAULTS = {
    showButton = true,   -- in the hub's dock
    sky = "night",       -- night | day | plain
    withInspect = true,  -- Blizzard's inspect window opens ours on the same player
    chars = {},
}

local function Init()
    DeckUIForeverStatsDB = DeckUIForeverStatsDB or {}
    D.FillDefaults(DeckUIForeverStatsDB, DEFAULTS)
    if ns.InitWindow then ns.InitWindow() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LOGOUT")
for _, e in ipairs({ "INSPECT_ACHIEVEMENT_READY", "QUEST_TURNED_IN", "PLAYER_DEAD", "PLAYER_LEVEL_UP",
                     "PLAYER_MONEY", "CRITERIA_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, a1, a2)
    if not DeckUIForeverStatsDB then return end
    if event == "PLAYER_ENTERING_WORLD" then
        -- a new session on a fresh login, the old one kept across /reload
        local initial = a1
        C_Timer.After(2, function()
            Snapshot(initial and not a2)
            if ns.Refresh then ns.Refresh() end
        end)
    elseif event == "PLAYER_LOGOUT" then
        pcall(Snapshot)
    elseif event == "INSPECT_ACHIEVEMENT_READY" then
        if not (asked and ns.pending) then return end
        if asked ~= true and a1 and D.Ask(a1) and a1 ~= asked then return end
        ns.other, ns.pending, asked = ns.pending, nil, nil
        if ns.Show then ns.Show() end
        if ns.Refresh then ns.Refresh() end
    else
        ns.RequestSnapshot()
    end
end)

-- Blizzard's inspect window: the same player in ours, when wanted
if hooksecurefunc and InspectUnit then
    hooksecurefunc("InspectUnit", function(unit)
        if DeckUIForeverStatsDB and DeckUIForeverStatsDB.withInspect and unit and ns.CanCompare(unit) then
            ns.Compare(unit)
        end
    end)
end

D.WhenReady(ADDON, Init)

-- the hub's minimap button and main menu may call this
D.statsToggle = function() if ns.Toggle then ns.Toggle() end end

-------------------------------------------------------------------
-- /stats
-------------------------------------------------------------------
local function PrintIds()
    Walk()
    print(("DeckUIForever Stats: %d statistics in %d categories."):format(
        (function() local n = 0 for _ in pairs(ns.index) do n = n + 1 end return n end)(), #ns.cats))
    local keys = {}
    for key in pairs(STATS) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local r = Resolve(key)
        local names = {}
        for _, id in ipairs(r.ids) do
            names[#names + 1] = ("%d %s"):format(id, ns.index[id] and ns.index[id].name or "?")
        end
        print(("  %s: %s%s"):format(key,
            r.how == "name" and "|cff33ff33by name|r " or r.how == "id" and "|cffffd100by id|r " or "|cffff4040not found|r",
            table.concat(names, ", ")))
    end
end

local function PrintFind(word)
    Walk()
    word = Lower(word)
    local hits = 0
    for id, info in pairs(ns.index) do
        if Lower(info.name):find(word, 1, true) then
            local c = ns.catById[info.cat]
            print(("  %d  %s = %s  (%s)"):format(id, info.name, tostring(ns.RawById(id) or "--"), c and c.name or "?"))
            hits = hits + 1
            if hits >= 40 then print("  ... more, narrow it down") break end
        end
    end
    if hits == 0 then print("DeckUIForever Stats: no statistic with \"" .. word .. "\".") end
end

local function PrintCats()
    Walk()
    for _, c in ipairs(ns.cats) do
        print(("  %d  %s  (parent %s, %d statistics)"):format(c.id, c.name, tostring(c.parent), #c.stats))
    end
end

function D.PrintStats()
    print(("DeckUIForever Stats: GetStatistic %s, comparison %s, categories %s."):format(
        GetStatistic and "there" or "MISSING", SetAchievementComparisonUnit and "there" or "MISSING",
        GetStatisticsCategoryList and "there" or "MISSING"))
    PrintIds()
end

SLASH_DECKSTATS1 = "/stats"
SLASH_DECKSTATS2 = "/deckstats"
SlashCmdList.DECKSTATS = function(msg)
    msg = (msg or ""):trim()
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    if cmd == "config" then
        D.ToggleConfig("Stats")
    elseif cmd == "ids" then
        D.PrintStats()
    elseif cmd == "find" and rest ~= "" then
        PrintFind(rest)
    elseif cmd == "cats" then
        PrintCats()
    elseif cmd == "target" then
        if ns.Compare("target") and ns.Show then ns.Show() end
    elseif cmd == "session" then
        Snapshot(true)
        print("DeckUIForever Stats: a new session starts now.")
        if ns.Refresh then ns.Refresh() end
    else
        ns.Toggle()
    end
end
