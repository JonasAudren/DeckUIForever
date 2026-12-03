local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- The window: header with tabs, the Overview page, the footer
-------------------------------------------------------------------
-- Laid out after the owner's screenshot (2026-12-02): a portrait and
-- "Level 38 Gnome Mage" over five tabs, Me / Target / Refresh at the
-- right; on the Overview four big tiles, then three columns of two
-- boxes each with gold headings and banded rows, the session's gains in
-- green before the value; at the foot the sky switch, the inspect switch
-- and the emote line. Drawn in DeckUIForever's way - textures and
-- fonts of our own, nothing of Blizzard's art - on a night-blue fill
-- with a thin gold edge. The other tabs are pages.lua's.
-------------------------------------------------------------------
local W, H = 920, 600
local GOLD = { 1, 0.82, 0 }
local EDGE = { 0.72, 0.58, 0.28 }
local GREEN = { 0.35, 1, 0.35 }
local PAD = 16

ns.GOLD, ns.GREEN = GOLD, GREEN

local win = CreateFrame("Frame", "DeckStatsWindow", UIParent)
win:SetSize(W, H)
win:SetFrameStrata("HIGH")
win:SetToplevel(true)
win:EnableMouse(true)
win:SetClampedToScreen(true)
win.defaultPoint = { "CENTER", UIParent, "CENTER", 0, 30 }
win:SetPoint(unpack(win.defaultPoint))
win:Hide()
tinsert(UISpecialFrames, "DeckStatsWindow")
ns.win = win

