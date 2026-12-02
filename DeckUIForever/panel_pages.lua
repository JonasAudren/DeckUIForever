local D = DeckUIForever

local panel = D.panel
local StubPage = D.PanelParts.StubPage

-------------------------------------------------------------------
-- The hub's own pages: Screen, Targets, Windows, Loot, Devices
-------------------------------------------------------------------
-- Split out of panel.lua (quality check 2026-12-01, step 7); the Start
-- page is panel_start.lua. Last, the stand-ins of the modules not loaded.
-------------------------------------------------------------------

-- The Overview's three sub-pages (the menu review, 2026-10-28). Each
-- option below lives in a file of its own - an option shows when its file
-- has loaded, so a file left out of the .toc takes its option with it.
local hubDB = function() return DeckUIForeverDB end

panel:AddTab("Screen", {
    title = "Screen",
    build = function(c)
        local db, f = hubDB, D.Flow(c)
        f:Hint("Final Fantasy XIV's pieces around the screen. Move each with Move below.")
        if D.ApplyInfoBars then
            f:Label("Server info")
            f:Checkbox("Server info", db, "infoServer", function() D.ApplyInfoBars() end,
                "A line at the top right: your realm, a letter when mail waits, your latency and the time. The two buttons below pick what it shows.")
            -- what the server line shows, each value on its own switch
            local onOff = { [true] = "on", [false] = "off" }
            local function Part(key)
                return { label = D.INFO_PART_NAMES[key], values = { true, false }, names = onOff,
                         get = function() return D.InfoParts()[key] end,
                         set = function(v) D.InfoParts()[key] = v; D.ApplyInfoBars() end }
            end
            f:More()
            for i = 1, #D.INFO_PARTS, 2 do
                f:Cycles(Part(D.INFO_PARTS[i]), Part(D.INFO_PARTS[i + 1]))
            end
            f:Label("Gold and bags")
            f:Checkbox("Gold", db, "infoGold", function() D.ApplyInfoBars() end,
                "The gold you carry, with a coin. Hover it for the exact amount.")
            f:Checkbox("Bag overview", db, "infoBags", function() D.ApplyInfoBars() end,
                "A block of dots per bag, bright for a used slot, and the number of free slots. Click it to open your bags.")
            f:More()
            f:Checkbox("Hide Blizzard's bag buttons", db, "hideBagBar", function() D.ApplyInfoBars() end,
                "The backpack and bag slots at the bottom right go away; the bag overview takes their place. Your bag key still opens the bags.")
        end
        if D.ApplyMainMenu then
            f:Label("Main menu")
            f:Checkbox("Main menu as round buttons", db, "mainMenu", function() D.ApplyMainMenu() end,
                "The game's menu buttons as a row of round buttons with a gold ring. Blizzard's own row goes away.")
        end
        if D.ApplyDock then
            f:Label("Dock")
            f:Checkbox("DeckUIForever's dock", db, "dock", function() D.ApplyDock() end,
                "A small panel with round buttons for the settings, the week overview and the quest compendium, as the modules are on. Drag it by any button, or move it with Move below.")
        end
        -- shamans only (GitHub issue 2)
        if D.ApplyTotemTimers and D.TotemTimersAvailable() then
            f:Label("Totems")
            f:Checkbox("Totem timers", db, "totemTimers", function() D.ApplyTotemTimers() end,
                "A small row of icons for your standing totems - fire, earth, water, air - each with the time it has left. Move it with Move below.")
        end
        if D.ApplyCooldownManager and D.CooldownManagerAvailable() then
            f:Label("Cooldown manager")
            f:Checkbox("Blizzard's Cooldown Manager in DeckUIForever's look", db, "cdManager", function() D.ApplyCooldownManager() end,
                "The game's own bars for your cooldowns and tracked buffs, with square icons and DeckUIForever's numbers in place of the round frames. Switching it on also switches Blizzard's Cooldown Manager on. Move the bars in the game's Edit Mode. Switching it off needs a reload.")
            f:Button("Choose the spells", function() D.OpenCooldownSettings() end,
                "Opens the game's own window where you pick which spells and buffs stand in which bar.")
        end
        if D.CameraIsMax() ~= nil then
            f:Label("Camera")
            local function CameraText()
                return D.CameraIsMax() and "Camera: back to normal distance" or "Camera: maximum distance"
            end
            c.widgets = c.widgets or {}
            local camBtn = f:Button(CameraText(), function()
                D.SetCameraMax(not D.CameraIsMax())
                D.RefreshWidgets(c)
            end, "Lets the camera zoom out further than the game's own slider allows, and zooms out at once. Press again to go back to the game's default limit. The game remembers it; /df camera prints the value.")
            function camBtn:Refresh() self:SetText(CameraText()) end
            table.insert(c.widgets, camBtn)
        end
    end,
})

