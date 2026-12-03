local ADDON, ns = ...
local D = DeckUIForever

local db = function() return DeckUIForeverStatsDB end

D.RegisterModule("Stats", {
    title = "Stats",
    build = function(c)
        local f = D.Flow(c)
        f:Hint("Your character's statistics in one window: kills, quests, deaths, gold, fights, travel, PvP and professions, with what you gained this session in green. Also for a targeted player, for all your characters side by side, and the week overview of the module Week as the tab \"This week\".")

        f:Label("Statistics")
        f:Button("Open the statistics", function() ns.Toggle() end,
            "Also /stats, or the button in the dock.")
        f:Checkbox("Button in the dock", db, "showButton",
            function() ns.UpdateButton() end,
            "A round button in DeckUIForever's dock that opens the statistics. The dock itself is on the Screen page.")
        f:More()
        f:Checkbox("Open with Blizzard's inspect", db, "withInspect", function() if ns.UpdateFooter then ns.UpdateFooter() end end,
            "When you inspect a player, this window opens with their statistics. The same as \"With Inspect\" at the window's foot.")
        f:Gap(4)
        f:Hint("Target: shows a player's statistics if they are close to you. /stats session starts the green numbers anew; /stats ids lists which of the game's statistics were found.")
    end,
})

D.PAGE_FRAMES.Stats = { "Stats" }
D.PAGE_RESET.Stats = { db = "DeckUIForeverStatsDB", keep = { chars = true } }