-------------------------------------------------------------------
-- Small makers, shared with pages.lua
-------------------------------------------------------------------
local function Font(parent, size, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(D.FONT, size, "OUTLINE")
    fs:SetWordWrap(false)
    return fs
end
ns.Font = Font

local function Line(parent, r, g, b, a, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:SetColorTexture(r, g, b, a or 1)
    return t
end
ns.Line = Line

-- a thin gold frame around a region
local function Edge(frame, inset, alpha)
    inset = inset or 0
    for _, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
                         { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = Line(frame, EDGE[1], EDGE[2], EDGE[3], alpha or 1)
        local x = (p[1]:find("LEFT") and inset or -inset)
        local y = (p[1]:find("TOP") and -inset or inset)
        t:SetPoint(p[1], x, y)
        local x2 = (p[2]:find("LEFT") and inset or -inset)
        local y2 = (p[2]:find("TOP") and -inset or inset)
        t:SetPoint(p[2], x2, y2)
        if p[3] then t:SetHeight(1) else t:SetWidth(1) end
    end
end
ns.Edge = Edge

-- a flat text button with a gold edge (Me, Target, Refresh, the footer)
local function TextButton(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 22)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.07, 0.14, 0.9)
    b.bg = bg
    Edge(b, 0, 0.8)
    b.text = Font(b, 12)
    b.text:SetPoint("CENTER")
    b.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    b.text:SetText(text)
    b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
    b:SetScript("OnClick", onClick)
    function b:SetActive(on)
        self.bg:SetColorTexture(on and 0.28 or 0.05, on and 0.22 or 0.07, on and 0.08 or 0.14, 0.9)
    end
    return b
end
ns.TextButton = TextButton

-- an icon trimmed of its border, with a thin dark edge
local function Icon(parent, size, path)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetTexture(path)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local edge = parent:CreateTexture(nil, "BORDER")
    edge:SetColorTexture(0, 0, 0, 1)
    edge:SetPoint("TOPLEFT", t, -1, 1)
    edge:SetPoint("BOTTOMRIGHT", t, 1, -1)
    return t
end
ns.Icon = Icon

-------------------------------------------------------------------
-- The fill: night, day or plain ("Sky" in the footer)
-------------------------------------------------------------------
local sky = win:CreateTexture(nil, "BACKGROUND", nil, -8)
sky:SetAllPoints()
local SKIES = {
    night = { { 0.02, 0.03, 0.07 }, { 0.07, 0.11, 0.22 } },
    day   = { { 0.06, 0.09, 0.15 }, { 0.20, 0.32, 0.50 } },
    plain = { { 0.05, 0.05, 0.05 }, { 0.05, 0.05, 0.05 } },
}
ns.SKY_ORDER = { "night", "day", "plain" }
ns.SKY_NAMES = { night = "Night", day = "Day", plain = "Plain" }

local function ApplySky()
    local s = SKIES[DeckUIForeverStatsDB and DeckUIForeverStatsDB.sky] or SKIES.night
    sky:SetColorTexture(1, 1, 1, 0.96)
    local ok = CreateColor and pcall(sky.SetGradient, sky, "VERTICAL",
        CreateColor(s[1][1], s[1][2], s[1][3], 0.96), CreateColor(s[2][1], s[2][2], s[2][3], 0.96))
    if not ok then sky:SetColorTexture(s[2][1], s[2][2], s[2][3], 0.96) end
end
ns.ApplySky = ApplySky

Edge(win, 0)
Edge(win, 4, 0.45)

-------------------------------------------------------------------
-- Header: portrait, who, tabs, Me / Target / Refresh
-------------------------------------------------------------------
local ring = win:CreateTexture(nil, "ARTWORK", nil, 1)
ring:SetSize(60, 60)
ring:SetPoint("TOPLEFT", PAD - 2, -10)
ring:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 1)
local portrait = win:CreateTexture(nil, "ARTWORK", nil, 2)
portrait:SetSize(54, 54)
portrait:SetPoint("CENTER", ring)
do
    for _, t in ipairs({ ring, portrait }) do
        local m = win:CreateMaskTexture()
        m:SetTexture(D.MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetAllPoints(t)
        t:AddMaskTexture(m)
    end
end

local who = Font(win, 15)
who:SetPoint("TOPLEFT", ring, "TOPRIGHT", 12, -4)

local compareNote = Font(win, 11)
compareNote:SetPoint("LEFT", who, "RIGHT", 10, 0)
compareNote:SetTextColor(0.6, 0.6, 0.6)

local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)

local meBtn, targetBtn
local refreshBtn = TextButton(win, "Refresh", 76, 22, function()
    ns.Snapshot()
    if ns.other and ns.other.unit and UnitExists(ns.other.unit) then
        ns.Compare(ns.other.unit)
    end
    ns.Refresh()
end)
refreshBtn:SetPoint("TOPRIGHT", -34, -14)
targetBtn = TextButton(win, "Target", 76, 22, function()
    ns.Compare("target")
end)
targetBtn:SetPoint("RIGHT", refreshBtn, "LEFT", -6, 0)
meBtn = TextButton(win, "Me", 56, 22, function() ns.CompareMe() end)
meBtn:SetPoint("RIGHT", targetBtn, "LEFT", -6, 0)

-- the tabs: gold words, the chosen one underlined
local TABS = {
    { key = "overview", title = "Overview" },
    { key = "raids",    title = "Dungeons & Raids" },
    { key = "pvp",      title = "PvP" },
    { key = "skills",   title = "Skills" },
    { key = "chars",    title = "Characters" },
    { key = "week",     title = "This week" },   -- the Week module's table (week.lua)
}
local tabs, current = {}, "overview"
ns.pages = {}

local body = CreateFrame("Frame", nil, win)
body:SetPoint("TOPLEFT", PAD, -84)
body:SetPoint("BOTTOMRIGHT", -PAD, 42)
ns.body = body
local BW = W - 2 * PAD

local tabLine = Line(win, EDGE[1], EDGE[2], EDGE[3], 0.5)
tabLine:SetPoint("TOPLEFT", PAD, -78)
tabLine:SetPoint("TOPRIGHT", -PAD, -78)
tabLine:SetHeight(1)

local function SelectTab(key)
    current = key
    for _, t in ipairs(tabs) do
        local on = t.key == key
        t.text:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3])
        t.under:SetShown(on)
    end
    for k, page in pairs(ns.pages) do page:SetShown(k == key) end
    if ns.pages[key] and ns.pages[key].Refresh then ns.pages[key]:Refresh() end
end
ns.SelectTab = SelectTab
function ns.CurrentTab() return current end

