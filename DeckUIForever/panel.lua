local D = DeckUIForever

-------------------------------------------------------------------
-- The settings window: a sidebar of pages, the page scrolls
-------------------------------------------------------------------
-- Rebuilt 2026-10-02 (owner's choice from the menu review): thirteen tabs
-- in two rows of 42-pixel buttons had become unreadable, and every page
-- was hand-placed to the pixel inside a window that could neither grow
-- (the Deck's 800-pixel screen) nor scroll - each new option meant moving
-- everything below it. Now:
--  - a sidebar on the left, pages grouped by theme (D.PAGE_GROUPS); a page
--    a module registers lands in its group, an unknown one under "More";
--  - the page on the right scrolls, so its length no longer matters;
--  - a bar at the bottom collects changes that need a /reload
--    (D.NeedReload), with a button that does it.
-- Pages keep their old build(content) functions for now - they are moved
-- to D.Flow (widgets.lua) one by one.
-- Split 2026-12-02 (quality check, step 7): this file is the window;
-- panel_reset, panel_search, panel_start, panel_pages and slash.lua
-- follow it in the toc.
-------------------------------------------------------------------
local W, H = 600, 540
local SIDE_W = 160
local GOLD = { 1, 0.82, 0 }

local panel = CreateFrame("Frame", "DeckUIForeverPanel", UIParent)
panel:SetSize(W, H)
panel:SetPoint("CENTER")
panel:SetFrameStrata("DIALOG")
panel:SetToplevel(true)
panel:SetMovable(true)
panel:SetClampedToScreen(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart", panel.StartMoving)
panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
D.FlatBox(panel, 0.95)
panel:Hide()
tinsert(UISpecialFrames, "DeckUIForeverPanel")
D.panel = panel

local title = panel:CreateFontString(nil, "OVERLAY")
title:SetFont(D.FONT, 18, "OUTLINE")
title:SetPoint("TOPLEFT", 14, -12)
title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
title:SetText("DeckUIForever")

local pageTitle = panel:CreateFontString(nil, "OVERLAY")
pageTitle:SetFont(D.FONT, 16, "OUTLINE")
pageTitle:SetPoint("TOPLEFT", SIDE_W + 22, -14)

local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", 2, 2)

-------------------------------------------------------------------
-- Groups and names of the pages
-------------------------------------------------------------------
-- The second menu review (owner 2026-11-07, "simpler"): the hub's own
-- pages (Screen, Targets, Windows) stand in the General group for
-- everyone to see - as sub-pages of the Overview they were listed only
-- while the Overview was on show; the minimap settings moved onto the
-- Maps page and the tooltip's extra lines onto the Tooltip page (two
-- pages of a hint and six checkboxes each); the Orbs page is "Unit
-- frames", the Overview "Modules", the Units group "Frames".
D.PAGE_GROUPS = {
    { title = "General",   pages = { "General", "Profiles", "Devices", "Screen", "Targets", "Windows", "Console" } },
    { title = "Frames",    pages = { "Orbs", "FramePlayer", "FrameTarget", "FrameToT", "BuffBar", "Enemies", "DeckHeal", "Group", "Raid", "Combat" } },
    { title = "Actions",   pages = { "Bars", "Pad", "Spec" } },
    { title = "World",     pages = { "Quests", "Questing", "Map", "MapWorld", "Nav" } },
    { title = "Inventory", pages = { "Bags", "Loot" } },
    { title = "Info",      pages = { "Tooltip", "Week", "Stats", "Chat" } },
}
-- the sidebar's name where the module's title is too short to say it
D.PAGE_NAMES = {
    Orbs = "Unit frames", Spec = "Talent groups",
    Nav = "Navigation", Map = "Maps", Week = "Week overview", Stats = "Statistics", Bars = "Action bars", Pad = "Controller bar",
    FramePlayer = "Player", FrameTarget = "Target", FrameToT = "Target of target",
    BuffBar = "Buff bar", Enemies = "Enemies and bosses",
    MapWorld = "World map",
}
-- A page shown indented under another, as part of it, and listed only
-- while that parent or a sibling is on show (owner's wish 2026-10-28, the
-- first menu review: the Overview had eighteen checkboxes, Player and
-- target as many plus six sliders). A sub-page of a module registers with
-- the module, so a module that is off shows only its stand-in.
D.PAGE_PARENT = {
    FramePlayer = "Orbs", FrameTarget = "Orbs", FrameToT = "Orbs", DeckHeal = "Orbs",
    BuffBar = "Orbs", Enemies = "Orbs",
    MapWorld = "Map",
}

-------------------------------------------------------------------
-- Sidebar
-------------------------------------------------------------------
local sideBox = CreateFrame("Frame", nil, panel)
sideBox:SetPoint("TOPLEFT", 8, -68)   -- the search field sits above it
sideBox:SetPoint("BOTTOMLEFT", 8, 8)
sideBox:SetWidth(SIDE_W)
D.FlatBox(sideBox, 0.6, 0.2)

-- The entries live on a list inside a scroll frame: with the sub-pages
-- unfolded the sidebar outgrew the window (2026-10-28), and the window
-- cannot grow - 540 is what the Deck's 800-pixel screen allows. The mouse
-- wheel scrolls it, and the page on show is always brought into view.
local sideScroll = CreateFrame("ScrollFrame", nil, sideBox)
sideScroll:SetPoint("TOPLEFT", 0, -2)
sideScroll:SetPoint("BOTTOMRIGHT", 0, 2)
local side = CreateFrame("Frame", nil, sideScroll)
side:SetSize(SIDE_W - 10, 10)
sideScroll:SetScrollChild(side)
sideScroll:EnableMouseWheel(true)
sideScroll:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, side:GetHeight() - self:GetHeight())
    self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 42)))
