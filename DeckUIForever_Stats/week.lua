local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- The tab "This week": the Week module's table in this window
-------------------------------------------------------------------
-- Owner 2026-12-03: "bitte die weekly Seite ins Stat Modul integrieren".
-- The Week module keeps collecting and drawing; its table sits on a sheet
-- that D.WeekSheet (Week's window.lua) moves onto this page. While Stats is
-- loaded, /week, the Week dock button and the hub's key binding open this
-- tab (D.StatsWeek). With the Week module off the page says so and offers
-- to switch it on.
-------------------------------------------------------------------
local page = ns.NewPage("week")

local hint = ns.Font(page, 13)
hint:SetPoint("CENTER", 0, 20)
hint:SetTextColor(0.8, 0.8, 0.8)
hint:SetText("The week overview comes from the module Week, which is off.")

local turnOn = ns.TextButton(page, "Turn on the module Week", 220, 24, function()
    if InCombatLockdown() then
        print("DeckUIForever: the module Week can be turned on after the fight.")
        return
    end
    D.SetModuleEnabled("Week", true)
    -- the module starts at its own ADDON_LOADED; show it a moment later
    C_Timer.After(0.2, function() if page:IsVisible() then page:Refresh(true) end end)
end)
turnOn:SetPoint("TOP", hint, "BOTTOM", 0, -12)

local shown = false   -- the sheet was put here since the page last opened

function page:Refresh(fresh)
    local ready = D.WeekSheet and DeckUIForeverWeekDB
    hint:SetShown(not ready)
    turnOn:SetShown(not ready)
    if not ready then return end
    D.WeekSheet(self, fresh or not shown)
    shown = true
end

page:HookScript("OnHide", function() shown = false end)

-- /week, the Week dock button and the key binding while Stats is loaded:
-- the window on this tab, or closed when it is already showing it
function D.StatsWeek()
    if ns.win:IsShown() and ns.CurrentTab() == "week" then
        ns.win:Hide()
        return
    end
    ns.SelectTab("week")
    ns.Show()
end
