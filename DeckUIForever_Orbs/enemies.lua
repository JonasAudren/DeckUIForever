local ADDON, ns = ...
local D = DeckUIForever
local oUF = ns.oUF

-------------------------------------------------------------------
-- The enemy list, as FFXIV shows it
-------------------------------------------------------------------
-- The owner's wish (2026-10-09, his annotated FFXIV screenshot): the
-- enemies fighting you or your group, one row each - a square that turns
-- red while the enemy targets you, its raid marker, its name and a thin
-- health bar; your current target lit. DeckUIForeverOrbsDB.enemyList, off by
-- default, switched without a reload; movable "Enemy list".
--
-- A list to read, not to click: targeting a unit from a click needs a
-- secure unit button, and a secure button's unit cannot change in combat -
-- exactly when the rows come and go. The enemies are the nameplate units
-- (nameplate1..40), so the list knows what the game has a nameplate for:
-- enemy nameplates must be on (Options > Interface > Nameplates).
--
-- Your debuffs on every enemy (enemyDots, on; owner 2026-11-26: "jetzt
-- bauen wir Debuffs um, will das Fenster auch entfernen und mit dem
-- Mobs-am-Kampf-beteiligt-Fenster verschmelzen"). After each row one round
-- icon per debuff your class keeps up (debuffs.lua's list, ns.DotEntries),
-- in a fixed place so they line up down the list: the engine's own aura
-- button with a clock that closes as the debuff runs out and a gold rim in
-- its last third. A debuff that is not on the enemy leaves its place
-- empty - the dimmed "missing" icon with the red rim that stood there at
-- first was taken out the same day (owner: "fehlende Debuffs nicht mehr
-- anzeigen wird nicht mehr benoetigt"). Then up to four of your other
-- debuffs. The containers are plain frames on the row's nameplate token
-- and follow the row when the list shifts (SetUnit), in a fight too. This
-- is what the debuff window's columns were - target, focus and the kept
-- enemies - for every enemy at once; the window is gone. What the rows
-- cannot do: an enemy without a nameplate has no row, and so no icons.
--
-- Secret values: names and health go straight to SetText / the StatusBar;
-- "targets me" and "is my target" are booleans for the engine
-- (SetAlphaFromBoolean). The filter needs plain answers - whatever the game
-- keeps secret counts as "show it" rather than hiding an enemy.
-------------------------------------------------------------------
local W, ROW_H, MAX_ROWS = 210, 26, 8
local POLL = 0.15
local HOSTILE = { 0.9, 0.35, 0.3 }
local NEUTRAL = { 0.95, 0.8, 0.2 }   -- reaction 4, yellow as in the game
local TAPPED = { 0.5, 0.5, 0.5 }
local GROUP = { "player", "party1", "party2", "party3", "party4" }
local DOT_ICON, DOT_GAP, DOT_OTHERS = 22, 2, 4   -- the icon as shipped (dotScale scales it), the gap, your other debuffs
local CAST_ICON, CAST_TEXT = 13, 96              -- the spell an enemy casts: its icon and the room for its name

local function Secret(v) return issecretvalue and issecretvalue(v) end
-- a plain answer, or nil when the game keeps it secret
local function Ask(v)
    if Secret(v) then return nil end
    return v
end

-- in the fight with you or your group?
local function Engaged(unit)
    if Ask(UnitCanAttack("player", unit)) == false then return false end
    if Ask(UnitIsDead(unit)) == true then return false end
    if IsInRaid() then
        -- forty threat tables per enemy is too much to ask ten times a second
        return Ask(UnitAffectingCombat(unit)) ~= false
    end
    for _, member in ipairs(GROUP) do
        if UnitExists(member) then
            local threat = UnitThreatSituation(member, unit)
            if Secret(threat) or threat ~= nil then return true end
        end
    end
    return false
end

-------------------------------------------------------------------
-- The rows
-------------------------------------------------------------------
local holder = CreateFrame("Frame", "DeckOrbsEnemyList", UIParent)
holder:SetSize(W, MAX_ROWS * (ROW_H + 2))
holder.defaultPoint = { "LEFT", UIParent, "LEFT", 20, 0 }
holder:SetPoint(unpack(holder.defaultPoint))
holder:Hide()

local function Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.FONT, size, "OUTLINE")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local rows = {}
for i = 1, MAX_ROWS do
    local row = CreateFrame("Frame", nil, holder)
    row:SetSize(W, ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * (ROW_H + 2))
    row:Hide()

    local band = row:CreateTexture(nil, "BACKGROUND")
    band:SetAllPoints()
    band:SetColorTexture(0, 0, 0, 0.45)
    -- your target, as FFXIV marks it: a warm band, a gold frame all round
    -- and a pointer on the left (the first version - a faint band and a
    -- thin edge - was too weak to see, owner 2026-10-09). All of it hangs
    -- off one frame whose alpha comes from a possibly secret boolean.
    local lit = CreateFrame("Frame", nil, row)
    lit:SetAllPoints()
    lit:SetFrameLevel(row:GetFrameLevel())
    local glow = lit:CreateTexture(nil, "BACKGROUND", nil, 1)
    glow:SetAllPoints()
    glow:SetColorTexture(1, 0.7, 0.25, 0.35)
    for _, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
                         { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = lit:CreateTexture(nil, "BORDER")
        t:SetColorTexture(1, 0.82, 0.3, 1)
        t:SetPoint(p[1])
        t:SetPoint(p[2])
        if p[3] then t:SetHeight(1) else t:SetWidth(1) end
    end
    local pointer = lit:CreateFontString(nil, "OVERLAY")
    pointer:SetFont(ns.FONT, 16, "OUTLINE")
    pointer:SetPoint("RIGHT", lit, "LEFT", -2, 0)
    pointer:SetTextColor(1, 0.82, 0.3)
    pointer:SetText(">")
    row.lit = lit

    -- FFXIV's aggro square: grey, red while the enemy targets you
    local square = row:CreateTexture(nil, "ARTWORK")
    square:SetSize(10, 10)
    square:SetPoint("LEFT", 6, 0)
    square:SetColorTexture(0.35, 0.35, 0.35, 1)
    local aggro = row:CreateTexture(nil, "ARTWORK", nil, 1)
    aggro:SetAllPoints(square)
    aggro:SetColorTexture(0.95, 0.2, 0.2, 1)
    row.aggro = aggro

    local marker = row:CreateTexture(nil, "OVERLAY")
    marker:SetSize(13, 13)
    marker:SetPoint("TOPLEFT", 22, -3)
    marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    marker:Hide()
    row.marker = marker
    row.rank = D.RankMark(row, 11)

    local name = Text(row, 12)
    name:SetPoint("TOPLEFT", 22, -3)
    name:SetPoint("RIGHT", -6, 0)
    row.name = name

    local bar = ns.PillBar(row, W - 28, 4)
    bar:SetPoint("BOTTOMLEFT", 22, 5)
    row.bar = bar

    -- what the enemy casts (see "What each enemy casts" below): a fill
    -- behind the whole row - a level under it, so the name and the health
    -- bar stay on top - and the spell with its icon at the right of the
    -- name's line. The grey over the fill is "cannot be interrupted".
    local cast = CreateFrame("StatusBar", nil, row)
    cast:SetAllPoints()
    cast:SetFrameLevel(math.max(0, row:GetFrameLevel() - 1))
    cast:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    cast:SetStatusBarColor(1, 0.55, 0.1, 0.9)
    cast:SetMinMaxValues(0, 1)
    local shield = cast:CreateTexture(nil, "OVERLAY")
    shield:SetAllPoints(cast:GetStatusBarTexture())
    shield:SetColorTexture(0.55, 0.55, 0.55, 1)
    shield:SetAlpha(0)
    cast.shield = shield
    cast:Hide()
    row.cast = cast
    local castIcon = row:CreateTexture(nil, "OVERLAY")
    castIcon:SetSize(CAST_ICON, CAST_ICON)
    castIcon:SetPoint("TOPRIGHT", -5, -2)
    castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    castIcon:Hide()
    row.castIcon = castIcon
    local castText = Text(row, 11)
    castText:SetPoint("RIGHT", castIcon, "LEFT", -3, 0)
    castText:SetWidth(CAST_TEXT)
    castText:SetJustifyH("RIGHT")
    castText:SetTextColor(1, 0.85, 0.4)
    castText:Hide()
    row.castText = castText

    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not self.unit then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(self.unit)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = row
end

-------------------------------------------------------------------
-- Your debuffs after each row
-------------------------------------------------------------------
local dotEntries, dotIDs = {}, {}
local dotsBuilt = false   -- the list was read and the rows carry their slots
local stale = {}          -- a nameplate token that changed hands: its containers read afresh

local function DotsOn()
    return DeckUIForeverOrbsDB.enemyList and DeckUIForeverOrbsDB.enemyDots ~= false and true or false
end
ns.EnemyDotsOn = DotsOn

-- never taller than a row: the rows stand 28 pixels apart
local function DotSize()
    return math.max(10, math.min(ROW_H, math.floor(DOT_ICON * (ns.DeviceDB().dotScale or 100) / 100 + 0.5)))
end

local function DotSlot(row, i)
    local s = row.dots[i]
    if s then return s end
    local size = DotSize()
    s = CreateFrame("Frame", nil, row)
    local auras = CreateFrame("AuraContainer", nil, s, "CustomAuraContainerTemplate")
    auras:SetAllPoints(s)
    auras:SetUnit(row.unit or "target")
    auras:AddAuraSlot("dot", "HARMFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = {} },
        initializeFrame = function(button)
            button:SetAllPoints(s)
            ns.AuraIconButton(button, size)
        end,
    })
    s.auras = auras
    row.dots[i] = s
    return s
end

-- your other debuffs on the enemy, after the listed ones
local function DotOthers(row)
    if row.dotOthers then return row.dotOthers end
    local size = DotSize()
    local auras = CreateFrame("AuraContainer", nil, row, "CustomAuraContainerTemplate")
    auras:SetUnit(row.unit or "target")
    auras:SetFlowLayoutAnchorPoint("LEFT")
    auras:SetFlowLayoutAxis(ns.FLOW.Horizontal)
    auras:SetFlowLayoutMaximumLineSize(DOT_OTHERS * (ROW_H + DOT_GAP))
    auras:SetFlowLayoutGrowthDirection(1, -1)
    auras:AddAuraGroup("others", "HARMFUL|PLAYER", {
        maxFrameCount = DOT_OTHERS,
        candidateFilters = { excludeSpellIDs = dotIDs },
        layout = { elementSpacing = DOT_GAP },
        initializeFrame = function(button)
            button:SetSize(size, size)
            ns.AuraIconButton(button, size)
        end,
    })
    row.dotOthers = auras
    return auras
end

-- sizes, places and the list on every row; plain frames, so in a fight too
local function ApplyDots()
    local on = DotsOn()
    if on and not dotsBuilt then
        if not (ns.DotRebuild and ns.RoundIcon) then return end
        dotsBuilt = true
    end
    if not dotsBuilt then return end
    if on then
        ns.DotRebuild()
        local list, ids = ns.DotEntries()
        dotEntries = list
        wipe(dotIDs)
        for id in pairs(ids or {}) do dotIDs[id] = true end
    end
    local size = DotSize()
    local step = size + DOT_GAP
    for _, row in ipairs(rows) do
        row.dots = row.dots or {}
        for i, e in ipairs(on and dotEntries or {}) do
            local s = DotSlot(row, i)
            s:SetSize(size, size)
            s:ClearAllPoints()
            s:SetPoint("LEFT", row, "RIGHT", 6 + (i - 1) * step, 0)
            pcall(s.auras.SetAuraSlotCandidateFilters, s.auras, "dot", { includeSpellIDs = e.ids or {} })
            pcall(s.auras.UpdateAllAuras, s.auras)
            s:Show()
        end
        for i = (on and #dotEntries or 0) + 1, #row.dots do row.dots[i]:Hide() end
        if on then
            local others = DotOthers(row)
            others:SetSize(DOT_OTHERS * step, size)
            others:ClearAllPoints()
            others:SetPoint("LEFT", row, "RIGHT", 6 + #dotEntries * step + (#dotEntries > 0 and 4 or 0), 0)
            pcall(others.SetAuraGroupCandidateFilters, others, "others", { excludeSpellIDs = dotIDs })
            pcall(others.UpdateAllAuras, others)
            others:Show()
        elseif row.dotOthers then
            row.dotOthers:Hide()
        end
        row.dotUnit = nil   -- Fill points the containers at the row's unit again
    end
    if ns.ApplyDotExclusion then ns.ApplyDotExclusion() end
end
ns.ApplyEnemyDots = ApplyDots

-- the row shows another enemy now, or its token changed hands
local function DotUnit(row, unit)
    if not (dotsBuilt and row.dots) then return end
    if row.dotUnit == unit and not stale[unit] then return end
    local fresh = row.dotUnit ~= unit
    row.dotUnit = unit
    for _, s in ipairs(row.dots) do
        if fresh then pcall(s.auras.SetUnit, s.auras, unit) else pcall(s.auras.UpdateAllAuras, s.auras) end
    end
    if row.dotOthers then
        if fresh then pcall(row.dotOthers.SetUnit, row.dotOthers, unit) else pcall(row.dotOthers.UpdateAllAuras, row.dotOthers) end
    end
end

-- the engine's icons away while the sample rows show, and back
local function DotsShown(row, shown)
    for _, s in ipairs(row.dots or {}) do s.auras:SetShown(shown) end
    if row.dotOthers then row.dotOthers:SetShown(shown and DotsOn()) end
end

-------------------------------------------------------------------
-- What each enemy casts
-------------------------------------------------------------------
-- Owner 2026-11-27, on what the closed combat log leaves us: "Warnung vor
-- gegnerischen Zaubern ... gleich in unsere Gegnerliste einbauen". While an
-- enemy of the list casts or channels, its row fills in orange from left to
-- right (a channel runs back) and the spell stands with its icon at the
-- right of the name's line; the enemy's name gives up that room meanwhile.
-- Grey instead of orange: the cast cannot be interrupted.
-- DeckUIForeverOrbsDB.enemyCasts (on), switched without a reload.
--
-- Secret values: the name of the cast can be tested for "is there one"
-- (oUF's castbar does the same); the times cannot be read for enemies, so
-- the engine fills the bar from a duration object (UnitCastingDuration,
-- StatusBar:SetTimerDuration), and "not interruptible" goes straight into
-- SetAlphaFromBoolean. The cast events make it instant; the list's poll
-- catches what an event missed (a row that got another enemy, a cast that
-- ended without a word).
-------------------------------------------------------------------
local CAST_EVENTS = {
    UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true,
    UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_DELAYED = true,
    UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_SPELLCAST_CHANNEL_UPDATE = true,
    UNIT_SPELLCAST_INTERRUPTIBLE = true, UNIT_SPELLCAST_NOT_INTERRUPTIBLE = true,
}

local function CastsOn()
    return DeckUIForeverOrbsDB.enemyCasts ~= false and UnitCastingDuration ~= nil and UnitChannelDuration ~= nil
        and Enum.StatusBarTimerDirection ~= nil and rows[1].cast.SetTimerDuration ~= nil
end

local function CastShown(row, shown)
    row.cast:SetShown(shown)
    row.castIcon:SetShown(shown)
    row.castText:SetShown(shown)
    -- the name ends before the spell, or at the row's edge again
    row.name:SetPoint("RIGHT", row, "RIGHT", shown and -(5 + CAST_ICON + 3 + CAST_TEXT + 4) or -6, 0)
end

local function CastHide(row)
    row.casting = false
    CastShown(row, false)
end

local function CastRefresh(row)
    local unit = row.unit
    row.castUnit = unit
    if not (unit and CastsOn()) then CastHide(row) return end
    local direction = Enum.StatusBarTimerDirection.ElapsedTime
    local duration
    local name, text, texture, _, _, _, _, notInterruptible = UnitCastingInfo(unit)
    if name then
        duration = UnitCastingDuration(unit)
    else
        name, text, texture, _, _, _, notInterruptible = UnitChannelInfo(unit)
        if name then
            duration = UnitChannelDuration(unit)
            direction = Enum.StatusBarTimerDirection.RemainingTime
        end
    end
    if not (name and duration) then CastHide(row) return end
    if not pcall(row.cast.SetTimerDuration, row.cast, duration, nil, direction) then CastHide(row) return end
    row.casting = true
    if not pcall(row.cast.shield.SetAlphaFromBoolean, row.cast.shield, notInterruptible, 1, 0) then
        row.cast.shield:SetAlpha(0)
    end
    row.castIcon:SetTexture(texture)
    row.castText:SetText(text)
    CastShown(row, true)
end

-- from the list's poll: another enemy behind the row, or a cast that began
-- or ended without its event reaching us
local function CastUnit(row, unit)
    local now = CastsOn() and (UnitCastingInfo(unit) or UnitChannelInfo(unit)) and true or false
    if row.castUnit ~= unit or stale[unit] or now ~= (row.casting or false) then CastRefresh(row) end
end

-- the option was switched: every row reads afresh on the next poll
function ns.ApplyEnemyCasts()
    for _, row in ipairs(rows) do
        row.castUnit = nil
        if not row.unit then CastHide(row) end
    end
end

local function Fill(row, unit)
    row.unit = unit
    DotUnit(row, unit)
    CastUnit(row, unit)
    row.name:SetText(UnitName(unit))
    row.bar:SetMinMaxValues(0, UnitHealthMax(unit))
    row.bar:SetValue(UnitHealth(unit))
    local c = Ask(UnitIsTapDenied(unit)) and TAPPED
        or Ask(UnitReaction(unit, "player")) == 4 and NEUTRAL or HOSTILE
    row.bar:SetStatusBarColor(c[1], c[2], c[3])
    row.aggro:SetAlphaFromBoolean(UnitIsUnit(unit .. "target", "player"), 1, 0)
    row.lit:SetAlphaFromBoolean(UnitIsUnit(unit, "target"), 1, 0)
    -- raid marker, then the rank diamond (rankmark.lua), then the name
    local x = 22
    local index = Ask(GetRaidTargetIndex(unit))
    if index then
        SetRaidTargetIconTexture(row.marker, index)
        row.marker:Show()
        x = x + 16
    else
        row.marker:Hide()
    end
    row.rank:ClearAllPoints()
    if row.rank:SetRank(D.UnitRank(unit)) then
        local w = row.rank:GetWidth()
        row.rank:SetPoint("CENTER", row, "TOPLEFT", x + w / 2, -9)
        x = x + w + 4
    end
    row.name:SetPoint("TOPLEFT", x, -3)
    row:Show()
end

-------------------------------------------------------------------
-- Which enemies, in the order they joined the fight
-------------------------------------------------------------------
local joined = {}     -- nameplate token -> order it entered the list
local counter = 0
local list = {}
local preview = false

local function ByJoin(a, b) return joined[a] < joined[b] end

local function Update()
    if preview then return end
    wipe(list)
    for i = 1, 40 do
        local unit = "nameplate" .. i
        if UnitExists(unit) and Engaged(unit) then
            if not joined[unit] then
                counter = counter + 1
                joined[unit] = counter
            end
            list[#list + 1] = unit
        else
            joined[unit] = nil
        end
    end
    table.sort(list, ByJoin)
    for i, row in ipairs(rows) do
        if list[i] then Fill(row, list[i]) else row.unit = nil; row.castUnit = nil; row:Hide() end
    end
    wipe(stale)
end

local driver = CreateFrame("Frame")
local elapsed = 0
local function Tick(_, dt)
    elapsed = elapsed + dt
    if elapsed < POLL then return end
    elapsed = 0
    Update()
end
-- a plate given to another unit keeps its token: start that one afresh
-- a new target lights at once, not on the next poll
local LIST_EVENTS = { ACTIVE_TALENT_GROUP_CHANGED = true, PLAYER_TALENT_UPDATE = true, SPELLS_CHANGED = true }
driver:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_TARGET_CHANGED" then
        Update()
    elseif CAST_EVENTS[event] then
        -- these come for every unit; only a nameplate token has a row
        if preview or type(unit) ~= "string" then return end
        for _, row in ipairs(rows) do
            if row.unit == unit and row:IsShown() then CastRefresh(row) end
        end
    elseif LIST_EVENTS[event] then
        ApplyDots()   -- a new spell or rank: the slots' list
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if unit then stale[unit] = true end
    elseif unit then
        joined[unit] = nil
        stale[unit] = true
    end
end)

local function ShowPreview(on)
    preview = on
    for _, row in ipairs(rows) do
        DotsShown(row, not on)
        row.castUnit = nil
        CastHide(row)
    end
    if not on then
        Update()
        return
    end
    for i, row in ipairs(rows) do
        if i <= 3 then
            row.unit = nil
            if i == 1 and DeckUIForeverOrbsDB.enemyCasts ~= false then
                -- a sample cast, six tenths done
                row.cast:SetValue(0.6)
                row.cast.shield:SetAlpha(0)
                row.castIcon:SetTexture("Interface\\Icons\\Spell_Shadow_ShadowBolt")
                row.castText:SetText("Shadow Bolt")
                CastShown(row, true)
            end
            row.name:SetText("Enemy " .. i)
            row.bar:SetMinMaxValues(0, 100)
            row.bar:SetValue(100 - i * 25)
            row.bar:SetStatusBarColor(HOSTILE[1], HOSTILE[2], HOSTILE[3])
            row.aggro:SetAlpha(i == 1 and 1 or 0)
            row.lit:SetAlpha(i == 2 and 1 or 0)
            row.marker:Hide()
            row.rank:Hide()
            row.name:SetPoint("TOPLEFT", 22, -3)
            row:Show()
        else
            row:Hide()
        end
    end
end

function ns.SetEnemyList(on)
    DeckUIForeverOrbsDB.enemyList = on and true or false
    if on then
        for _, e in ipairs({ "NAME_PLATE_UNIT_REMOVED", "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED",
                             "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED" }) do
            if not C_EventUtils or C_EventUtils.IsEventValid(e) then driver:RegisterEvent(e) end
        end
        for e in pairs(CAST_EVENTS) do
            if not C_EventUtils or C_EventUtils.IsEventValid(e) then driver:RegisterEvent(e) end
        end
        driver:SetScript("OnUpdate", Tick)
        holder:Show()
        ApplyDots()
        Update()
    else
        driver:UnregisterAllEvents()
        driver:SetScript("OnUpdate", nil)
        wipe(joined)
        holder:Hide()
        if ns.ApplyDotExclusion then ns.ApplyDotExclusion() end   -- the target frame gets its icons back
    end
end

oUF:Factory(function()
    D.MakeMovable(holder, "Enemy list", DeckUIForeverOrbsDB)
    ns.SetEnemyList(DeckUIForeverOrbsDB.enemyList)
    -- the debuff window is gone (2026-11-26): whoever had it on without the
    -- enemy list is told once where the debuffs live now
    if DeckUIForeverOrbsDB.dotTracker and not DeckUIForeverOrbsDB.enemyList and not DeckUIForeverOrbsDB.dotWindowGone then
        DeckUIForeverOrbsDB.dotWindowGone = true
        print("DeckUIForever: the debuff window has moved onto the enemy list. Switch on \"Enemy list\" under /df, Frames, Enemies and bosses - every enemy in the fight then shows your debuffs.")
    end
    -- unlocked, three sample rows show where the list sits
    D.OnUnlock(function(state, only)
        if only and not only["Enemy list"] then state = false end
        ShowPreview(state and DeckUIForeverOrbsDB.enemyList and true or false)
    end)
end)

-- /orbs enemies: what the filter sees for every nameplate unit - which
-- answers are plain, which secret - for when an enemy is missing or extra
local function Show(v)
    if Secret(v) then return "secret" end
    return tostring(v)
end

function ns.EnemyDebug()
    print(("DeckUIForever enemy list: %s, %d in the list, raid %s; your debuffs on the rows %s (%d listed, icon %d px); enemy casts %s (option %s)."):format(
        DeckUIForeverOrbsDB.enemyList and "on" or "off", #list, tostring(IsInRaid()),
        DotsOn() and "on" or "off", #dotEntries, DotSize(),
        CastsOn() and "on" or "off", DeckUIForeverOrbsDB.enemyCasts ~= false and "on" or "off"))
    for i = 1, 40 do
        local unit = "nameplate" .. i
        if UnitExists(unit) then
            print(("  %s: attackable %s, dead %s, combat %s, threat %s, listed %s"):format(unit,
                Show(UnitCanAttack("player", unit)), Show(UnitIsDead(unit)),
                Show(UnitAffectingCombat(unit)), Show(UnitThreatSituation("player", unit)),
                tostring(joined[unit] ~= nil)))
            local cast, _, _, castStart = UnitCastingInfo(unit)
            local channel = UnitChannelInfo(unit)
            if cast or channel then
                print(("    casts %s, channels %s, start time %s, duration object %s"):format(Show(cast), Show(channel),
                    Show(castStart), tostring((UnitCastingDuration and (UnitCastingDuration(unit) or UnitChannelDuration(unit))) ~= nil)))
            end
        end
    end
end
