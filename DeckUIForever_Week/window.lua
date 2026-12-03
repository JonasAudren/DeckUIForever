local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- The window: every character in one table
-------------------------------------------------------------------
-- Reworked 2026-10-02 (the owner: one character at a time behind six tabs
-- was too much clicking, and plain text lines read like a list): one row
-- per character with the week in columns - vault, keystone, hunts, delves,
-- knowledge, weekly quests. A click on a row unfolds that character's
-- details in two columns below it; the character being played starts
-- unfolded. A right click on another character forgets it, a right click
-- on a weekly quest hides it. DeckUIForever's look: dark fill, thin edge, gold
-- headings. Dragged by its frame like the bag window.
-------------------------------------------------------------------
local W, H = 720, 480
local ROW, CHAR_ROW = 17, 22
local GOLD = { 1, 0.82, 0 }
local GREEN, GREY = "|cff33ff33", "|cff888888"
local PAD = 6

-- the table's columns: key, heading, width, explanation on mouse-over
-- (view_forever.lua); name first, weekly quests last.
local COLS = ns.COLS

local win = CreateFrame("Frame", "DeckWeekWindow", UIParent)
win:SetSize(W, H)
win:SetFrameStrata("HIGH")
win:SetToplevel(true)
win:EnableMouse(true)
win:SetClampedToScreen(true)
win.defaultPoint = { "CENTER", UIParent, "CENTER", 0, 40 }
win:SetPoint(unpack(win.defaultPoint))
win:Hide()
tinsert(UISpecialFrames, "DeckWeekWindow")

do  -- a fill and four one-pixel lines, anchored only
    local bg = win:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
    for _, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
                         { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = win:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0.3, 0.3, 0.3, 1)
        t:SetPoint(p[1])
        t:SetPoint(p[2])
        if p[3] then t:SetHeight(1) else t:SetWidth(1) end
    end
end

local title = win:CreateFontString(nil, "OVERLAY")
title:SetFont(D.FONT, 15, "OUTLINE")
title:SetPoint("TOPLEFT", 14, -12)
title:SetText("This week")

local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)

-- The table with its headings and the reset line sit on a sheet of their
-- own: the Stats module shows the sheet as its tab "This week" (owner
-- 2026-12-03: "die weekly Seite ins Stat Modul integrieren"), this window
-- only while the Stats module is not loaded. D.WeekSheet moves it.
local sheet = CreateFrame("Frame", nil, win)
local SHEET_W = W - 24
local function SheetInWindow()
    sheet:ClearAllPoints()
    sheet:SetPoint("TOPLEFT", 12, -14)
    sheet:SetPoint("BOTTOMRIGHT", -12, 12)
end
SheetInWindow()

local resetText = sheet:CreateFontString(nil, "OVERLAY")
resetText:SetFont(D.FONT, 12, "OUTLINE")
resetText:SetPoint("TOPRIGHT", -22, 0)
resetText:SetTextColor(0.7, 0.7, 0.7)

