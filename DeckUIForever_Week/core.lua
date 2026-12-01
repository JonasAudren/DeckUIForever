local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- DeckUIForever Week: the week at a glance, for every character
-------------------------------------------------------------------
-- Asked for by the owner (2026-10-01): one window with the Great Vault,
-- locked instances, the keystone, weekly quests, renown and the capped
-- currencies - for all characters. Reworked 2026-10-02 into one table of
-- all characters, with delves, prey hunts and profession knowledge added.
--  - what counts this week (crests, delve and prey quests, profession
--    knowledge, the important weekly quests) is kept by ID in data.lua;
--  - other weekly quests are LEARNED on top: every quest with the weekly
--    frequency that shows up in a quest log is remembered account-wide,
--    and each character asks the game whether it is done this week
--    (IsQuestFlaggedCompleted). A right click in the window hides one.
--
-- Each character writes a snapshot of its week (DeckUIForeverWeekDB.chars) while
-- logged in; the others show what they had when last seen. A snapshot
-- remembers when the weekly reset comes, so a character not seen since
-- then is shown as reset rather than with last week's numbers.
-------------------------------------------------------------------
local function Plain(...)
    if not issecretvalue then return true end
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then return false end
    end
    return true
end

local function CharKey()
    return UnitName("player") .. "-" .. GetRealmName()
end
ns.CharKey = CharKey

-------------------------------------------------------------------
-- Collectors: each fills one part of the snapshot
-------------------------------------------------------------------
-- Forever's own collectors are in collect_forever.lua (ns.COLLECTORS);
-- these four are shared with it
local function Locks()
    local locks, now = {}, time()
    for i = 1, GetNumSavedInstances() do
        local name, _, reset, _, locked, extended, _, isRaid, _, difficultyName, numEncounters, encounterProgress =
            GetSavedInstanceInfo(i)
        if name and (locked or extended) then
            locks[#locks + 1] = {
                name = name, difficulty = difficultyName, raid = isRaid,
                killed = encounterProgress or 0, total = numEncounters or 0,
                resetAt = now + (reset or 0),
            }
        end
    end
    for i = 1, (GetNumSavedWorldBosses and GetNumSavedWorldBosses() or 0) do
        local name, _, reset = GetSavedWorldBossInfo(i)
        if name then
            locks[#locks + 1] = { name = name, difficulty = "World boss", worldBoss = true,
                killed = 1, total = 1, resetAt = now + (reset or 0) }
        end
    end
    table.sort(locks, function(a, b)
        if (a.raid and 1 or 0) ~= (b.raid and 1 or 0) then return a.raid end
        return a.name < b.name
    end)
    return locks
end
ns.Locks = Locks

-- One currency as the window needs it. Whether a cap is weekly or for the
-- season is the currency's own answer, not ours.
local function Currency(id)
    local c = id and C_CurrencyInfo.GetCurrencyInfo(id)
    if not c or not c.name or c.name == "" or not Plain(c.quantity, c.totalEarned) then return nil end
    local weekly = (c.maxWeeklyQuantity or 0) > 0
    local seasonal = c.useTotalEarnedForMaxQty and (c.maxQuantity or 0) > 0
    return {
        id = id, name = c.name, icon = c.iconFileID, quantity = c.quantity or 0,
        weekEarned = weekly and c.quantityEarnedThisWeek or nil,
        weekMax = weekly and c.maxWeeklyQuantity or nil,
        seasonEarned = seasonal and c.totalEarned or nil,
        seasonMax = seasonal and c.maxQuantity or nil,
        max = (not seasonal) and (c.maxQuantity or 0) > 0 and c.maxQuantity or nil,
    }
end
ns.Currency = Currency

local Done = C_QuestLog.IsQuestFlaggedCompleted
ns.Done = Done

-- done this week, keyed like the window lists them: a fixed entry by its
-- first ID (any quest of a pool counts), a learned one by its own
local function Weeklies()
    local done = {}
    for _, w in ipairs(ns.WEEKLIES) do
        for _, id in ipairs(w.ids) do
            if Done(id) then done[w.ids[1]] = true break end
        end
    end
    for questID in pairs(DeckUIForeverWeekDB.weeklies) do
        if Done(questID) then done[questID] = true end
    end
    return done
