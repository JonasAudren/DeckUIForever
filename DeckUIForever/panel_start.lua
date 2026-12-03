local D = DeckUIForever

local panel = D.panel
local P = D.PanelParts
local GOLD, ModuleLoaded, ModuleState = P.GOLD, P.ModuleLoaded, P.ModuleState

-------------------------------------------------------------------
-- "Start": a guided first page - presets, the modules with their switches, help
-------------------------------------------------------------------
D.PAGE_NAMES.General = "Start"

-- one line per module for the Start page; MODULE_DESCRIPTIONS has the long one
D.MODULE_SHORT = {
    Orbs     = "Health and resources of you, your target, party and raid - as orbs or Final Fantasy bars.",
    Bars     = "The action bars in the Final Fantasy XIV look, for keyboard and mouse.",
    Pad      = "Blizzard's controller bar on the Steam Deck in the same look.",
    Spec     = "A small bar to switch between your talent groups.",
    Bags     = "All bags in one sorted window, and the bank to match.",
    Quests   = "A cleaner quest tracker in place of Blizzard's.",
    Questing = "Quest help: dialogs on autopilot, the best reward marked, a quest compendium.",
    Map      = "A square or round minimap and a tidier world map.",
    Tooltip  = "The tooltip in the same look, with a few extra lines.",
    Nav      = "A compass, the distance to your goal and /way waypoints.",
    Week     = "Lockouts and weekly goals of all your characters.",
    Combat   = "Swing timer, breath timers, loss of control and threat.",
    Stats    = "Kills, quests, deaths, gold and more - yours, a target's, all characters'.",
    Chat     = "A calmer chat with links to copy, keyword alerts and quick phrases.",
}

-- the modules by what they are for, in the order a new player meets them
local START_GROUPS = {
    { "Frames",           { "Orbs", "Combat" } },
    { "Action bars",      { "Bars", "Pad", "Spec" } },
    { "Quests and world", { "Quests", "Questing", "Map", "Nav" } },
    { "Bags and info",    { "Bags", "Tooltip", "Week", "Stats", "Chat" } },
}

local function ToggleModule(key)
    local on = not DeckUIForeverDB.modules[key]
    D.SetModuleEnabled(key, on)
    -- a module once loaded stays until the reload
    D.NeedReload("module:" .. key, not on and ModuleLoaded(key))
end

-- A module on the Start page: the switch, the name, one line on what it
-- does. A click on the row opens the module's page.
local function ModuleRow(c, y, key)
    local row = CreateFrame("Button", nil, c)
    row:SetSize(380, 44)
    row:SetPoint("TOP", 0, y)
    D.FlatBox(row, 0.5, 0.2)
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    row:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
    local toggle = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    toggle:SetSize(50, 22)
    toggle:SetPoint("LEFT", 8, 0)
    toggle:GetFontString():SetFont(D.FONT, 12, "OUTLINE")
    D.FlattenButton(toggle)
    local name = row:CreateFontString(nil, "OVERLAY")
    name:SetFont(D.FONT, 13, "OUTLINE")
    name:SetPoint("TOPLEFT", 68, -5)
    name:SetText(D.PAGE_NAMES[key] or key)
    local state = row:CreateFontString(nil, "OVERLAY")
    state:SetFont(D.FONT, 11, "OUTLINE")
    state:SetPoint("LEFT", name, "RIGHT", 8, 0)
    state:SetTextColor(1, 0.82, 0)
    local desc = row:CreateFontString(nil, "OVERLAY")
    desc:SetFont(D.FONT, 11, "OUTLINE")
    desc:SetPoint("TOPLEFT", 68, -21)
    desc:SetWidth(304)
    desc:SetJustifyH("LEFT")
    desc:SetJustifyV("TOP")
    desc:SetHeight(22)
    desc:SetTextColor(0.7, 0.7, 0.7)
    desc:SetText(D.MODULE_SHORT[key] or D.MODULE_DESCRIPTIONS[key] or "")
    row:SetScript("OnClick", function() panel:ShowTab(key) end)
    D.Tip(row, D.PAGE_NAMES[key] or key, D.MODULE_DESCRIPTIONS[key])
    toggle:SetScript("OnClick", function()
        ToggleModule(key)
        D.RefreshWidgets(c)
    end)
    D.Tip(toggle, D.PAGE_NAMES[key] or key, "Switches the module on or off. On, it loads at once; off, it goes with the next reload.")
    function row:Refresh()
        local text = ModuleState(key)
        local on = DeckUIForeverDB.modules[key]
        toggle:SetText(on and "|cff33ff33On|r" or "|cff888888Off|r")
        toggle:SetEnabled(D.ModuleExists(key))
        -- only what On and Off do not say already
        state:SetText((text == "On" or text == "Off") and "" or text)
        name:SetTextColor(on and 1 or 0.6, on and 1 or 0.6, on and 1 or 0.6)
    end
    return row
