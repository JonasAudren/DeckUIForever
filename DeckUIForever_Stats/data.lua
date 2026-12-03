local ADDON, ns = ...

-------------------------------------------------------------------
-- What the overview shows, and where the game keeps it
-------------------------------------------------------------------
-- Owner's wish 2026-12-02: a character statistics window after a
-- screenshot from the wowforever community (Overview, Dungeons & Raids,
-- PvP, Skills, Characters; Me / Target / Refresh).
--
-- The numbers are the game's own statistics (GetStatistic). Their IDs
-- could not be checked against Forever, so core.lua FINDS them: it walks
-- every statistics category once and matches the English names below
-- (lower case; `names` exact, `find` a Lua pattern). Only when no name
-- matches - another client language, a renamed statistic - the `ids`
-- are tried, retail's numbers from memory. `/stats ids` prints what was
-- found and how; correct the lists here from that.
--   sum = true   adds every statistic the `find` pattern matches
--   money = true the value is copper (the game hands it as coin icons)
-------------------------------------------------------------------
ns.STATS = {
    -- the four tiles at the top
    kills      = { label = "Creatures killed", names = { "creatures killed", "total kills" }, ids = { 1197 } },
    critters   = { label = "Critters", names = { "critters killed" }, ids = { 108 } },
    quests     = { label = "Quests completed", names = { "quests completed" }, ids = { 98 } },
    abandoned  = { label = "Abandoned", names = { "quests abandoned" }, ids = { 94 } },
    deaths     = { label = "Deaths", names = { "total deaths" }, ids = { 60 } },
    falling    = { label = "From falling", names = { "deaths from falling" }, ids = { 112 } },
    mostGold   = { label = "Most gold owned", names = { "most gold ever owned" }, money = true },
    goldTotal  = { label = "Gold acquired", names = { "total gold acquired" }, ids = { 328 }, money = true },

    -- Combat
    damage     = { label = "Damage done", names = { "total damage done" } },
    healing    = { label = "Healing done", names = { "total healing done" } },
    bigHit     = { label = "Largest hit dealt", names = { "largest hit dealt" } },
    bigTaken   = { label = "Largest hit taken", names = { "largest hit received", "largest hit taken" } },
    bigHeal    = { label = "Largest heal", names = { "largest heal cast", "largest heal" } },
    blows      = { label = "Killing blows", names = { "total killing blows", "killing blows" } },

    -- Adventure
    dungeons   = { label = "Dungeons entered", names = { "total 5-player dungeons entered", "dungeons entered" },
                   find = "dungeons entered" },
    raids      = { label = "Raids entered", find = "raids entered", sum = true },
    flights    = { label = "Flight paths", names = { "flight paths taken" }, ids = { 349 } },
    hearth     = { label = "Hearthstone uses", names = { "number of times hearthed" }, ids = { 353 } },
    summons    = { label = "Summons accepted", names = { "summons accepted" } },
    factions   = { label = "Factions met", names = { "factions discovered", "factions met" }, find = "^factions" },

    -- Wealth
    goldLoot   = { label = "Gold looted", names = { "gold looted" }, ids = { 333 }, money = true },
    goldQuest  = { label = "Quest rewards", names = { "gold from quest rewards" }, ids = { 326 }, money = true },
    goldVendor = { label = "Vendor sales", names = { "gold from vendors", "money from vendors" }, money = true },
    goldAH     = { label = "Auction sales", names = { "gold earned from auctions" }, money = true },
    goldTravel = { label = "Spent on travel", names = { "gold spent on travel" }, money = true },

    -- Player vs. Player
    honor      = { label = "Honorable kills", names = { "total honorable kills", "honorable kills" }, ids = { 588 } },
    bgWon      = { label = "BGs won", names = { "battlegrounds won" } },
    bgPlayed   = { label = "BGs played", names = { "battlegrounds played" } },
    duelsWon   = { label = "Duels won", names = { "duels won" }, ids = { 319 } },
    duelsLost  = { label = "Duels lost", names = { "duels lost" }, ids = { 320 } },
    pvpDeaths  = { label = "Killed by players", names = { "total deaths from other players", "deaths from other players" },
                   find = "killed by (%a+)" },
    flags      = { label = "WSG flags", names = { "warsong gulch flags captured" }, find = "flags captured" },

    -- Consumed & Collected
    food       = { label = "Food eaten", names = { "food eaten" } },
    drinks     = { label = "Drinks", names = { "beverages consumed" } },
    potions    = { label = "Health potions", names = { "health potions consumed" } },
    bandages   = { label = "Bandages used", names = { "bandages used" } },
    epics      = { label = "Epic items", names = { "epic items looted", "epic items acquired" }, find = "^epic items" },
    mounts     = { label = "Mounts", names = { "mounts owned" } },

    -- the line at the bottom
    hugs       = { label = "hugs", names = { "number of hugs", "total hugs" } },
    waves      = { label = "waves", names = { "total waves" } },
    cheers     = { label = "cheers", names = { "total cheers" } },
    lols       = { label = "LOLs", names = { "total times lol'd" } },
    facepalms  = { label = "facepalms", names = { "total facepalms" } },
    rofls      = { label = "ROFLs", names = { "total times rofl'd" } },
}

-- the tiles: big number, small line below
ns.TILES = {
    { key = "kills",    sub = "critters",  subText = "%s critters",
      icon = "Interface\\Icons\\INV_Sword_04" },
    { key = "quests",   sub = "abandoned", subText = "%s abandoned",
      icon = "Interface\\Icons\\INV_Misc_Book_09" },
    { key = "deaths",   sub = "falling",   subText = "%s from falling",
      icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01" },
    { key = "mostGold", sub = "goldTotal", subText = "%s earned",
      icon = "Interface\\Icons\\INV_Misc_Coin_02" },
}

-- the six boxes, column by column; "professions" is drawn as bars
ns.SECTIONS = {
    { { title = "Combat", icon = "Interface\\Icons\\Ability_DualWield",
        rows = { "damage", "healing", "bigHit", "bigTaken", "bigHeal", "blows" } },
      { title = "Professions", icon = "Interface\\Icons\\INV_Misc_Gear_01", professions = true } },
    { { title = "Adventure", icon = "Interface\\Icons\\INV_Misc_Map_01",
        rows = { "dungeons", "raids", "flights", "hearth", "summons", "factions" } },
      { title = "Wealth", icon = "Interface\\Icons\\INV_Misc_Coin_01",
        rows = { "goldTotal", "goldLoot", "goldQuest", "goldVendor", "goldAH", "goldTravel" } } },
    { { title = "Player vs. Player", icon = "Interface\\Icons\\INV_BannerPVP_02",
        rows = { "honor", "bgWon", "duelsWon", "duelsLost", "pvpDeaths", "flags" } },
      { title = "Consumed & Collected", icon = "Interface\\Icons\\INV_Misc_Food_15",
        rows = { "food", "drinks", "potions", "bandages", "epics", "mounts" } } },
}

-- the emote line at the bottom
ns.EMOTES = { "hugs", "waves", "cheers", "lols", "facepalms", "rofls" }

-- the Characters tab's columns
ns.CHAR_COLS = { "kills", "quests", "deaths", "mostGold", "goldTotal", "honor" }

-- the tabs that show a statistics category of the game: English name
-- first, retail's category ID if no name matches
ns.CATEGORY_TABS = {
    raids  = { names = { "dungeons & raids" }, ids = { 14807 } },
    pvp    = { names = { "player vs. player", "player vs player" }, ids = { 21 } },
    skills = { names = { "skills" }, ids = { 132 } },
}