-- the column headings, each with its explanation
local header = CreateFrame("Frame", nil, sheet)
header:SetPoint("TOPLEFT", 0, -26)
header:SetSize(W - 44, 18)
do
    local x = PAD
    for _, col in ipairs(COLS) do
        local cell = CreateFrame("Frame", nil, header)
        cell:SetPoint("LEFT", x, 0)
        cell:SetSize(col.w, 18)
        local text = cell:CreateFontString(nil, "OVERLAY")
        text:SetFont(D.FONT, 11, "OUTLINE")
        text:SetAllPoints()
        text:SetJustifyH(col.key == "name" and "LEFT" or "CENTER")
        text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        text:SetText(col.title)
        if col.tip then
            cell:EnableMouse(true)
            cell:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(col.title)
                GameTooltip:AddLine(col.tip, 1, 1, 1, true)
                GameTooltip:Show()
            end)
            cell:SetScript("OnLeave", GameTooltip_Hide)
        end
        col.x = x
        x = x + col.w
    end
    local line = header:CreateTexture(nil, "BORDER")
    line:SetColorTexture(0.3, 0.3, 0.3, 1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
end

-- the scrolling content
local scroll = CreateFrame("ScrollFrame", "DeckWeekScroll", sheet, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 0, -48)
scroll:SetPoint("BOTTOMRIGHT", -20, 0)
local content = CreateFrame("Frame", nil, scroll)
local CW = W - 44
content:SetSize(CW, 10)
scroll:SetScrollChild(content)

-------------------------------------------------------------------
-- Pools: character rows, detail lines, detail backgrounds
-------------------------------------------------------------------
local charRows, lines, panels = {}, {}, {}
local usedChars, usedLines, usedPanels = 0, 0, 0

local function NewCharRow()
    usedChars = usedChars + 1
    local r = charRows[usedChars]
    if not r then
        r = CreateFrame("Button", nil, content)
        r:SetSize(CW, CHAR_ROW)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetAllPoints()
        r.cells = {}
        for i, col in ipairs(COLS) do
            local fs = r:CreateFontString(nil, "OVERLAY")
            fs:SetFont(D.FONT, 12, "OUTLINE")
            fs:SetPoint("LEFT", col.x, 0)
            fs:SetWidth(col.w)
            fs:SetJustifyH(col.key == "name" and "LEFT" or "CENTER")
            fs:SetWordWrap(false)
            r.cells[col.key] = fs
        end
        r:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
        charRows[usedChars] = r
    end
    r:Show()
    return r
end

local function NewLine()
    usedLines = usedLines + 1
    local r = lines[usedLines]
    if not r then
        r = CreateFrame("Button", nil, content)
        r:SetHeight(ROW)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r.left = r:CreateFontString(nil, "OVERLAY")
        r.left:SetFont(D.FONT, 12, "OUTLINE")
        r.left:SetPoint("LEFT", 4, 0)
        r.left:SetJustifyH("LEFT")
        r.left:SetWordWrap(false)
        r.right = r:CreateFontString(nil, "OVERLAY")
        r.right:SetFont(D.FONT, 12, "OUTLINE")
        r.right:SetPoint("RIGHT", -4, 0)
        r.right:SetJustifyH("RIGHT")
        r.right:SetWordWrap(false)
        r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
        r:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
        lines[usedLines] = r
    end
    r.left:SetTextColor(1, 1, 1)
    r.right:SetTextColor(1, 1, 1)
    r:SetScript("OnClick", nil)
    r:SetScript("OnEnter", nil)
    r:SetScript("OnLeave", nil)
    r:EnableMouse(false)
    r:Show()
    return r
end

local function NewPanel()
    usedPanels = usedPanels + 1
    local t = panels[usedPanels]
    if not t then
        t = content:CreateTexture(nil, "BACKGROUND", nil, -7)
        t:SetColorTexture(1, 1, 1, 0.035)
        panels[usedPanels] = t
    end
    t:Show()
    return t
end

local function Begin()
    for _, pool in ipairs({ charRows, lines, panels }) do
        for i = 1, #pool do pool[i]:Hide() end
    end
    usedChars, usedLines, usedPanels = 0, 0, 0
end

-------------------------------------------------------------------
-- A detail column: lines stacked from a top edge
-------------------------------------------------------------------
local Column = {}
Column.__index = Column

local function NewColumn(x, w, y)
    return setmetatable({ x = x, w = w, y = y }, Column)
end

function Column:Line(left, right)
    local r = NewLine()
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", content, "TOPLEFT", self.x, self.y)
    r:SetWidth(self.w)
    r.left:SetText(left or "")
    r.right:SetText(right or "")
    self.y = self.y - ROW
    return r
end

function Column:Heading(text)
    if self.started then self.y = self.y - 6 end
    self.started = true
    local r = self:Line(text)
    r.left:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    return r
end

-- currencies with their weekly or season cap
function Column:Currencies(heading, list, stale)
    if not list or #list == 0 then return end
    self:Heading(heading)
    for _, c in ipairs(list) do
        local right = BreakUpLargeNumbers(c.quantity or 0)
        if c.weekMax then
            local earned = stale and 0 or (c.weekEarned or 0)
            right = right .. ("  %sweek %d/%d|r"):format(earned >= c.weekMax and GREEN or GREY, earned, c.weekMax)
        elseif c.seasonMax then
            local color = (c.seasonEarned or 0) >= c.seasonMax and GREEN or GREY
            right = right .. ("  %sseason %d/%d|r"):format(color, c.seasonEarned or 0, c.seasonMax)
        elseif c.max then
            right = right .. ("  %s/ %d|r"):format(GREY, c.max)
        end
        self:Line(ns.Fmt.Icon(c.icon) .. (c.name or "?"), right)
    end
end

-------------------------------------------------------------------
-- Formatting
-------------------------------------------------------------------
local function Duration(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local d, h, m = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600), math.floor(seconds % 3600 / 60)
    if d > 0 then return ("%dd %dh"):format(d, h) end
    if h > 0 then return ("%dh %dm"):format(h, m) end
    return ("%dm"):format(m)
end

local function ClassName(snap)
    local c = snap.class and RAID_CLASS_COLORS[snap.class]
    local name = snap.name or "?"
    return c and ("|c%s%s|r"):format(c.colorStr, name) or name
end

local function Icon(fileID)
    return fileID and ("|T%d:14:14:0:0:64:64:5:59:5:59|t "):format(fileID) or ""
end

local function Count(n, max)
    if max == 0 then return GREY .. "-|r" end
    local color = n >= max and GREEN or (n > 0 and "" or GREY)
    return ("%s%d/%d|r"):format(color, n, max)
end

-- a quest's title in the client's language, when the client has it
local QuestTitle = C_QuestLog.GetTitleForQuestID or C_QuestLog.GetQuestInfo or function() end

-- for Forever's columns and details (view_forever.lua)
ns.Fmt = { GREEN = GREEN, GREY = GREY, Icon = Icon }

-- the weekly quests to list: the fixed ones, then the learned ones
local function QuestList()
    local list = {}
    for _, w in ipairs(ns.WEEKLIES) do
        local name = #w.ids == 1 and QuestTitle(w.ids[1]) or w.name
        list[#list + 1] = { key = w.ids[1], name = name }
    end
    local learned = {}
    for questID, name in pairs(DeckUIForeverWeekDB.weeklies) do learned[#learned + 1] = { key = questID, name = name } end
    table.sort(learned, function(a, b) return a.name < b.name end)
    for _, q in ipairs(learned) do list[#list + 1] = q end
    return list
end

-------------------------------------------------------------------
-- The table row of one character
-------------------------------------------------------------------
local expanded = {}       -- character key -> unfolded
local showHidden = false  -- hidden weekly quests listed (greyed) this session

local function FillRow(r, key, snap, stale, live)
    local c = r.cells
    c.name:SetText(ClassName(snap) .. (live and (GREEN .. " •|r") or ""))
    c.ilvl:SetText(snap.ilvl or "")
    ns.FillCells(c, snap, stale)

    local done, total = 0, 0
    for _, q in ipairs(QuestList()) do
        if not DeckUIForeverWeekDB.hidden[q.key] then
            total = total + 1
            if not stale and snap.weekliesDone and snap.weekliesDone[q.key] then done = done + 1 end
        end
    end
    c.quests:SetText(Count(done, total))

    r.bg:SetColorTexture(1, 1, 1, expanded[key] and 0.08 or 0.02)
    r:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if live then return end
            D.Dialog({
                text = ("Forget %s? The character comes back the next time you log it in."):format(snap.name or key),
                accept = "Forget",
                onAccept = function()
                    DeckUIForeverWeekDB.chars[key] = nil
                    ns.Refresh()
                end,
            })
            return
        end
        expanded[key] = not expanded[key]
        ns.Refresh()
    end)
end

-------------------------------------------------------------------
-- The details of one character, in two columns
-------------------------------------------------------------------
local function Details(snap, stale, live, y)
    local half = math.floor((CW - 3 * PAD) / 2)
    local L = NewColumn(PAD, half, y)
    local R = NewColumn(2 * PAD + half, half, y)

    -- left: renown (view_forever.lua), lockouts, weekly quests
    ns.DetailsTop(L, snap, stale)

    local locks = {}
    for _, l in ipairs(snap.locks or {}) do
        if not l.resetAt or l.resetAt > time() then locks[#locks + 1] = l end
    end
    if #locks > 0 then
        L:Heading("Lockouts")
        for _, l in ipairs(locks) do
            L:Line(("%s  %s%s|r"):format(l.name, GREY, l.difficulty or ""), Count(l.killed, l.total))
        end
    end

    L:Heading("Weekly quests")
    local hidden = 0
    for _, q in ipairs(QuestList()) do
        local isHidden = DeckUIForeverWeekDB.hidden[q.key]
        if isHidden then hidden = hidden + 1 end
        if not isHidden or showHidden then
            local done = not stale and snap.weekliesDone and snap.weekliesDone[q.key]
            local r = L:Line(isHidden and (GREY .. q.name .. "|r") or q.name,
                isHidden and (GREY .. "hidden|r") or done and (GREEN .. "done|r") or "open")
            r:EnableMouse(true)
            r:SetScript("OnClick", function(_, button)
                if button ~= "RightButton" then return end
                DeckUIForeverWeekDB.hidden[q.key] = not isHidden or nil
                ns.Refresh()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(q.name)
                GameTooltip:AddLine(("Quest %d"):format(q.key), 0.7, 0.7, 0.7)
                GameTooltip:AddLine(isHidden and "Right click: show it again" or "Right click: hide it for all characters",
                    0.7, 0.7, 0.7)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", GameTooltip_Hide)
        end
    end
    if hidden > 0 then
        local r = L:Line(GREY .. (showHidden and "Hide the hidden ones again" or ("%d hidden - click to list them"):format(hidden)) .. "|r")
        r:EnableMouse(true)
        r:SetScript("OnClick", function()
            showHidden = not showHidden
            ns.Refresh()
        end)
    end

    -- right: what the week holds besides
    ns.DetailsRight(R, snap, stale, live)

    return math.min(L.y, R.y)
end

-------------------------------------------------------------------
-- Refresh
-------------------------------------------------------------------
local function SortedChars()
    local list, me = {}, ns.CharKey()
    for key, snap in pairs(DeckUIForeverWeekDB.chars) do list[#list + 1] = { key = key, snap = snap } end
    table.sort(list, function(a, b)
        if (a.key == me) ~= (b.key == me) then return a.key == me end
        if (a.snap.ilvl or 0) ~= (b.snap.ilvl or 0) then return (a.snap.ilvl or 0) > (b.snap.ilvl or 0) end
        return a.key < b.key
    end)
    return list
end

function ns.Refresh()
    if ns.UpdateButton then ns.UpdateButton() end
    if not sheet:IsVisible() or not DeckUIForeverWeekDB then return end
    resetText:SetText("Reset in " .. Duration(C_DateAndTime.GetSecondsUntilWeeklyReset()))

    Begin()
    local y, me = 0, ns.CharKey()
    for _, entry in ipairs(SortedChars()) do
        local key, snap = entry.key, entry.snap
        local stale, live = ns.IsStale(snap), key == me
        local r = NewCharRow()
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
        FillRow(r, key, snap, stale, live)
        y = y - CHAR_ROW

        if expanded[key] then
            local top = y
            local info = NewColumn(PAD, CW - 2 * PAD, y - 4)
            info:Line(GREY .. ("Level %d · %s · %s|r"):format(snap.level or 0, snap.realm or "",
                live and "playing now" or ("seen %s ago%s"):format(Duration(time() - (snap.updated or 0)),
                    stale and ", before the reset - this week starts empty" or "")))
            y = Details(snap, stale, live, info.y) - 8
            local panel = NewPanel()
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT", content, "TOPLEFT", 0, top)
            panel:SetSize(CW, top - y)
            y = y - 4
        end
    end
    if usedChars == 0 then
        local info = NewColumn(PAD, CW - 2 * PAD, 0)
        info:Line(GREY .. "Nothing saved yet.|r")
        y = info.y
    end
    content:SetHeight(math.max(-y, 10))
end

-- the sheet into a parent (the Stats module's page) or, with none, back
-- into this window; snapshot: take this character's week anew first
function D.WeekSheet(parent, snapshot)
    parent = parent or win
    if sheet:GetParent() ~= parent then
        sheet:SetParent(parent)
        if parent == win then
            SheetInWindow()
        else
            sheet:ClearAllPoints()
            sheet:SetPoint("TOP")
            sheet:SetPoint("BOTTOM")
            sheet:SetWidth(SHEET_W)
        end
        sheet:Show()
    end
    if snapshot then
        expanded[ns.CharKey()] = true
        ns.Snapshot()   -- refreshes too
    else
        ns.Refresh()
    end
end

win:SetScript("OnShow", function() D.WeekSheet(nil, true) end)
-- the D-pad on the Steam Deck (hub, gamepad.lua)
if D.GamepadWindow then D.GamepadWindow(win, { close = close }) end

-- with the Stats module loaded, the week opens as its tab (D.StatsWeek, Stats' week.lua)
function ns.Toggle()
    if D.StatsWeek then
        win:Hide()
        D.StatsWeek()
    else
        win:SetShown(not win:IsShown())
    end
end

-------------------------------------------------------------------
-- The button: in the hub's dock
-------------------------------------------------------------------
-- A small round button that opens the window. It was an orb of its own
-- on screen (2026-10-02); since 2026-11-07 it stands in the hub's dock
-- (dock.lua) beside the settings and the quest compendium, and the
-- dock is what gets dragged. "Button on screen" in the Week tab keeps
-- it out of the dock when off. No badge: retail's showed the unlocked
-- Great Vault slots, and Forever has no vault (quality check 2026-12-01).

function ns.UpdateButton()
    if D.DockUpdate then D.DockUpdate() end
end

if D.DockButton then
    D.DockButton("week", {
        order = 2,
        icon = "Interface\\Icons\\INV_Misc_Note_02",
        title = "This week",
        tip = function()
            return { "Reset in " .. Duration(C_DateAndTime.GetSecondsUntilWeeklyReset()), "Click: open the week overview" }
        end,
        onClick = function() ns.Toggle() end,
        available = function() return DeckUIForeverWeekDB == nil or DeckUIForeverWeekDB.showButton ~= false end,
    })
end

function ns.InitWindow()
    if DeckUIForeverWeekDB.showButton == nil then DeckUIForeverWeekDB.showButton = true end
    D.MakeMovable(win, "Week", DeckUIForeverWeekDB)
    D.MakeDraggable(win)
    ns.UpdateButton()
end