panel:AddTab("Targets", {
    title = "Targets",
    build = function(c)
        local db, f = hubDB, D.Flow(c)
        f:Hint("What marks enemies and your target in the world.")
        if D.ApplyPlates then
            f:Label("Nameplates")
            f:Checkbox("Enemy nameplates like Final Fantasy XIV", db, "xivPlates", function() D.ApplyPlates() end,
                "Over each enemy only its level, marker, name and a thin red health bar. Clicking a plate still targets.")
            f:Checkbox("Friendly nameplates too", db, "xivPlatesFriendly", function() D.ApplyPlates() end,
                "With the Final Fantasy XIV nameplates on: friends get the same look in green - party members, and the friend your next heal would go to. Off, friends keep Blizzard's nameplate.")
            f:More()
            f:Checkbox("In dungeons: friends as names only", db, "xivPlatesNameOnly", function() D.ApplyPlates() end,
                "In dungeons and raids the game lets no addon touch a friend's nameplate, so ours cannot be drawn there. On, Blizzard's plate shrinks to the name alone - no bar, frame or level. Outside, your own setting returns.")
            f:Checkbox("Keep the nameplates apart", db, "plateSpace", function() D.ApplyPlates() end,
                "The game stacks the plates instead of letting them overlap.")
        end
        if D.ApplyRankMarks then
            f:Basic()
            f:Checkbox("Elite, rare and boss marks", db, "rankMarks", function() D.ApplyRankMarks() end,
                "A diamond before the name: gold for an elite, silver with a star for a rare, red with a crown for a boss. On the nameplates, the enemy list and the target bar.")
        end
        if D.ApplyTargetArrow then
            f:Label("Your target")
            f:Checkbox("Arrow over your target", db, "targetArrow", function() D.ApplyTargetArrow() end,
                "An arrowhead bobbing over your target's nameplate: red for an enemy, green for a friend. Needs the target's nameplate.")
        end
        if D.SetSoftTargetName then
            f:Label("Interact target")
            f:Checkbox("Name of the interact target", db, "softTargetName", D.SetSoftTargetName,
                "The chest, ore or herb your interact key would use gets its name below the game's icon: gold in reach, grey out of it. Needs the interact key on in the game's controls.")
            f:More()
            f:Checkbox("Ring while casting on it", db, "softTargetCast", function() end,
                "A ring fills around the icon while you cast or gather.")
        end
    end,
})

panel:AddTab("Windows", {
    title = "Windows",
    build = function(c)
        local db, f = hubDB, D.Flow(c)
        f:Hint("Blizzard's windows, restyled or helped along.")
        if D.SetDamageMeterStyled then
            f:Checkbox("Damage meter in DeckUIForever's look", db, "styleDamageMeter", D.SetDamageMeterStyled,
                "Blizzard's damage meter with flat bars and our font.")
        end
        if D.ApplyCharPanel then
            f:Checkbox("Character panel: item level and enchants", db, "charPanel", function() D.ApplyCharPanel() end,
                "The item level on each slot of the character panel, a red E where an enchant is missing, and the average item level below.")
        end
        if D.ApplyListingWindow then
            f:Checkbox("Group listing as a window", db, "listingWindow", function() D.ApplyListingWindow() end,
                "While you are listed in the group finder: a small window with the activity, your waiting time, your roles and the group so far. Right click unlists.")
        end
    end,
})

-------------------------------------------------------------------
-- "Loot and merchant": what used to sit under "Other" in General
-------------------------------------------------------------------
D.PAGE_NAMES.Loot = "Loot and merchant"

