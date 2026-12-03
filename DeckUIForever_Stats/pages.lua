local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- The other tabs: Dungeons & Raids, PvP, Skills, Characters
-------------------------------------------------------------------
-- Dungeons & Raids and PvP show one of the game's statistics categories
-- as it stands: its sub-categories on the left, every statistic of the
-- chosen one on the right (yours, or theirs and yours side by side while
-- comparing). Skills: the professions and Classic's skill lines, beside
-- the game's Skills category. Characters: one row per character this
-- account has played with the module on (right click forgets one).
-------------------------------------------------------------------
local GOLD, Font, Line = ns.GOLD, ns.Font, ns.Line
local ROW_H = 19

-------------------------------------------------------------------
-- A scrolling table: columns { title, w, justify }, rows of texts
-------------------------------------------------------------------
local List = {}
List.__index = List
local listCount = 0

local function NewList(parent, columns)
    listCount = listCount + 1
    local self = setmetatable({ columns = columns, rows = {} }, List)
    local header = CreateFrame("Frame", nil, parent)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(20)
    self.header = header
    local x = 0
    for i, col in ipairs(columns) do
        local fs = Font(header, 12)
        fs:SetPoint("LEFT", x + 6, 0)
        fs:SetWidth((col.w or 100) - 12)
        fs:SetJustifyH(col.justify or "LEFT")
        fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        fs:SetText(col.title or "")
        col.x, col.fs = x, fs
        x = x + (col.w or 100)
    end
    local u = Line(header, 0.72, 0.58, 0.28, 0.6)
    u:SetPoint("BOTTOMLEFT")
    u:SetPoint("BOTTOMRIGHT")
    u:SetHeight(1)

    local scroll = CreateFrame("ScrollFrame", "DeckStatsList" .. listCount, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -22)
    scroll:SetPoint("BOTTOMRIGHT", -24, 0)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(x, 10)
    scroll:SetScrollChild(content)
    self.scroll, self.content, self.width = scroll, content, x
    return self
end

function List:SetTitles(...)
    for i, col in ipairs(self.columns) do
        local t = select(i, ...)
        if t ~= nil then col.fs:SetText(t) end
    end
end

function List:Row(i)
    local r = self.rows[i]
    if not r then
        r = CreateFrame("Button", nil, self.content)
        r:SetSize(self.width, ROW_H)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r.band = r:CreateTexture(nil, "BACKGROUND")
        r.band:SetAllPoints()
        r.band:SetColorTexture(1, 1, 1, i % 2 == 1 and 0.045 or 0)
        r.cells = {}
        for c, col in ipairs(self.columns) do
            local fs = Font(r, 12)
            fs:SetPoint("LEFT", col.x + 6, 0)
            fs:SetWidth((col.w or 100) - 12)
            fs:SetJustifyH(col.justify or "LEFT")
            r.cells[c] = fs
        end
        r:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
        r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
        self.rows[i] = r
    end
    r:SetScript("OnClick", nil)
    r:SetScript("OnEnter", nil)
    r:SetScript("OnLeave", nil)
    r:Show()
    return r
end