do
    local x = 0
    for _, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, win)
        b.key = t.key
        b.text = Font(b, 14)
        b.text:SetPoint("CENTER")
        b.text:SetText(t.title)
        b:SetSize(b.text:GetStringWidth() + 20, 24)
        b:SetPoint("TOPLEFT", ring, "TOPRIGHT", 2 + x, -30)
        x = x + b:GetWidth() + 6
        b.under = Line(b, GOLD[1], GOLD[2], GOLD[3], 1, "ARTWORK")
        b.under:SetPoint("BOTTOMLEFT", 6, 0)
        b.under:SetPoint("BOTTOMRIGHT", -6, 0)
        b.under:SetHeight(2)
        b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
        b:SetScript("OnClick", function() SelectTab(t.key) end)
        tabs[#tabs + 1] = b
    end
end

-- a page of the body; pages.lua makes the others through this
function ns.NewPage(key)
    local p = CreateFrame("Frame", nil, body)
    p:SetAllPoints()
    p:Hide()
    ns.pages[key] = p
    return p
end

-------------------------------------------------------------------
-- The Overview page
-------------------------------------------------------------------
local over = ns.NewPage("overview")

local function Other() return ns.other ~= nil end

-- a value with its gain this session (none while comparing)
local function Fill(valueFS, deltaFS, key)
    local other = Other()
    local v = ns.Value(key, other)
    valueFS:SetText(ns.Text(key, v))
    if deltaFS then
        local d = (not other) and ns.Delta(key, v)
        deltaFS:SetText(d and ("+" .. ns.Text(key, d)) or "")
    end
    return v
end

-- the four tiles
local tiles = {}
do
    local tw = BW / 4
    for i, def in ipairs(ns.TILES) do
        local t = CreateFrame("Frame", nil, over)
        t:SetSize(tw - 8, 56)
        t:SetPoint("TOPLEFT", (i - 1) * tw, -2)
        t.icon = Icon(t, 44, def.icon)
        t.icon:SetPoint("LEFT", 2, 0)
        t.label = Font(t, 13)
        t.label:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 10, 3)
        t.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        t.label:SetText(ns.STATS[def.key].label)
        t.value = Font(t, 22)
        t.value:SetPoint("TOPLEFT", t.label, "BOTTOMLEFT", 0, -2)
        t.delta = Font(t, 13)
        t.delta:SetPoint("BOTTOMLEFT", t.value, "BOTTOMRIGHT", 6, 2)
        t.delta:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
        t.sub = Font(t, 11)
        t.sub:SetPoint("TOPLEFT", t.value, "BOTTOMLEFT", 0, -2)
        t.sub:SetTextColor(0.75, 0.75, 0.75)
        t.def = def
        t:EnableMouse(true)
        t:SetScript("OnEnter", function(self) ns.StatTip(self, def.key) end)
        t:SetScript("OnLeave", GameTooltip_Hide)
        tiles[i] = t
    end
end

-- the statistic behind a row, on mouse-over
function ns.StatTip(owner, key)
    local r = ns.Resolve(key)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(ns.STATS[key].label)
    if #r.ids == 0 then
        GameTooltip:AddLine("The game has no such statistic here.", 0.7, 0.7, 0.7, true)
    else
        for _, id in ipairs(r.ids) do
            local info = ns.index[id]
            GameTooltip:AddDoubleLine(info and info.name or ("Statistic " .. id),
                tostring(ns.RawById(id, Other()) or "--"), 1, 1, 1, 1, 1, 1)
        end
    end
    if Other() then
        GameTooltip:AddDoubleLine("You", ns.Text(key, ns.Value(key)), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
    end
    GameTooltip:Show()
end

-- the boxes
local ROW_H = 19
local sections = {}
local GAP = 20
local CW = (BW - 2 * GAP) / 3

local function NewRow(parent, y, band)
    local r = CreateFrame("Frame", nil, parent)
    r:SetPoint("TOPLEFT", 0, y)
    r:SetSize(CW, ROW_H)
    if band then
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, 0.045)
    end
    r.label = Font(r, 12)
    r.label:SetPoint("LEFT", 8, 0)
    r.label:SetTextColor(0.9, 0.9, 0.9)
    r.value = Font(r, 12)
    r.value:SetPoint("RIGHT", -6, 0)
    r.value:SetJustifyH("RIGHT")
    r.delta = Font(r, 12)
    r.delta:SetPoint("RIGHT", r.value, "LEFT", -10, 0)
    r.delta:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
    r:EnableMouse(true)
    r:SetScript("OnLeave", GameTooltip_Hide)
    return r
end

local function Heading(parent, y, title, icon)
    local h = CreateFrame("Frame", nil, parent)
    h:SetPoint("TOPLEFT", 0, y)
    h:SetSize(CW, 24)
    h.icon = Icon(h, 20, icon)
    h.icon:SetPoint("LEFT", 2, 0)
    h.text = Font(h, 15)
    h.text:SetPoint("LEFT", h.icon, "RIGHT", 8, 0)
    h.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    h.text:SetText(title)
    local u = Line(h, EDGE[1], EDGE[2], EDGE[3], 0.6)
    u:SetPoint("BOTTOMLEFT", 0, -2)
    u:SetPoint("BOTTOMRIGHT", 0, -2)
    u:SetHeight(1)
    return h
end