-- only where loot.lua runs (see the Overview's options above); asked once
-- all of the hub's files have loaded, since loot.lua comes after this one
EventUtil.ContinueOnAddOnLoaded("DeckUIForever", function()
    if not D.ApplyLootWindow then return end
    panel:AddTab("Loot", {
        title = "Loot and merchant",
        build = function(c)
            local db = function() return DeckUIForeverDB end
            local nothing = function() end
            local f = D.Flow(c)

            f:Label("At the merchant")
            f:Checkbox("Sell junk", db, "autoSellJunk", nothing,
                "Grey items are sold when a merchant opens.")
            f:Checkbox("Repair", db, "autoRepair", nothing,
                "Everything is repaired when a merchant can repair.")
            f:More()
            f:Checkbox("Keep junk the auction house pays more for", db, "junkGuard", nothing,
                "A grey item that sold for at least twice the merchant's price in your last auction scan is not sold by itself. The chat names what was kept.")
            f:Checkbox("Repair with guild funds first", db, "repairGuild", nothing,
                "Uses the guild bank where you may; your own gold covers the rest.")

            f:Gap(8)
            f:Label("Loot")
            -- it speeds up the game's auto loot, which may be off (the owner
            -- pressed "take all" every time in Mists, 2026-10-26): ticking it
            -- switches the game's option on too
            f:Checkbox("Fast auto loot", db, "fastLoot", function(v)
                if v and not GetCVarBool("autoLootDefault") then
                    SetCVar("autoLootDefault", "1")
                    print("DeckUIForever: the game's auto loot is on now (Options > Controls).")
                end
            end, "Takes everything at once, without the loot window. Turns the game's own auto loot on too; hold Shift to loot by hand.")
            f:Checkbox("DeckUIForever's loot window", db, "lootWindow", function() D.ApplyLootWindow() end,
                "Replaces Blizzard's loot window. With auto loot a short list shows what you took. Move it with Move below.")
            f:Checkbox("DeckUIForever's loot rolls", db, "lootRolls", function() D.ApplyLootRolls() end,
                "Group rolls as one list: each item with its time left and Need, Greed and Pass. Move it with Move below.")

            f:More()
            if D.ApplyRestock then
                f:Checkbox("Restock at merchants", db, "restock", function() D.ApplyRestock() end,
                    "A small list beside the merchant of things to keep stocked - arrows, reagents, water, food. Drop an item on it and set how many; every visit buys what is missing. Per character.")
            end
            if D.ApplyMail then
                f:Checkbox("Mail helper", db, "mailHelper", function() D.ApplyMail() end,
                    "At the mailbox a button lists your characters and the last ten people you mailed. After Open All, one chat line says what you got.")
            end

            if D.PrintAuction then
                f:Gap(8)
                f:MoreSection("Auction house")
                f:Checkbox("Scan button at the auction house", db, "ahScan", function() end,
                    "A Scan button below the auction house reads all prices, at most every 15 minutes. Tooltips and the bags then show them.")
                if D.ToggleAuctionWatch then
                    f:Checkbox("Auction watch in the dock", db, "ahWatchDock", function() if D.DockUpdate then D.DockUpdate() end end,
                        "A button in the dock opens the auction watch: drop items on it and every scan notes their price, so you see how it moves. /df watch opens it too.")
                end
                f:Checkbox("Auction value on loot", db, "ahLoot", nothing,
                    "DeckUIForever's loot window, loot list and loot rolls show what an item sells for at the auction house, from your last scan.")
                f:Checkbox("Auction house window in DeckUIForever's look", db, "ahStyle", function(v)
                    D.NeedReload("ahStyle", true)
                end, "Blizzard's auction house in our dark look. Needs a reload.")
            end
        end,
    })
end)