end

-- Presets (owner 2026-11-12: "ja, mit Rückfrage"): a way of playing in one
-- click. modules: what goes on and off, everything not named stays; orbs:
-- settings of the unit frames written as they are (the module fills the
-- rest with its defaults); deckOrbs: the same, on the Steam Deck only. The
-- dialog lists what would change; accepting applies it and reloads.
local PRESETS = {
    keyboard = {
        text = "Keyboard and mouse",
        tip = "Unit frames, the action bars in the Final Fantasy XIV look, bags, quest tracker, maps and tooltip. The controller bars go off.",
        modules = { Orbs = true, Bars = true, Bags = true, Quests = true, Map = true, Tooltip = true,
                    Pad = false },
    },
    deck = {
        text = "Steam Deck",
        tip = "Unit frames, Blizzard's controller bar in our look, bags, quest tracker, maps and tooltip. The keyboard's action bars go off.",
        modules = { Orbs = true, Pad = true, Bags = true, Quests = true, Map = true, Tooltip = true,
                    Bars = false },
    },
    healer = {
        text = "I am a healer",
        tip = "Adds the healer's tools to whatever you have: our party list with your HoTs, heals and cures to click on every row, a line for pets and for a target outside the group, and the missing buffs. On the Steam Deck also Deck Heal.",
        modules = { Orbs = true },
        -- the party list as the healer's window (partyheal.lua) since 2026-11-26;
        -- before, this button switched the HoT window on
        orbs = { showParty = true, partyHeal = true, hotPets = true, hotStranger = true, buffCheck = true },
        orbsText = "On the \"Group\" page: our party list in place of Blizzard's, with your HoTs, heals, cures and resurrection as icons to click on every row, pets under their owners and a line for a target outside the group, and the buffs of yours a member lacks, to click.",
        deckOrbs = { padHeal = true },
        deckText = "On this Steam Deck also Deck Heal: hold L, pick a friend with the D-pad, heal with A, X, Y, B.",
    },
}