end)

-- A thin scrollbar at the box's right edge (owner 2026-11-07: "the left
-- box still lacks a scrollbar"): a faint track and a gold thumb the size
-- of the part in view. Drag the thumb, click the track for a page, or
-- wheel the list; it hides while everything fits.
local track = CreateFrame("Frame", nil, sideBox)
track:SetPoint("TOPRIGHT", -3, -4)
track:SetPoint("BOTTOMRIGHT", -3, 4)
track:SetWidth(4)
track:EnableMouse(true)
local trackBg = track:CreateTexture(nil, "BACKGROUND")
trackBg:SetAllPoints()
trackBg:SetColorTexture(1, 1, 1, 0.08)
local thumb = CreateFrame("Button", nil, track)
thumb:SetWidth(4)
thumb:SetPoint("TOP", 0, 0)
local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
thumbTex:SetAllPoints()
thumbTex:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.7)
track:Hide()

local function SideRange()
    local seen, total = sideScroll:GetHeight() or 0, side:GetHeight() or 0
    return seen, math.max(0, total - seen)
end

local function UpdateSideBar()
    local seen, max = SideRange()
    if seen <= 0 or max <= 1 then
        track:Hide()
        return
    end
    track:Show()
    local h = track:GetHeight() or 0
    local th = math.max(16, math.min(h, h * seen / (seen + max)))
    thumb:SetHeight(th)
    thumb:SetPoint("TOP", 0, -(h - th) * (sideScroll:GetVerticalScroll() / max))
end
sideScroll:SetScript("OnVerticalScroll", UpdateSideBar)
sideScroll:SetScript("OnScrollRangeChanged", UpdateSideBar)
sideScroll:SetScript("OnSizeChanged", UpdateSideBar)

local function CursorY(frame)
    return (select(2, GetCursorPosition())) / frame:GetEffectiveScale()
end

thumb:RegisterForDrag("LeftButton")
thumb:SetScript("OnDragStart", function(self)
    self.fromY, self.fromScroll = CursorY(self), sideScroll:GetVerticalScroll()
    self:SetScript("OnUpdate", function(b)
        local seen, max = SideRange()
        local room = (track:GetHeight() or 0) - (b:GetHeight() or 0)
        if room <= 0 or max <= 0 then return end
        local scrolled = b.fromScroll + (b.fromY - CursorY(b)) / room * max
        sideScroll:SetVerticalScroll(math.max(0, math.min(max, scrolled)))
    end)
end)
thumb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
track:SetScript("OnMouseDown", function(self)
    local y = CursorY(self)
    local seen, max = SideRange()
    local cur = sideScroll:GetVerticalScroll()
    if thumb:GetTop() and y > thumb:GetTop() then
        sideScroll:SetVerticalScroll(math.max(0, cur - seen))
    elseif thumb:GetBottom() and y < thumb:GetBottom() then
        sideScroll:SetVerticalScroll(math.min(max, cur + seen))
    end
end)