-------------------------------------------------------------------
-- "Devices": everything that differs between the Deck and the PC
-------------------------------------------------------------------
-- Moved to D.Flow 2026-10-02.
panel:AddTab("Devices", {
    title = "Devices",
    build = function(c)
        local db = function() return DeckUIForeverDB end
        local pct = function(v) return math.floor(v * 100 + 0.5) .. "%" end
        local f = D.Flow(c)
        c.widgets = c.widgets or {}

        f:Label("This device")
        local devBtn = f:Button("Device", function(b)
            D.CycleDevice()
            b:SetText(D.DeviceText())
        end, "Auto: Steam Deck when the screen is 1280x800 or a gamepad is active, otherwise PC. Positions, sizes and every option marked (this device) follow it.")
        devBtn:SetWidth(300)
        devBtn:GetFontString():SetFont(D.FONT, 12, "OUTLINE")
        function devBtn:Refresh() self:SetText(D.DeviceText()) end
        table.insert(c.widgets, devBtn)
        local function TestText()
            return D.DeckTestOn() and "End the Steam Deck test" or "Test the Steam Deck here"
        end
        f:More()
        local testBtn = f:Button(TestText(), function()
            local on = not D.DeckTestOn()
            D.Dialog({
                text = on and "Start the Steam Deck test? This device then counts as the Steam Deck and the game switches to its controller interface, so you see what the Deck shows. Deck Heal also listens to the keyboard: hold Tab, pick with the arrow keys, heal with 1 to 4. The game reloads."
                    or "End the Steam Deck test? Device and interface go back to what they were. The game reloads.",
                accept = on and "Start and reload" or "End and reload",
                onAccept = function() D.SetDeckTest(on) end,
            })
        end, "For trying the Steam Deck's side at the PC. A real controller plugged into the PC works as on the Deck. /df decktest says what is set.")
        testBtn:SetWidth(300)
        function testBtn:Refresh() self:SetText(TestText()) end
        table.insert(c.widgets, testBtn)

        f:Gap(4)
        f:MoreSection("UI scale")
        f:Checkbox("Set Blizzard's UI scale per device at login", db, "applyUiScale", function(v)
            if v then D.ApplyUiScale() end
        end, "One scale for the Deck's small screen, one for the PC. Off, the scale stays as it is.")
        f:Slider("On the Steam Deck", 0.5, 1.0, 0.01, pct, db, "uiScaleDeck",
            function(v) DeckUIForeverDB.uiScaleDeck = v; if D.IsDeck() then D.ApplyUiScale() end end)
        f:Slider("On the PC", 0.5, 1.0, 0.01, pct, db, "uiScalePC",
            function(v) DeckUIForeverDB.uiScalePC = v; if not D.IsDeck() then D.ApplyUiScale() end end)

        f:Gap(4)
        f:Label("Controller")
        f:Checkbox("D-pad in DeckUIForever's windows", db, "gamepadNav", function() D.SyncGamepadWindows() end,
            "On the Steam Deck the bags, the bank, the loot window, the week overview and this window join Blizzard's controller navigation: the D-pad moves, A clicks, B closes, LT and RT switch windows. Out of combat.")

        f:Gap(4)
        f:Label("Positions")
        local unlockBtn = f:Button("Unlock frames", function(b)
            D.SetUnlocked(not D.unlocked)
            b:SetText(D.unlocked and "Lock frames" or "Unlock frames")
        end, "Shows a handle on every frame; drag them where you want them. Each device keeps its own places. Also /df unlock.")
        function unlockBtn:Refresh()
            self:SetText(D.unlocked and "Lock frames" or "Unlock frames")
        end
        table.insert(c.widgets, unlockBtn)
        f:Button("Reset all positions", function()
            D.Dialog({
                text = "Put every DeckUIForever frame back to its default place on this device?",
                accept = "Reset",
                onAccept = D.ResetPositions,
            })
        end, "Only this device's places.")

        f:Gap(4)
        f:MoreSection("Keep on this device")
        local keepTip = "Blizzard keeps this on its server, so every device gets the same. Tick it on each device to keep that device's own."
        local function SyncText()
            return D.SyncIsOff() and "Sync UI and keys again" or "Stop syncing UI and keys"
        end
        local syncBtn = f:Button(SyncText(), function()
            D.SetServerSync(D.SyncIsOff() and true or false)
            D.RefreshWidgets(c)
        end, "Your interface settings, chat windows and key bindings no longer go to Blizzard's server, so this device keeps its own and your other devices keep theirs. Click again to sync them as before. Macros stay synced.")
        function syncBtn:Refresh() self:SetText(SyncText()) end
        table.insert(c.widgets, syncBtn)
        f:Checkbox("Key bindings", function() return D.bindingsCVar end, "localOnly", D.SetLocalBindings, keepTip)
        if D.SetKeepBars then
            f:Checkbox("Action bar layouts", db, "keepBars", D.SetKeepBars, keepTip)
        end
        if D.SetKeepLayouts then
            f:Checkbox("Edit Mode layout", db, "keepLayouts", D.SetKeepLayouts, keepTip)
        end
    end,
})

-- the stand-ins for every module not loaded yet; a module that loads
-- later (at login, or switched on) replaces its own
for _, key in ipairs(D.MODULE_ORDER) do
    if not panel.contents[key] then panel:AddTab(key, StubPage(key)) end
end
