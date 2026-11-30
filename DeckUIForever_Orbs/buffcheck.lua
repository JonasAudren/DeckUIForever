local ADDON, ns = ...
local D = DeckUIForever
local oUF = ns.oUF

-------------------------------------------------------------------
-- The missing buffs on the party rows
-------------------------------------------------------------------
-- Owner 2026-11-27: "ich möchte den Aura-Teil überarbeiten, unser
-- Buff-Fenster da einarbeiten und nicht die Buffs anzeigen, die wir haben,
-- sondern die Buffs von uns, die fehlen, mit Klick to Buff". Until then
-- this file was a window of its own (DeckOrbsBuffCheck, 1.5.4 to 1.6.0: a
-- line per party token); the window is gone and its icons stand on the
-- rows of party.lua, right after the heal slots and before the row's
-- debuff icons (owner the same day: "setz die Buffs direkt hinter die Heal
-- Slots") - the row no longer shows the buffs you had cast in this mode.
-- Buffs that last under 30 minutes are not in the list (heals.lua's
-- `short`, owner the same day).
--
-- DeckUIForeverOrbsDB.buffCheck (off, /reload; needs showParty - read once,
-- ns.BuffCheckOn). Per row one round icon per buff of the class (heals.lua's
-- BUFFS through ns.HotBuffEntries: Fortitude, Mark of the Wild, Arcane
-- Intellect ...), each in a fixed place. An icon shows only while that
-- member lacks the buff, whoever cast it (ns.HotBuffState: "there",
-- "missing" or nil while the game will not say - then the last answer for
-- the same person stands). Not for the dead, the far away or the offline;
-- not for pets (no target for these buffs in Forever).
--
-- Every icon is a button that casts the buff on that member: a
-- SecureActionButton, a child of the row with "useparent-unit" - whoever
-- the group header puts behind the row is who the click buffs, as
-- partyheal.lua's cast buttons. What follows from that:
--   * the buttons are made, sized and placed out of a fight only, and are
--     anchored to the row (never to the aura icons: a protected frame
--     protects what it is anchored to). A row the header makes in a fight
--     gets its buttons after it;
--   * a button comes and goes by alpha alone. Out of a fight its mouse goes
--     with it; in a fight an invisible button keeps what it had (a buff
--     that drops mid-fight shows, a click on it works only if the button
--     was missing before the fight - it catches up when the fight ends);
--   * the spells are written out of a fight (SPELLS_CHANGED in a fight
--     waits for PLAYER_REGEN_ENABLED).
-- /orbs buffs prints what the rows see.
-------------------------------------------------------------------
local ICON = 20       -- at 100% (device buffCheckScale): the row's aura icons' size
local GAP = 5         -- the red rim stands two pixels out on each side
local MAX = 6         -- slots a row is made with; no class has more buffs in BUFFS
local TICK = 0.5

local rows = {}       -- every party row that carries the slots
local entries = {}
local started = false
local on              -- buffCheck and the party list, read once
local pendingRows = false     -- a row made in a fight waits for its buttons
local pendingSpells = false
local size            -- the icon size the buttons were made with

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Ask(v) if Secret(v) then return nil end return v end

function ns.BuffCheckOn()
    if on == nil then
        on = (DeckUIForeverOrbsDB.buffCheck and DeckUIForeverOrbsDB.showParty) and true or false
    end
    return on
end

local function Size()
    if not size then
        size = math.max(10, math.floor(ICON * (ns.DeviceDB().buffCheckScale or 100) / 100 + 0.5))
    end
    return size
end

local function OnEnter(b)
    if not (b.entry and b.missing) then return end
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(b.entry.cast or b.entry.id)
    GameTooltip:Show()
end

-- right after the heal slots (party.lua says where); out of a fight only
local function Place(row)
    local slots = row.DeckBuffCheck.slots
    if not (slots and ns.PartyBuffStart) then return end
    local point, rel, x, y = ns.PartyBuffStart(ns.DeviceDB().partyAcross)
    for j, b in ipairs(slots) do
        b:ClearAllPoints()
        b:SetPoint(point, row, rel, x + 2 + (j - 1) * (Size() + GAP), y)
    end
end

-- what each button casts; out of a fight only
local function Spells(row)
    local slots = row.DeckBuffCheck.slots
    if not slots then return end
    for j, b in ipairs(slots) do
        local e = entries[j]
        if b.entry ~= e then b.missing = nil end
        b.entry = e
        b:SetAttribute("spell", e and (e.cast or e.id) or nil)
        b.icon:SetTexture(e and e.icon or nil)
        if not e then
            b:SetAlpha(0)
            b:EnableMouse(false)
        end
    end
end

-- a row's buttons, once and out of a fight
local function BuildSlots(row)
    local h = row.DeckBuffCheck
    if h.slots then return end
    h.slots = {}
    for j = 1, MAX do
        local b = CreateFrame("Button", nil, row, "SecureActionButtonTemplate")
        b:RegisterForClicks("AnyDown", "AnyUp")   -- the template keeps the one the key-down setting wants
        b:SetAttribute("type", "spell")
        b:SetAttribute("useparent-unit", true)
        b:SetSize(Size(), Size())
        b:SetFrameLevel(row:GetFrameLevel() + 12)
        ns.IconRim(b, 0.9, 0.3, 0.3, 1)
        local icon = ns.RoundIcon(b:CreateTexture(nil, "ARTWORK"))
        icon:SetAllPoints(b)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.icon = icon
        b:SetAlpha(0)
        b:EnableMouse(false)
        b:SetScript("OnEnter", OnEnter)
        b:SetScript("OnLeave", GameTooltip_Hide)
        h.slots[j] = b
    end
    Place(row)
    Spells(row)
end

-- which buffs, and every row's buttons; out of a fight only. A list of
-- another length moves the row's debuff icons, which stand after it.
local function ApplySpells()
    if InCombatLockdown() then pendingSpells = true return end
    pendingSpells = false
    local before = #entries
    entries = ns.HotBuffEntries and ns.HotBuffEntries() or {}
    for _, row in ipairs(rows) do Spells(row) end
    if #entries ~= before and ns.ApplyPartyLayout then ns.ApplyPartyLayout() end
end

local function BuildWaiting()
    if InCombatLockdown() then return end
    pendingRows = false
    for _, row in ipairs(rows) do BuildSlots(row) end
end

-- party.lua's ApplyPartyLayout: the debuff icons moved (stacked or side by
-- side, a heal list of another length), the buttons follow
function ns.BuffCheckLayout()
    if not started then return end
    ns.OutOfCombat("buffCheckLayout", function()
        for _, row in ipairs(rows) do Place(row) end
    end)