-- professions: name, "300 / 300", a thin bar under it
local profRows = {}
local function ProfRow(parent, y, band)
    local r = NewRow(parent, y, band)
    r:SetHeight(ROW_H + 3)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    r.icon:SetPoint("LEFT", r, "LEFT", 6, 1)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.label:ClearAllPoints()
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.bar = CreateFrame("StatusBar", nil, r)
    r.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    r.bar:SetStatusBarColor(GOLD[1], GOLD[2] * 0.9, 0.1, 0.9)
    r.bar:SetPoint("BOTTOMLEFT", 6, 0)
    r.bar:SetPoint("BOTTOMRIGHT", -6, 0)
    r.bar:SetHeight(3)
    local track = r.bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0, 0, 0, 0.6)
    return r
end

do
    local top = -70
    for col, boxes in ipairs(ns.SECTIONS) do
        local x = (col - 1) * (CW + GAP)
        local column = CreateFrame("Frame", nil, over)
        column:SetPoint("TOPLEFT", x, top)
        column:SetSize(CW, 400)
        local y = 0
        for _, box in ipairs(boxes) do
            Heading(column, y, box.title, box.icon)
            y = y - 28
            if box.professions then
                for i = 1, 6 do
                    profRows[i] = ProfRow(column, y, i % 2 == 1)
                    y = y - (ROW_H + 3)
                end
            else
                local rows = {}
                for i, key in ipairs(box.rows) do
                    local r = NewRow(column, y, i % 2 == 1)
                    r.key = key
                    r.label:SetText(ns.STATS[key].label)
                    r:SetScript("OnEnter", function(self) ns.StatTip(self, self.key) end)
                    rows[i] = r
                    y = y - ROW_H
                end
                sections[#sections + 1] = rows
            end
            y = y - 14
        end
    end
end

-------------------------------------------------------------------
-- Professions: the game's two main ones and the three secondary
-------------------------------------------------------------------
function ns.Professions()
    local list = {}
    if GetProfessions and GetProfessionInfo then
        local ok, a, b, c, d, e = pcall(GetProfessions)
        if ok then
            for _, idx in ipairs({ a, b, c, d, e }) do
                if idx then
                    local name, icon, rank, max = GetProfessionInfo(idx)
                    if name then list[#list + 1] = { name = name, icon = icon, rank = rank or 0, max = max or 0 } end
                end
            end
        end
    end
    if #list == 0 and GetNumSkillLines and GetSkillLineInfo then
        -- Classic's skill list: the headers say which lines are professions
        local section
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank, _, _, max = GetSkillLineInfo(i)
            if header then
                section = name
            elseif name and section and (section == TRADE_SKILLS or section == SECONDARY_SKILLS
                    or section == "Professions" or section == "Secondary Skills") then
                list[#list + 1] = { name = name, rank = rank or 0, max = max or 0 }
            end
        end
    end
    return list
end

local function FillProfessions()
    local other = Other()
    local list = other and {} or ns.Professions()
    for i, r in ipairs(profRows) do
        local p = list[i]
        if p then
            r:Show()
            r.icon:SetTexture(p.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.icon:Show()
            r.label:SetText(p.name)
            r.value:SetText(("%d / %d"):format(p.rank, p.max))
            r.bar:SetMinMaxValues(0, math.max(p.max, 1))
            r.bar:SetValue(p.rank)
            r.bar:Show()
        elseif i == 1 then
            r:Show()
            r.icon:Hide()
            r.label:SetText(other and "|cff888888Not shown for other players|r" or "|cff888888No professions yet|r")
            r.value:SetText("")
            r.bar:Hide()
        else
            r:Hide()
        end
    end
end

function over:Refresh()
    local other = Other()
    for _, t in ipairs(tiles) do
        Fill(t.value, t.delta, t.def.key)
        local sv = ns.Value(t.def.sub, other)
        t.sub:SetText(t.def.subText:format(ns.Text(t.def.sub, sv)))
    end
    for _, rows in ipairs(sections) do
        for _, r in ipairs(rows) do
            Fill(r.value, r.delta, r.key)
            if r.key == "bgWon" then
                -- "13 of 45" as the screenshot has it
                local played = ns.Value("bgPlayed", other)
                local won = ns.Value("bgWon", other)
                if won and played then r.value:SetText(("%s of %s"):format(ns.Number(won), ns.Number(played))) end
            end
        end
    end
    FillProfessions()
end

-------------------------------------------------------------------
-- Footer: sky, inspect, the emote line
-------------------------------------------------------------------
local skyBtn, inspectBtn
skyBtn = TextButton(win, "", 110, 24, function()
    local db = DeckUIForeverStatsDB
    local order, nxt = ns.SKY_ORDER, 1
    for i, k in ipairs(order) do if k == db.sky then nxt = i % #order + 1 end end
    db.sky = order[nxt]
    ApplySky()
    ns.UpdateFooter()
end)
skyBtn:SetPoint("BOTTOMLEFT", PAD + 20, 12)
inspectBtn = TextButton(win, "", 150, 24, function()
    DeckUIForeverStatsDB.withInspect = not DeckUIForeverStatsDB.withInspect
    ns.UpdateFooter()
end)
inspectBtn:SetPoint("LEFT", skyBtn, "RIGHT", 10, 0)
inspectBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("With Inspect")
    GameTooltip:AddLine("On: when you inspect a player, this window opens with their statistics.", 1, 1, 1, true)
    GameTooltip:Show()
end)
inspectBtn:SetScript("OnLeave", GameTooltip_Hide)

local emotes = Font(win, 12)
emotes:SetPoint("LEFT", inspectBtn, "RIGHT", 24, 0)
emotes:SetPoint("RIGHT", -PAD - 10, 0)
emotes:SetJustifyH("LEFT")
emotes:SetTextColor(0.85, 0.85, 0.85)

function ns.UpdateFooter()
    local db = DeckUIForeverStatsDB
    if not db then return end
    skyBtn.text:SetText("Sky: |cffffffff" .. (ns.SKY_NAMES[db.sky] or "Night") .. "|r")
    inspectBtn.text:SetText("With Inspect: |cffffffff" .. (db.withInspect and "On" or "Off") .. "|r")
    local parts, other = {}, Other()
    for _, key in ipairs(ns.EMOTES) do
        local v = ns.Value(key, other)
        if v then parts[#parts + 1] = ns.Number(v) .. " " .. ns.STATS[key].label end
    end
    emotes:SetText(table.concat(parts, "  ·  "))
end

-------------------------------------------------------------------
-- Header text, refresh, show
-------------------------------------------------------------------
local function ClassColor(classFile)
    local c = classFile and (C_ClassColor and C_ClassColor.GetClassColor(classFile) or RAID_CLASS_COLORS[classFile])
    return c and c:GenerateHexColor() or "ffffffff"
end

local function UpdateHeader()
    local o = ns.other
    if o then
        if o.unit and UnitExists(o.unit) and D.Ask(UnitGUID(o.unit)) == o.guid then
            SetPortraitTexture(portrait, o.unit)
        else
            portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
        who:SetText(("Level %s %s |c%s%s|r  -  %s"):format(tostring(o.level or "?"), o.race or "",
            ClassColor(o.classFile), o.class or "", o.name or "?"))
        compareNote:SetText("their statistics; hover a row for yours")
    else
        SetPortraitTexture(portrait, "player")
        local _, classFile = UnitClass("player")
        who:SetText(("Level %d %s |c%s%s|r"):format(UnitLevel("player"), UnitRace("player") or "",
            ClassColor(classFile), (UnitClass("player"))))
        compareNote:SetText("")
    end
    meBtn:SetActive(not o)
    targetBtn:SetActive(o ~= nil)
end

function ns.Refresh()
    if ns.UpdateButton then ns.UpdateButton() end
    if not win:IsShown() or not DeckUIForeverStatsDB then return end
    UpdateHeader()
    ns.UpdateFooter()
    local page = ns.pages[current]
    if page and page.Refresh then page:Refresh() end
end

win:SetScript("OnShow", function()
    ApplySky()
    ns.Walk()
    ns.Snapshot()
    SelectTab(current)
    ns.Refresh()
end)
win:SetScript("OnHide", function()
    -- the comparison ends with the window
    if ns.other or ns.pending then ns.CompareMe() end
end)
if D.GamepadWindow then D.GamepadWindow(win, { close = close }) end

function ns.Toggle()
    win:SetShown(not win:IsShown())
end
function ns.Show()
    if win:IsShown() then ns.Refresh() else win:Show() end
end

-------------------------------------------------------------------
-- Dock button, position
-------------------------------------------------------------------
function ns.UpdateButton()
    if D.DockUpdate then D.DockUpdate() end
end

if D.DockButton then
    D.DockButton("stats", {
        order = 5,
        icon = "Interface\\Icons\\INV_Misc_Book_11",
        title = "Statistics",
        tip = function()
            local kills = ns.Value("kills")
            return { kills and ("Creatures killed: " .. ns.Number(kills)) or "Your character's statistics",
                "Click: open the statistics" }
        end,
        onClick = function() ns.Toggle() end,
        available = function() return DeckUIForeverStatsDB == nil or DeckUIForeverStatsDB.showButton ~= false end,
    })
end

function ns.InitWindow()
    D.MakeMovable(win, "Stats", DeckUIForeverStatsDB)
    D.MakeDraggable(win)
    ns.UpdateButton()
end
