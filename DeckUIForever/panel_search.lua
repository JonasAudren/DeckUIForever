local D = DeckUIForever

local panel = D.panel
local P = D.PanelParts
local scroll, pageTitle, PageName = P.scroll, P.pageTitle, P.PageName
local PAGE_W, SIDE_W, GOLD = P.PAGE_W, P.SIDE_W, P.GOLD

-------------------------------------------------------------------
-- Search: any option of any page by a word
-------------------------------------------------------------------
-- Owner 2026-11-12 (the third menu review: some 240 options on 30 pages,
-- "da verliert man den Überblick"). A field above the sidebar; while it
-- holds text the page area lists every option whose name, explanation,
-- page or section holds all the words typed. A click opens the page,
-- scrolls to the option and marks it for a moment - with the fine-tuning
-- on show for that visit if the option is part of it.
--
-- The index is read from what the Flows recorded (widgets.lua): pages
-- build on their first show, so the first search builds the ones not
-- seen yet. A module that is off has no page - its stand-in is found by
-- the module's name and description.
local searchBox = CreateFrame("EditBox", "DeckUIForeverPanelSearch", panel)
searchBox:SetPoint("TOPLEFT", 8, -40)
searchBox:SetSize(SIDE_W, 24)
D.FlatBox(searchBox, 0.6, 0.2)
searchBox:SetAutoFocus(false)
searchBox:SetFont(D.FONT, 12, "OUTLINE")
searchBox:SetTextInsets(8, 24, 0, 0)
searchBox:SetMaxLetters(40)
local searchHint = searchBox:CreateFontString(nil, "OVERLAY")
searchHint:SetFont(D.FONT, 12, "OUTLINE")
searchHint:SetPoint("LEFT", 8, 0)
searchHint:SetTextColor(0.5, 0.5, 0.5)
searchHint:SetText("Search options ...")
local searchClear = CreateFrame("Button", nil, searchBox)
searchClear:SetSize(20, 20)
searchClear:SetPoint("RIGHT", -2, 0)
searchClear.text = searchClear:CreateFontString(nil, "OVERLAY")
searchClear.text:SetFont(D.FONT, 12, "OUTLINE")
searchClear.text:SetPoint("CENTER")
searchClear.text:SetTextColor(0.7, 0.7, 0.7)
searchClear.text:SetText("x")
searchClear:Hide()

local results = CreateFrame("Frame", nil, scroll)
results:SetSize(PAGE_W, 10)
results:Hide()
local resultRows = {}
local resultNote = results:CreateFontString(nil, "OVERLAY")
resultNote:SetFont(D.FONT, 12, "OUTLINE")
resultNote:SetPoint("TOP", 0, -8)
resultNote:SetWidth(PAGE_W - 40)
resultNote:SetTextColor(0.7, 0.7, 0.7)
local MAX_RESULTS = 40

-- the gold mark on the option a result led to
local flash = CreateFrame("Frame", nil, panel)
flash:Hide()
local flashTex = flash:CreateTexture(nil, "BACKGROUND")
flashTex:SetAllPoints()
flashTex:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.22)
local flashAnim = flash:CreateAnimationGroup()
local fade = flashAnim:CreateAnimation("Alpha")
fade:SetFromAlpha(1)
fade:SetToAlpha(0)
fade:SetStartDelay(0.8)
fade:SetDuration(1.2)
flashAnim:SetScript("OnFinished", function() flash:Hide() end)

local function Jump(content, item)
    if not (content:IsShown() and item.at) then return end
    local max = math.max(0, content:GetHeight() - scroll:GetHeight())
    scroll:SetVerticalScroll(math.min(max, math.max(0, -item.at - 30)))
    flashAnim:Stop()
    flash:SetParent(content)
    flash:ClearAllPoints()
    flash:SetPoint("TOPLEFT", content, "TOPLEFT", 4, item.at + 2)
    flash:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, item.at + 2)
    flash:SetHeight(math.max(20, item.h))
    flash:SetFrameLevel(content:GetFrameLevel())
    flash:SetAlpha(1)
    flash:Show()
    flashAnim:Play()
end

-- where a page lives, as the sidebar shows it: "Unit frames > Player"
local function PagePath(key)
    local parent = D.PAGE_PARENT[key]
    return parent and (PageName(parent) .. " > " .. PageName(key)) or PageName(key)
end

local function Index()
    local list = {}
    for _, key in ipairs(panel.tabOrder) do
        local c = panel.contents[key]
        if c.def.stub then
            list[#list + 1] = { page = key, text = PageName(key), tip = D.MODULE_DESCRIPTIONS[key],
                                where = "Module, switched off" }
        else
            if not c.built then
                c.built = true
                if c.def.build then xpcall(c.def.build, geterrorhandler(), c) end
            end
            list[#list + 1] = { page = key, text = PageName(key), where = "Page",
                                tip = D.MODULE_DESCRIPTIONS[key] }
            for _, f in ipairs(c.flows or {}) do
                for _, it in ipairs(f.items) do
                    for _, t in ipairs(it.texts or {}) do
                        if type(t[1]) == "string" then
                            list[#list + 1] = { page = key, text = t[1], tip = t[2], item = it,
                                                where = PagePath(key) .. (it.section and (" > " .. it.section) or "") }
                        end
                    end
                end
            end
        end
    end
    return list