end

local function Update()
    local fighting = InCombatLockdown()
    for _, row in ipairs(rows) do
        local h = row.DeckBuffCheck
        local unit = row:GetAttribute("unit")   -- the token the header gave the row: who a click buffs
        if h.slots and unit and row:IsShown() and UnitExists(unit) then
            -- someone new behind the row: the old answers are not theirs
            local guid = Ask(UnitGUID(unit))
            if guid ~= h.guid then
                h.guid = guid
                for _, b in ipairs(h.slots) do b.missing = nil end
            end
            local away = Ask(UnitIsDeadOrGhost(unit)) == true or Ask(UnitIsVisible(unit)) == false
                or Ask(UnitIsConnected(unit)) == false
            for _, b in ipairs(h.slots) do
                local e = b.entry
                if e then
                    local missing = false
                    if not away then
                        local state = ns.HotBuffState(unit, e)
                        if state == "missing" then
                            missing = true
                        elseif state == nil then
                            missing = b.missing or false   -- the game will not say: the last answer stands
                        end
                    end
                    b.missing = missing
                    b:SetAlpha(missing and 1 or 0)
                    if not fighting then b:EnableMouse(missing) end
                end
            end
        end
    end
end

local function Start()
    if started then return end
    started = true
    entries = ns.HotBuffEntries and ns.HotBuffEntries() or {}
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("SPELLS_CHANGED")
    ev:RegisterEvent("GROUP_ROSTER_UPDATE")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if pendingRows then BuildWaiting() end
            if pendingSpells then ApplySpells() end
        elseif event == "SPELLS_CHANGED" then
            ApplySpells()
        end
        Update()
    end)
    C_Timer.NewTicker(TICK, Update)
end

-- for party.lua's AuraPoint: how far the row's debuff icons step aside -
-- a place per buff of the list, taken or not
function ns.BuffCheckWidth()
    if not ns.BuffCheckOn() then return 0 end
    Start()
    local n = math.min(#entries, MAX)
    if n == 0 then return 0 end
    return n * (Size() + GAP) + 2
end

-- party.lua's style function: a new row. Its buttons at once out of a
-- fight, else after it.
function ns.BuffCheckRow(row)
    if row.DeckBuffCheck or not ns.BuffCheckOn() then return end
    Start()
    row.DeckBuffCheck = {}
    rows[#rows + 1] = row
    if InCombatLockdown() then
        pendingRows = true
    else
        BuildSlots(row)
    end
end

-- /orbs buffs
function ns.BuffCheckDebug()
    print(("DeckUIForever missing buffs on the party rows: %s (option %s, party list %s), %d rows, %d buffs of your class, icon %d px, in combat: %s%s."):format(
        ns.BuffCheckOn() and "on" or "off", DeckUIForeverOrbsDB.buffCheck and "on" or "off",
        DeckUIForeverOrbsDB.showParty and "on" or "off", #rows, #entries, Size(), tostring(InCombatLockdown()),
        pendingRows and ", a row waits for the end of the fight" or ""))
    for j, e in ipairs(entries) do
        print(("  %d. %s (id %s, casts %s), also counts: %s"):format(j, tostring(e.name), tostring(e.id),
            tostring(e.cast or e.id), table.concat(e.names or {}, ", ")))
    end
    if not ns.HotBuffState then return end
    for i, row in ipairs(rows) do
        local unit = row:GetAttribute("unit")
        if unit and row:IsShown() and UnitExists(unit) then
            local parts = {}
            for _, e in ipairs(entries) do
                local state, read, hidden = ns.HotBuffState(unit, e)
                parts[#parts + 1] = ("%s %s (%d read, %d kept from us)"):format(tostring(e.name),
                    tostring(state or "unknown"), read or 0, hidden or 0)
            end
            print(("  row %d, %s%s: %s"):format(i, unit, row.DeckBuffCheck.slots and "" or " (no buttons yet)",
                #parts > 0 and table.concat(parts, "; ") or "nothing to check"))
        end
    end
end

oUF:Factory(function()
    -- the buff window is gone (2026-11-27): whoever had it on without our
    -- party list is told once where its icons live now
    if DeckUIForeverOrbsDB.buffCheck and not DeckUIForeverOrbsDB.showParty and not DeckUIForeverOrbsDB.buffWindowGone then
        DeckUIForeverOrbsDB.buffWindowGone = true
        print("DeckUIForever: the buff window has moved onto the party list. Switch on \"Show the party list\" under /df, Frames, Group - every row then shows the buffs of yours that member lacks, to click.")
    end
end)