-- what a preset would change right now, as the dialog's text; nil when nothing
local function PresetChanges(p)
    local on, off = {}, {}
    for _, key in ipairs(D.MODULE_ORDER) do
        local want = p.modules[key]
        if want ~= nil and D.ModuleExists(key) and (DeckUIForeverDB.modules[key] and true or false) ~= want then
            table.insert(want and on or off, D.PAGE_NAMES[key] or key)
        end
    end
    local lines = {}
    if #on > 0 then lines[#lines + 1] = "Switches on: " .. table.concat(on, ", ") .. "." end
    if #off > 0 then lines[#lines + 1] = "Switches off: " .. table.concat(off, ", ") .. "." end
    local function Differs(keys)
        local odb = DeckUIForeverOrbsDB
        for k, v in pairs(keys or {}) do
            if not odb or odb[k] ~= v then return true end
        end
        return false
    end
    if Differs(p.orbs) then lines[#lines + 1] = p.orbsText end
    if D.IsDeck() and Differs(p.deckOrbs) then lines[#lines + 1] = p.deckText end
    if #lines == 0 then return nil end
    return table.concat(lines, "\n\n")
end

local function ApplyPreset(p)
    if InCombatLockdown() then
        print("DeckUIForever: not in combat - try again after the fight.")
        return
    end
    for _, key in ipairs(D.MODULE_ORDER) do
        local want = p.modules[key]
        if want ~= nil and D.ModuleExists(key) and (DeckUIForeverDB.modules[key] and true or false) ~= want then
            D.SetModuleEnabled(key, want)
        end
    end
    if p.orbs or p.deckOrbs then
        -- the module fills what is missing with its defaults as it loads
        DeckUIForeverOrbsDB = DeckUIForeverOrbsDB or {}
        for k, v in pairs(p.orbs or {}) do DeckUIForeverOrbsDB[k] = v end
        if D.IsDeck() then
            for k, v in pairs(p.deckOrbs or {}) do DeckUIForeverOrbsDB[k] = v end
        end
    end
    C_UI.Reload()
end

local function PresetButton(id)
    local p = PRESETS[id]
    return { text = p.text, title = p.text, tip = p.tip, onClick = function()
        local changes = PresetChanges(p)
        if not changes then
            D.Dialog({ width = 360, accept = OKAY or "OK",
                       text = ("\"%s\" is set up already - nothing to change."):format(p.text) })
            return
        end
        D.Dialog({
            width = 360, accept = "Apply and reload",
            text = ("%s\n\n%s\n\nEverything else stays as it is. The game reloads to apply it."):format(p.text, changes),
            onAccept = function() ApplyPreset(p) end,
        })
    end }
end

panel:AddTab("General", {
    title = "Start",
    build = function(c)
        local db = function() return DeckUIForeverDB end
        local f = D.Flow(c)
        c.widgets = c.widgets or {}

        f:Hint("DeckUIForever is a set of modules. Switch on what you want and leave the rest off. Three steps get you started.")

        f:Gap(4)
        f:Label("1. How do you play?")
        f:Pair(PresetButton("keyboard"), PresetButton("deck"))
        f:Pair(PresetButton("healer"))
        f:Hint("Each button shows what it would change and asks first. You can change every bit of it afterwards.")

        f:Gap(4)
        f:Label("2. Your modules")
        f:Hint("On or Off switches a module. Click its row to open its page. Only modules that are on are listed on the left.")
        local listed = {}
        local function Group(title, keys)
            local any = false
            for _, key in ipairs(keys) do
                if D.MODULE_ADDONS[key] and not listed[key] then
                    if not any then
                        any = true
                        f:Add(18, function(parent, y)
                            local fs = parent:CreateFontString(nil, "OVERLAY")
                            fs:SetFont(D.FONT, 11, "OUTLINE")
                            fs:SetPoint("TOPLEFT", 8, y - 2)
                            fs:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
                            fs:SetText(title:upper())
                            return fs
                        end)
                    end
                    listed[key] = true
                    table.insert(c.widgets, f:Add(48, function(parent, y) return ModuleRow(parent, y, key) end))
                end
            end
        end
        for _, group in ipairs(START_GROUPS) do Group(group[1], group[2]) end
        Group("More", D.MODULE_ORDER)   -- a module no group names

        f:Gap(8)
        f:Label("3. Make it yours")
        local moveAll, allOptions = f:Pair(
            { text = "Move frames", title = "Move frames",
              tip = "Unlocks every frame of DeckUIForever to drag it to a new place; click again to lock. A page's own frames: the Move button at the bottom of that page.",
              onClick = function(b)
                  D.SetUnlocked(not D.unlocked)
                  b:SetText(D.unlocked and "Lock frames" or "Move frames")
                  D.UpdateFooter()
              end },
            { text = "All options", title = "All options",
              tip = "Every page shows its important options first. This shows the fine-tuning as well - sizes, looks, special cases - or folds it away again.",
              onClick = function(b)
                  D.SetShowAll(not DeckUIForeverDB.showAllOptions)
                  b:SetText(DeckUIForeverDB.showAllOptions and "Fewer options" or "All options")
              end })
        function moveAll:Refresh() self:SetText(D.unlocked and "Lock frames" or "Move frames") end
        function allOptions:Refresh() self:SetText(DeckUIForeverDB.showAllOptions and "Fewer options" or "All options") end
        table.insert(c.widgets, moveAll)
        table.insert(c.widgets, allOptions)
        f:Hint("Looking for something? Type a word into the search field at the top left, for example \"buff\" or \"size\". Screen pieces, nameplates and Blizzard's windows have pages of their own under General.")

        f:Gap(8)
        f:Label("Help")
        f:Checkbox("Minimap button", db, "showMinimap", function(v) D.SetMinimapShown(v) end,
            "Left click opens these settings, Shift-click the week overview.")
        -- the error collector (errors.lua), with how many it holds
        local errBtn = f:Button("Lua errors", function() D.ShowErrors() end,
            "Every Lua error since login, from any addon, ready to copy. Also /df errors.")
        function errBtn:Refresh() self:SetText(("Lua errors (%d)"):format(D.ErrorCount())) end
        table.insert(c.widgets, errBtn)
    end,
})