end
ns.Weeklies = Weeklies

-------------------------------------------------------------------
-- The snapshot of this character
-------------------------------------------------------------------
local function Snapshot()
    if not DeckUIForeverWeekDB then return end
    ns.LearnWeeklies()
    local _, class = UnitClass("player")
    local _, ilvl = GetAverageItemLevel()
    local snap = {
        name = UnitName("player"), realm = GetRealmName(), class = class,
        level = UnitLevel("player"), ilvl = ilvl and math.floor(ilvl + 0.5) or 0,
        updated = time(),
        resetAt = time() + (C_DateAndTime.GetSecondsUntilWeeklyReset() or 0),
    }
    -- each part on its own: one that fails leaves the others standing
    for key, collect in pairs(ns.COLLECTORS) do
        local ok, result = pcall(collect)
        snap[key] = ok and result or nil
    end
    DeckUIForeverWeekDB.chars[CharKey()] = snap
    if ns.Refresh then ns.Refresh() end
end
ns.Snapshot = Snapshot

-- a snapshot from before the weekly reset is last week's
function ns.IsStale(snap)
    return snap and snap.resetAt and time() >= snap.resetAt
end

-- many events, one snapshot at most every two seconds
local pending = false
local function RequestSnapshot()
    if pending then return end
    pending = true
    C_Timer.After(2, function()
        pending = false
        Snapshot()
    end)
end
ns.RequestSnapshot = RequestSnapshot

-------------------------------------------------------------------
-- Startup and events
-------------------------------------------------------------------
local function Init()
    DeckUIForeverWeekDB = DeckUIForeverWeekDB or {}
    DeckUIForeverWeekDB.chars = DeckUIForeverWeekDB.chars or {}
    DeckUIForeverWeekDB.weeklies = DeckUIForeverWeekDB.weeklies or {}
    DeckUIForeverWeekDB.hidden = DeckUIForeverWeekDB.hidden or {}
    DeckUIForeverWeekDB.dailies = DeckUIForeverWeekDB.dailies or {}   -- learned in collect_forever.lua
    -- learned before data.lua knew them
    for questID in pairs(DeckUIForeverWeekDB.weeklies) do
        if ns.KNOWN_QUESTS[questID] then DeckUIForeverWeekDB.weeklies[questID] = nil end
    end
    -- the data the game sends on request
    RequestRaidInfo()
    RequestSnapshot()
    if ns.InitWindow then ns.InitWindow() end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({
    "UPDATE_INSTANCE_INFO", "QUEST_TURNED_IN", "QUEST_ACCEPTED", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
    "CURRENCY_DISPLAY_UPDATE", "PLAYER_ENTERING_WORLD", "BOSS_KILL",
}) do pcall(ev.RegisterEvent, ev, e) end
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(_, event)
    if not DeckUIForeverWeekDB then return end
    if event == "PLAYER_LOGOUT" then
        -- no timers any more: the last word, now
        pcall(Snapshot)
    elseif event == "BOSS_KILL" then
        RequestRaidInfo()
    else
        RequestSnapshot()
    end
end)

if IsLoggedIn() then
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, name)
        if name == ADDON then
            self:UnregisterEvent("ADDON_LOADED")
            Init()
        end
    end)
else
    local login = CreateFrame("Frame")
    login:RegisterEvent("PLAYER_LOGIN")
    login:SetScript("OnEvent", Init)
end

-- the hub's key binding and minimap button call this
D.weekToggle = function() if ns.Toggle then ns.Toggle() end end

-- /week opens the window; /week config the tab; /week forget <questID>;
-- /week record [stop|list|clear] finds the quest IDs the game flags (record.lua)
SLASH_DECKWEEK1 = "/week"
SlashCmdList.DECKWEEK = function(msg)
    msg = (msg or ""):lower():trim()
    if msg == "config" then
        D.ToggleConfig("Week")
    elseif msg:match("^record") then
        ns.Record(msg:match("^record%s*(%a*)"))
    elseif msg:match("^forget %d+$") then
        local id = tonumber(msg:match("%d+"))
        DeckUIForeverWeekDB.weeklies[id] = nil
        print(("DeckUIForever Week: quest %d forgotten."):format(id))
        RequestSnapshot()
    else
        ns.Toggle()
    end
end