panel.tabs     = {}   -- key -> sidebar entry (the old name, kept for callers)
panel.contents = {}
panel.tabOrder = {}

local headings, usedHeadings = {}, 0

local function Heading(text, y)
    usedHeadings = usedHeadings + 1
    local fs = headings[usedHeadings]
    if not fs then
        fs = side:CreateFontString(nil, "OVERLAY")
        fs:SetFont(D.FONT, 11, "OUTLINE")
        fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        headings[usedHeadings] = fs
    end
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", 10, y)
    fs:SetText(text:upper())
    fs:Show()
end

local function NewEntry(key)
    local b = CreateFrame("Button", nil, side)
    b:SetSize(SIDE_W - 16, 20)   -- the scrollbar's track takes the right edge
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(D.FONT, 13, "OUTLINE")
    b.text:SetPoint("LEFT", 14, 0)
    b.text:SetJustifyH("LEFT")
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b.bar:SetPoint("TOPLEFT", 4, -3)
    b.bar:SetPoint("BOTTOMLEFT", 4, 3)
    b.bar:SetWidth(2)
    b.fill = b:CreateTexture(nil, "BACKGROUND")
    b.fill:SetAllPoints()
    b.fill:SetColorTexture(1, 1, 1, 0.07)
    b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
    b:SetScript("OnClick", function() panel:ShowTab(key) end)
    -- a page with sub-pages wears a small chevron at the right: ">" while
    -- they are folded, "v" while they show (owner's wish, 2026-10-28)
    b.fold = b:CreateFontString(nil, "OVERLAY")
    b.fold:SetFont(D.FONT, 11, "OUTLINE")
    b.fold:SetPoint("RIGHT", -8, 0)
    b.fold:SetTextColor(0.6, 0.6, 0.6)
    b.fold:Hide()
    return b
end

-- does any registered page hang under this one?
local function HasSubPages(key)
    for sub, parent in pairs(D.PAGE_PARENT) do
        if parent == key and panel.tabs[sub] then return true end
    end
    return false
end

local function PageName(key)
    local content = panel.contents[key]
    return D.PAGE_NAMES[key] or (content and content.def.title) or key
end

-- A sub-page (D.PAGE_PARENT) is listed only while its parent, or one of
-- its siblings, is the page on show - so the sidebar stays short however
-- many there are (2026-10-28, the menu review: twenty pages and growing).
local function SubShown(key)
    local parent = D.PAGE_PARENT[key]
    if not parent then return true end
    local cur = panel.current
    return cur == parent or D.PAGE_PARENT[cur] == parent
end

local function LayoutSidebar()
    for i = 1, usedHeadings do headings[i]:Hide() end
    usedHeadings = 0
    for _, b in pairs(panel.tabs) do b:Hide() end

    local y, placed = -8, {}
    local function Group(name, keys)
        local any = false
        for _, key in ipairs(keys) do
            -- a module that is off has only its stand-in page: it is
            -- listed on the Start page, not here (owner 2026-11-12: the
            -- sidebar shows what you use) - except while it is on show
            local content = panel.contents[key]
            local off = content and content.def.stub and panel.current ~= key
            if panel.tabs[key] and not placed[key] and SubShown(key) and not off then
                if not any then
                    Heading(name, y)
                    y = y - 16
                    any = true
                end
                local b = panel.tabs[key]
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", 4, y)
                local sub = D.PAGE_PARENT[key] ~= nil
                b.text:ClearAllPoints()
                b.text:SetPoint("LEFT", sub and 26 or 14, 0)
                b.text:SetFont(D.FONT, sub and 12 or 13, "OUTLINE")
                b.text:SetText(PageName(key))
                if HasSubPages(key) then
                    local open = panel.current == key or D.PAGE_PARENT[panel.current] == key
                    b.fold:SetText(open and "v" or ">")
                    b.fold:Show()
                else
                    b.fold:Hide()
                end
                b:Show()
                placed[key] = true
                y = y - 21
            end
        end
        if any then y = y - 8 end
    end
    for _, group in ipairs(D.PAGE_GROUPS) do Group(group.title, group.pages) end
    Group("More", panel.tabOrder)   -- whatever no group names
    side:SetHeight(-y + 4)
    -- the page on show stays in sight: scroll just enough to reach it
    local b = panel.current and panel.tabs[panel.current]
    local seen = sideScroll:GetHeight()
    if b and seen and seen > 0 then
        local top = -select(5, b:GetPoint(1))      -- its offset from the list's top edge
        local cur = sideScroll:GetVerticalScroll()
        if top + 21 > cur + seen then
            sideScroll:SetVerticalScroll(top + 21 - seen)
        elseif top < cur then
            sideScroll:SetVerticalScroll(top)
        end
    end
    UpdateSideBar()
end

-------------------------------------------------------------------
-- The page: a scroll frame on the right, plus the reload bar below it
-------------------------------------------------------------------
local scroll = CreateFrame("ScrollFrame", "DeckUIForeverPanelScroll", panel, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", SIDE_W + 16, -42)
scroll:SetPoint("BOTTOMRIGHT", -30, 40)
local PAGE_W = W - SIDE_W - 16 - 30

-- Old pages place their widgets at fixed points and say nothing about
-- their height, so it is measured: the lowest widget's bottom edge.
local function Measure(content)
    local top = content:GetTop()
    if not top then return end
    local low = top - 20
    local function Visit(...)
        for i = 1, select("#", ...) do
            local r = select(i, ...)
            if r:IsShown() then
                local bottom = r:GetBottom()
                if bottom and bottom < low then low = bottom end
            end
        end
    end
    Visit(content:GetChildren())
    Visit(content:GetRegions())
    content:SetHeight(math.max(10, top - low + 16))
end

-------------------------------------------------------------------
-- The footer: "Move" and "Defaults" for the page, the reload notice
-------------------------------------------------------------------
-- Added 2026-10-02 with the last points of the menu review: a page's own
-- frames can be unlocked alone (D.SetUnlocked with a set of keys), and a
-- page can put its settings back to the defaults.

-- the tables of what Move and Defaults act on, D.PAGE_FRAMES and
-- D.PAGE_RESET, are panel_reset.lua

local function ResetPage(key)
    local rule = D.PAGE_RESET[key]
    local db = rule and _G[rule.db]
    if not db then return end
    local function Clears(k)
        if k == "perDevice" or (rule.keep and rule.keep[k]) then return false end
        return not rule.match or rule.match(k)
    end
    for k in pairs(db) do
        if type(k) == "string" and Clears(k) then db[k] = nil end
    end
    for _, dev in pairs(db.perDevice or {}) do
        for k in pairs(dev) do
            if type(k) == "string" and k ~= "positions" and Clears(k) then dev[k] = nil end
        end
    end
end

local footer = CreateFrame("Frame", nil, panel)
footer:SetPoint("BOTTOMLEFT", SIDE_W + 16, 8)
footer:SetPoint("BOTTOMRIGHT", -8, 8)
footer:SetHeight(26)

local function FooterButton(text, x, width)
    local b = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
    b:SetSize(width or 76, 22)
    b:SetPoint("LEFT", x, 0)
    b:SetText(text)
    b:GetFontString():SetFont(D.FONT, 12, "OUTLINE")
    D.FlattenButton(b)
    return b
end

-- this page's frames as a set, or nil when none of them exists
local function PageFrames(key)
    local keys = D.PAGE_FRAMES[key]
    if not keys then return nil end
    local set, any = {}, false
    for _, k in ipairs(keys) do set[k] = true end
    for _, entry in ipairs(D.movables) do
        if set[entry.key] then any = true end
    end
    return any and set or nil
end

local moveBtn = FooterButton("Move", 0, 60)
local defaultsBtn = FooterButton("Defaults", 64, 70)
-- the fine-tuning of every page, shown or folded away (widgets.lua, Flow:More)
local allBtn = FooterButton("All options", 138, 96)

-- does the page on show have fine-tuning at all?
local function HasMore(content)
    for _, f in ipairs(content and content.flows or {}) do
        for _, it in ipairs(f.items) do
            if it.more and it.texts then return true end
        end
    end
    return false
end

function D.UpdateFooter()
    local key = panel.current
    local frames = key and PageFrames(key)
    local stub = key and panel.contents[key] and panel.contents[key].def.stub
    moveBtn:SetShown(frames ~= nil and not stub)
    moveBtn:SetText(D.unlocked and "Lock" or "Move")
    defaultsBtn:SetShown(key and D.PAGE_RESET[key] ~= nil and not stub and _G[D.PAGE_RESET[key].db] ~= nil)
    allBtn:SetShown(not panel.searching and key and HasMore(panel.contents[key]) or false)
    allBtn:SetText(DeckUIForeverDB.showAllOptions and "Fewer options" or "All options")
    if panel.searching then
        moveBtn:Hide()
        defaultsBtn:Hide()
    end
end

function D.SetShowAll(on)
    DeckUIForeverDB.showAllOptions = on and true or false
    local content = panel.current and panel.contents[panel.current]
    if content and content:IsShown() then
        content.reveal = nil
        D.ApplyOptionMode(content)
        D.RefreshWidgets(content)
        C_Timer.After(0, function() Measure(content) end)
    end
    D.UpdateFooter()
end

allBtn:SetScript("OnClick", function() D.SetShowAll(not DeckUIForeverDB.showAllOptions) end)
D.Tip(allBtn, "All options", "Every page shows its important options first. This shows the fine-tuning as well - sizes, looks, special cases - on all pages, or folds it away again.")

moveBtn:SetScript("OnClick", function()
    if D.unlocked then
        D.SetUnlocked(false)
    else
        D.SetUnlocked(true, PageFrames(panel.current))
    end
    D.UpdateFooter()
end)
D.Tip(moveBtn, "Move", "Unlocks only this page's frames, to drag them to a new place. Click again to lock. All frames at once: the Devices page or /df unlock.")

defaultsBtn:SetScript("OnClick", function()
    local key = panel.current
    D.Dialog({
        text = ("Put the settings of \"%s\" back to their defaults? Places on screen stay. The game reloads to apply it."):format(PageName(key)),
        accept = "Defaults",
        onAccept = function()
            ResetPage(key)
            C_UI.Reload()
        end,
    })
end)
D.Tip(defaultsBtn, "Defaults", "Puts this page's settings back as they were at installation, then reloads. Places on screen stay.")

-- changes that wait for a /reload, by key, with a button that does it
local reloadBtn = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
reloadBtn:SetSize(84, 22)
reloadBtn:SetPoint("RIGHT")
reloadBtn:SetText("Reload")
reloadBtn:GetFontString():SetFont(D.FONT, 12, "OUTLINE")
reloadBtn:SetScript("OnClick", function() C_UI.Reload() end)
D.FlattenButton(reloadBtn)
reloadBtn:Hide()
local reloadText = footer:CreateFontString(nil, "OVERLAY")
reloadText:SetFont(D.FONT, 12, "OUTLINE")
reloadText:SetPoint("RIGHT", reloadBtn, "LEFT", -6, 0)
reloadText:SetTextColor(GOLD[1], GOLD[2], GOLD[3])

local pendingReload = {}

-- key: anything that names the change, so switching back and forth
-- counts once; pass false as `on` when the change was undone
function D.NeedReload(key, on)
    pendingReload[key] = (on ~= false) or nil
    local n = 0
    for _ in pairs(pendingReload) do n = n + 1 end
    -- short: the footer holds three buttons on the left since the "All options" switch
    reloadText:SetText("Needs a reload:")
    reloadBtn:SetText(("Reload (%d)"):format(n))
    reloadText:SetShown(n > 0)
    reloadBtn:SetShown(n > 0)
end

-------------------------------------------------------------------
-- Pages
-------------------------------------------------------------------
-- A module's real page replaces its stand-in (a page with def.stub, see
-- "Modules" below) when the module loads.
function panel:AddTab(key, def)
    if self.tabs[key] then
        local old = self.contents[key]
        if not (old and old.def.stub) then return end
        old:Hide()
    else
        self.tabs[key] = NewEntry(key)
        table.insert(self.tabOrder, key)
    end

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(PAGE_W, 10)
    content:Hide()
    content.def = def
    content:SetScript("OnShow", function(c)
        if not c.built then
            c.built = true
            if c.def.build then c.def.build(c) end
        end
        D.RefreshWidgets(c)
        D.ApplyOptionMode(c)   -- the important options, or all of them (widgets.lua)
        -- the widgets have their places only after this frame is drawn
        C_Timer.After(0, function() Measure(c) end)
    end)
    self.contents[key] = content

    LayoutSidebar()
    -- A module switched on from its own page registers that page while it
    -- loads, before its SavedVariables exist (they come with ADDON_LOADED,
    -- after its files ran) - building the page now read a nil table
    -- (2026-10-26). A frame later the module has set them up.
    if self.current == key and self:IsShown() then
        C_Timer.After(0, function()
            if self.current == key and self:IsShown() then self:ShowTab(key) end
        end)
    end
end

function panel:ShowTab(key)
    if not self.contents[key] then key = "General" end
    if self.EndSearch then self.EndSearch() end
    for k, content in pairs(self.contents) do
        local on = k == key
        -- a search result opens its page with everything on show; that
        -- ends when the page is left
        if not on or self.revealFor ~= key then content.reveal = nil end
        if on then scroll:SetScrollChild(content) end
        content:SetShown(on)
        local b = self.tabs[k]
        b.bar:SetShown(on)
        b.fill:SetShown(on)
        -- gold: the page on show; grey: a module that is off
        local grey = content.def.stub and 0.5 or 1
        b.text:SetTextColor(on and GOLD[1] or grey, on and GOLD[2] or grey, on and GOLD[3] or grey)
    end
    scroll:SetVerticalScroll(0)
    pageTitle:SetText(PageName(key))
    self.current = key
    self.revealFor = nil
    LayoutSidebar()   -- this page's sub-pages unfold, the others' fold
    if D.UpdateModuleSwitch then D.UpdateModuleSwitch() end
    D.UpdateFooter()
end

-- the search over every option is panel_search.lua

panel:SetScript("OnShow", function(self)
    self:ShowTab(self.current or "General")
end)
D.GamepadWindow(panel, { close = close })

function D.ToggleConfig(tabKey)
    if tabKey and panel.contents[tabKey] then panel.current = tabKey end
    if panel:IsShown() and not tabKey then
        panel:Hide()
    else
        panel:Show()
        if tabKey then panel:ShowTab(tabKey) end
    end
end

-------------------------------------------------------------------
-- Modules: a switch on their own page, a stand-in page while off
-------------------------------------------------------------------
-- Owner's choice (2026-10-02): a module is switched on and off at the top
-- of its own page, not in a list on another one. A module that is off has
-- not loaded, so it has no page of its own yet - a stand-in takes its
-- place in the sidebar (greyed) and says what the module does. Switched
-- on, the module loads and registers its page, which replaces the stand-in.
D.MODULE_DESCRIPTIONS = {
    Orbs    = "Unit frames for you, your target, focus, pet and bosses - round orbs or Final Fantasy's bars - plus the party list and raid frames.",
    Bars    = "The eight action bars in Final Fantasy XIV's hotbar look, for keyboard and mouse.",
    Pad     = "Blizzard's controller action bar on the Steam Deck in the same hotbar look. The look only; the controls stay Blizzard's.",
    Spec    = "A small bar of your talent groups; click one to switch.",
    Bags    = "One window for all bags and the keyring, sorted into categories, and the bank in the same look.",
    Quests  = "Its own quest tracker in place of Blizzard's: quests, timers, scenarios, legacy challenges.",
    Questing = "Quests made easier: the NPC dialog on autopilot, a mark on the reward worth taking, a key for the quest item, and a compendium of every quest by zone, class and chain.",
    Map     = "A square or round minimap and a smaller, cleaner world map.",
    Tooltip = "The mouse-over tooltip in DeckUIForever's look, with a few extra lines.",
    Nav     = "A compass bar, the navigation target with distance and arrival time, and /way waypoints.",
    Week    = "The week at a glance for all your characters: lockouts, renown, dailies, reputation, weekly quests.",
    Combat  = "Small pieces for a fight: a swing timer, breath and fatigue timers, an alert when you lose control, and your threat on the target.",
    Stats   = "Your character's statistics in one window: kills, quests, deaths, gold, fights, travel, PvP and professions, what you gained this session, a targeted player's numbers, and all your characters side by side.",
    Chat    = "The chat in DeckUIForever's look: short channel names, web addresses to copy, your keywords in gold with a sound, and buttons for prepared sentences on the Steam Deck.",
}

local function ModuleLoaded(key)
    return C_AddOns.IsAddOnLoaded(D.MODULE_ADDONS[key])
end

-- what the switch and the overview say about a module
local function ModuleState(key)
    local on, loaded = DeckUIForeverDB.modules[key], ModuleLoaded(key)
    if not D.ModuleExists(key) then return "Not ported yet", false end
    if on and loaded then return "On", true end
    if not on and loaded then return "Off after reload", true end
    if on then return "On after reload", false end
    return "Off", false
end

local switch = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
switch:SetSize(150, 22)
switch:SetPoint("TOPRIGHT", -34, -10)
switch:GetFontString():SetFont(D.FONT, 12, "OUTLINE")
D.FlattenButton(switch)
switch:Hide()

function D.UpdateModuleSwitch()
    local key = panel.current
    if panel.searching or not (key and D.MODULE_ADDONS[key]) then
        switch:Hide()
        return
    end
    local state = ModuleState(key)
    local color = DeckUIForeverDB.modules[key] and "|cff33ff33" or "|cff888888"
    switch:SetText("Module: " .. color .. state .. "|r")
    switch:Show()
end

switch:SetScript("OnClick", function()
    local key = panel.current
    local on = not DeckUIForeverDB.modules[key]
    D.SetModuleEnabled(key, on)
    -- a module once loaded stays until the reload
    D.NeedReload("module:" .. key, not on and ModuleLoaded(key))
    panel:ShowTab(key)
end)

local function StubPage(key)
    return {
        title = key, stub = true,
        build = function(c)
            local f = D.Flow(c)
            f:Hint(D.MODULE_DESCRIPTIONS[key] or "")
            f:Gap(6)
            c.stateText = f:Hint("")   -- last: its text changes length
            c.widgets = c.widgets or {}
            table.insert(c.widgets, { Refresh = function()
                local state = ModuleState(key)
                c.stateText:SetText(state == "Not ported yet"
                    and "This module of DeckUI has not been carried over to Forever yet."
                    or "Switch it on with the button at the top right. It loads at once.")
            end })
        end,
    }
end


-- what the other panel files (panel_search, panel_start, panel_pages)
-- need of this one
D.PanelParts = {
    scroll = scroll, pageTitle = pageTitle, PageName = PageName,
    PAGE_W = PAGE_W, SIDE_W = SIDE_W, GOLD = GOLD,
    ModuleLoaded = ModuleLoaded, ModuleState = ModuleState, StubPage = StubPage,
}

-- a page by its key or its sidebar name, any case: "raid", "overview",
-- "loot", "player and target"
function D.FindPage(text)
    text = text:lower()
    for key in pairs(panel.contents) do
        if key:lower() == text or PageName(key):lower() == text then return key end
    end
    for key in pairs(panel.contents) do
        if PageName(key):lower():find(text, 1, true) then return key end
    end
end

function D.PageList()
    local keys = {}
    for _, key in ipairs(panel.tabOrder) do keys[#keys + 1] = key:lower() end
    return table.concat(keys, ", ")
end