end

local function Matches(query)
    local words = {}
    for w in query:lower():gmatch("%S+") do words[#words + 1] = w end
    local found = {}
    for order, e in ipairs(Index()) do
        local name = e.text:lower()
        local all = name .. " " .. (e.tip or ""):lower() .. " " .. e.where:lower()
        local inAll, inName = true, true
        for _, w in ipairs(words) do
            if not all:find(w, 1, true) then inAll = false break end
            if not name:find(w, 1, true) then inName = false end
        end
        if inAll then
            e.rank = (inName and 0 or 1) * 10000 + order   -- the name first, then the explanation
            found[#found + 1] = e
        end
    end
    table.sort(found, function(a, b) return a.rank < b.rank end)
    return found
end

local function ResultRow(i)
    local b = resultRows[i]
    if b then return b end
    b = CreateFrame("Button", nil, results)
    b:SetSize(PAGE_W - 12, 36)
    b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 38)
    D.FlatBox(b, 0.5, 0.2)
    b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
    b.title = b:CreateFontString(nil, "OVERLAY")
    b.title:SetFont(D.FONT, 13, "OUTLINE")
    b.title:SetPoint("TOPLEFT", 8, -4)
    b.title:SetPoint("RIGHT", -8, 0)
    b.title:SetJustifyH("LEFT")
    b.title:SetWordWrap(false)
    b.where = b:CreateFontString(nil, "OVERLAY")
    b.where:SetFont(D.FONT, 11, "OUTLINE")
    b.where:SetPoint("TOPLEFT", 8, -20)
    b.where:SetPoint("RIGHT", -8, 0)
    b.where:SetJustifyH("LEFT")
    b.where:SetWordWrap(false)
    b.where:SetTextColor(0.6, 0.6, 0.6)
    b:SetScript("OnClick", function(self)
        local e = self.entry
        local content = panel.contents[e.page]
        if e.item and e.item.more and not DeckUIForeverDB.showAllOptions then
            content.reveal = true
            panel.revealFor = e.page
        end
        panel:ShowTab(e.page)
        if e.item then
            C_Timer.After(0.05, function() Jump(content, e.item) end)
        end
    end)
    b:SetScript("OnEnter", function(self)
        local e = self.entry
        if not (e and e.tip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(e.text, 1, 0.82, 0)
        GameTooltip:AddLine(e.tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    resultRows[i] = b
    return b
end

local function ShowSearch(query)
    panel.searching = true
    for _, content in pairs(panel.contents) do content:Hide() end
    scroll:SetScrollChild(results)
    results:Show()
    scroll:SetVerticalScroll(0)
    pageTitle:SetText("Search")
    local found = Matches(query)
    local n = math.min(#found, MAX_RESULTS)
    for i = 1, n do
        local b = ResultRow(i)
        b.entry = found[i]
        b.title:SetText(found[i].text)
        b.where:SetText(found[i].where)
        b:Show()
    end
    for i = n + 1, #resultRows do resultRows[i]:Hide() end
    resultNote:ClearAllPoints()
    resultNote:SetPoint("TOP", 0, -10 - n * 38)
    if #found == 0 then
        resultNote:SetText(("Nothing found for \"%s\". Try a shorter word - the names are English, such as \"buff\", \"size\" or \"raid\"."):format(query))
    elseif #found > MAX_RESULTS then
        resultNote:SetText(("%d more - add a word to narrow it down."):format(#found - MAX_RESULTS))
    else
        resultNote:SetText("Click a line to go there.")
    end
    results:SetHeight(n * 38 + 60)
    if D.UpdateModuleSwitch then D.UpdateModuleSwitch() end
    D.UpdateFooter()
end

-- back to the pages; ShowTab calls this before it shows one
function panel.EndSearch()
    if not panel.searching then return end
    panel.searching = false
    results:Hide()
    searchBox:SetText("")
    searchBox:ClearFocus()
end

searchBox:SetScript("OnTextChanged", function(self)
    local text = strtrim(self:GetText() or "")
    searchHint:SetShown(text == "")
    searchClear:SetShown(text ~= "")
    if text ~= "" then
        ShowSearch(text)
    elseif panel.searching then
        panel.searching = false
        results:Hide()
        panel:ShowTab(panel.current)
    end
end)
searchBox:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
end)
searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
searchClear:SetScript("OnClick", function()
    searchBox:SetText("")
    searchBox:ClearFocus()
end)
panel:HookScript("OnHide", function() panel.EndSearch() end)