-- data: list of { texts = { ... }, color = { r, g, b } or nil, header = bool, onClick, onEnter }
function List:Set(data)
    for i, d in ipairs(data) do
        local r = self:Row(i)
        for c, fs in ipairs(r.cells) do
            fs:SetText(d.texts[c] or "")
            if d.header then
                fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
            elseif d.colors and d.colors[c] then
                fs:SetTextColor(unpack(d.colors[c]))
            else
                fs:SetTextColor(c == 1 and 0.9 or 1, c == 1 and 0.9 or 1, c == 1 and 0.9 or 1)
            end
        end
        if d.onClick then r:SetScript("OnClick", d.onClick) end
        if d.onEnter then
            r:SetScript("OnEnter", d.onEnter)
            r:SetScript("OnLeave", GameTooltip_Hide)
        end
    end
    for i = #data + 1, #self.rows do self.rows[i]:Hide() end
    self.content:SetHeight(math.max(#data * ROW_H, 10))
end

-------------------------------------------------------------------
-- Finding a category of the game's statistics
-------------------------------------------------------------------
local function FindCategory(spec)
    ns.Walk()
    for _, c in ipairs(ns.cats) do
        local name = (c.name or ""):lower()
        for _, n in ipairs(spec.names) do
            if name == n then return c end
        end
    end
    for _, id in ipairs(spec.ids) do
        if ns.catById[id] then return ns.catById[id] end
    end
end

-- the category and everything under it, depth first
local function Tree(root)
    local out = {}
    local function Add(c, depth)
        out[#out + 1] = { cat = c, depth = depth }
        for _, child in ipairs(ns.cats) do
            if child.parent == c.id then Add(child, depth + 1) end
        end
    end
    Add(root, 0)
    return out
end

local function StatRows(cat, other)
    local data = {}
    for _, id in ipairs(cat.stats) do
        local info = ns.index[id]
        local mine = ns.RawById(id)
        local texts
        if other then
            texts = { info.name, tostring(ns.RawById(id, true) or "--"), tostring(mine or "--") }
        else
            texts = { info.name, tostring(mine or "--") }
        end
        data[#data + 1] = { texts = texts, colors = other and { nil, nil, { 0.6, 0.6, 0.6 } } or nil }
    end
    if #data == 0 then
        data[1] = { texts = { "|cff888888Nothing in this category.|r" } }
    end
    return data
end

-------------------------------------------------------------------
-- A category page: sub-categories left, statistics right
-------------------------------------------------------------------
local function CategoryPage(key, missingText)
    local page = ns.NewPage(key)
    local spec = ns.CATEGORY_TABS[key]
    local LEFT_W = 220
    local bodyW = 888   -- the window's body: 920 less two margins

    local left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT", 0, -4)
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(LEFT_W)
    local cats = NewList(left, { { title = "Category", w = LEFT_W - 24 } })

    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", LEFT_W + 16, -4)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    local RW = bodyW - LEFT_W - 16 - 24
    local stats = NewList(right, {
        { title = "Statistic", w = RW - 260 },
        { title = "Value", w = 130, justify = "RIGHT" },
        { title = "", w = 130, justify = "RIGHT" },
    })

    local note = Font(page, 13)
    note:SetPoint("CENTER")
    note:SetTextColor(0.6, 0.6, 0.6)

    local chosen
    function page:Refresh()
        local root = FindCategory(spec)
        left:SetShown(root ~= nil)
        right:SetShown(root ~= nil)
        if not root then
            note:SetText(missingText)
            note:Show()
            return
        end
        note:Hide()
        local tree = Tree(root)
        if not chosen or not ns.catById[chosen] then chosen = root.id end
        local data = {}
        for _, t in ipairs(tree) do
            local c = t.cat
            local label = (" "):rep(t.depth * 3) .. (t.depth == 0 and "All of " or "") .. c.name
            data[#data + 1] = {
                texts = { label },
                colors = { c.id == chosen and { 1, 1, 1 } or { GOLD[1], GOLD[2], GOLD[3] } },
                onClick = function()
                    chosen = c.id
                    page:Refresh()
                end,
            }
        end
        cats:Set(data)
        local other = ns.other ~= nil
        stats:SetTitles(ns.catById[chosen].name, other and (ns.other.name or "Them") or "Value", other and "You" or "")
        stats:Set(StatRows(ns.catById[chosen], other))
    end
    return page
end

CategoryPage("raids", "The game has no Dungeons & Raids statistics here.\n/stats cats lists what it has.")
CategoryPage("pvp", "The game has no Player vs. Player statistics here.\n/stats cats lists what it has.")

-------------------------------------------------------------------
-- Skills: professions and skill lines, beside the Skills category
-------------------------------------------------------------------
do
    local page = ns.NewPage("skills")
    local half = 420

    local left = CreateFrame("Frame", nil, page)
    left:SetPoint("TOPLEFT", 0, -4)
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(half)
    local skills = NewList(left, {
        { title = "Skill", w = half - 24 - 110 },
        { title = "Rank", w = 110, justify = "RIGHT" },
    })

    local right = CreateFrame("Frame", nil, page)
    right:SetPoint("TOPLEFT", half + 20, -4)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    local stats = NewList(right, {
        { title = "Statistic", w = 444 - 24 - 220 },
        { title = "Value", w = 110, justify = "RIGHT" },
        { title = "", w = 110, justify = "RIGHT" },
    })

    local function SkillLines()
        local data = {}
        local profs = ns.Professions()
        if #profs > 0 then
            data[#data + 1] = { texts = { "Professions" }, header = true }
            for _, p in ipairs(profs) do
                data[#data + 1] = { texts = { "   " .. p.name, ("%d / %d"):format(p.rank, p.max) } }
            end
        end
        if GetNumSkillLines and GetSkillLineInfo then
            for i = 1, GetNumSkillLines() do
                local name, header, _, rank, _, _, max = GetSkillLineInfo(i)
                if name then
                    if header then
                        data[#data + 1] = { texts = { name }, header = true }
                    else
                        data[#data + 1] = { texts = { "   " .. name,
                            (max and max > 0) and ("%d / %d"):format(rank or 0, max) or tostring(rank or "") } }
                    end
                end
            end
        end
        if #data == 0 then data[1] = { texts = { "|cff888888No skills to show.|r" } } end
        return data
    end

    function page:Refresh()
        local other = ns.other ~= nil
        if other then
            skills:Set({ { texts = { "|cff888888Skills are not shown for other players.|r" } } })
        else
            skills:Set(SkillLines())
        end
        local cat = FindCategory(ns.CATEGORY_TABS.skills)
        right:SetShown(cat ~= nil)
        if cat then
            stats:SetTitles(cat.name, other and (ns.other.name or "Them") or "Value", other and "You" or "")
            local data = {}
            for _, t in ipairs(Tree(cat)) do
                if t.depth > 0 then data[#data + 1] = { texts = { t.cat.name }, header = true } end
                for _, row in ipairs(StatRows(t.cat, other)) do data[#data + 1] = row end
            end
            stats:Set(data)
        end
    end
end

-------------------------------------------------------------------
-- Characters: everyone this account has played
-------------------------------------------------------------------
do
    local page = ns.NewPage("chars")
    local cols = { { title = "Character", w = 180 }, { title = "Level", w = 50, justify = "CENTER" } }
    for _, key in ipairs(ns.CHAR_COLS) do
        cols[#cols + 1] = { title = ns.STATS[key].label, w = 96, justify = "RIGHT" }
    end
    cols[#cols + 1] = { title = "Seen", w = 40, justify = "RIGHT" }
    local holder = CreateFrame("Frame", nil, page)
    holder:SetPoint("TOPLEFT", 0, -4)
    holder:SetPoint("BOTTOMRIGHT", 0, 22)
    local list = NewList(holder, cols)

    local hint = Font(page, 11)
    hint:SetPoint("BOTTOMLEFT", 4, 2)
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetText("Each character saves its numbers while you play it. Right click a character to forget it.")

    local function Ago(t)
        local s = time() - (t or 0)
        if s < 3600 then return "now" end
        if s < 86400 then return math.floor(s / 3600) .. "h" end
        return math.floor(s / 86400) .. "d"
    end

    function page:Refresh()
        local me = ns.CharKey()
        local entries = {}
        for key, snap in pairs(DeckUIForeverStatsDB.chars) do entries[#entries + 1] = { key = key, snap = snap } end
        table.sort(entries, function(a, b)
            if (a.key == me) ~= (b.key == me) then return a.key == me end
            if (a.snap.level or 0) ~= (b.snap.level or 0) then return (a.snap.level or 0) > (b.snap.level or 0) end
            return a.key < b.key
        end)
        local data = {}
        for _, e in ipairs(entries) do
            local s = e.snap
            local c = s.class and (C_ClassColor and C_ClassColor.GetClassColor(s.class) or RAID_CLASS_COLORS[s.class])
            local texts = { (s.name or e.key) .. (e.key == me and " |cff888888(you)|r" or ""), tostring(s.level or "?") }
            for _, key in ipairs(ns.CHAR_COLS) do
                texts[#texts + 1] = ns.Text(key, s.v and s.v[key])
            end
            texts[#texts + 1] = e.key == me and "" or Ago(s.updated)
            data[#data + 1] = {
                texts = texts,
                colors = { c and { c.r, c.g, c.b } or nil },
                onClick = function(_, button)
                    if button == "RightButton" and e.key ~= me then
                        DeckUIForeverStatsDB.chars[e.key] = nil
                        print("DeckUIForever Stats: " .. e.key .. " forgotten.")
                        page:Refresh()
                    end
                end,
                onEnter = function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(s.name or e.key)
                    GameTooltip:AddLine(("Level %s %s, %s"):format(tostring(s.level or "?"), s.race or "", s.realm or ""), 1, 1, 1)
                    for _, key in ipairs({ "goldLoot", "goldQuest", "goldAH", "dungeons", "flights", "duelsWon" }) do
                        GameTooltip:AddDoubleLine(ns.STATS[key].label, ns.Text(key, s.v and s.v[key]), 0.8, 0.8, 0.8, 1, 1, 1)
                    end
                    GameTooltip:Show()
                end,
            }
        end
        if #data == 0 then data[1] = { texts = { "|cff888888Nothing saved yet.|r" } } end
        list:Set(data)
    end
end
