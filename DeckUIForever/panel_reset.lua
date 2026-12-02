local D = DeckUIForever

-------------------------------------------------------------------
-- The settings window's footer data: what Move and Defaults act on
-------------------------------------------------------------------
-- Split out of panel.lua (quality check 2026-12-01, step 7). A module
-- with a page of its own names its frames and its table in its own
-- config.lua (Bars, Map, Tooltip, Pad, Combat, Chat); these are the
-- hub's pages and the modules that have not moved theirs yet. The footer
-- (panel.lua) reads both tables when a page is shown.
-------------------------------------------------------------------

-- the frames each page moves, by the key D.MakeMovable got
D.PAGE_FRAMES = {
    Orbs    = { "EXP bar", "Cast bar" },
    FramePlayer = { "Player", "Player (FF)" },
    FrameTarget = { "Target", "Target (FF)" },
    DeckHeal = { "Deck Heal" },
    BuffBar = { "Buffs" },
    Enemies = { "Focus", "Focus (FF)", "Boss frames", "Boss frames (FF)", "Enemy list" },
    Group   = { "Party" },
    Raid    = { "Raid" },
    Spec    = { "Spec bar" },
    Bags    = { "Bags", "Bank" },
    Quests  = { "Quest tracker" },
    Questing = { "Quest item", "Compendium" },
    Nav     = { "Compass", "Navigation target", "Waypoint list" },
    Week    = { "Week" },
    Loot    = { "Loot", "Loot list", "Loot rolls", "Auction watch" },
    Screen  = { "Server info", "Gold", "Bag overview", "Main menu", "Dock", "Totem timers" },
    Windows = { "Group listing" },
}

-- What "Defaults" clears on each page: the SavedVariables table by name,
-- `match` for the keys that belong to this page when several pages share
-- one table (Orbs, Group and Raid; the hub's Loot settings), and `keep` for
-- what is data, not settings. Positions are never touched - "Reset all
-- positions" on the Devices page does that. The game reloads right after,
-- and each module fills what is missing with its defaults as it loads.
local LOOT_KEYS = { autoSellJunk = true, autoRepair = true, repairGuild = true, fastLoot = true, lootWindow = true, lootRolls = true,
                    restock = true, mailHelper = true, ahScan = true, ahStyle = true, ahLoot = true, junkGuard = true, ahWatchDock = true }
-- the heal icons on the party list keep the HoT window's keys (hot*): the Group page's to reset
local function HotKey(k) return k:find("^hot") ~= nil end
-- so do the missing buffs on the rows (buffCheck*, the buff window's keys)
local function GroupKey(k)
    return k == "showParty" or k == "groupStyle" or k:find("^party") ~= nil or HotKey(k) or k:find("^buffCheck") ~= nil
end
local function RaidKey(k) return k == "showRaid" or k:find("^raid") ~= nil end
local function DotKey(k) return k:find("^dot") ~= nil end
local function PadHealKey(k) return k:find("^padHeal") ~= nil end
local function BuffCheckKey(k) return k:find("^buffCheck") ~= nil end
local function PlayerKey(k) return k:find("^player") ~= nil end
local function TargetKey(k) return k:find("^target") ~= nil end
local function ToTKey(k) return k:find("^tot") ~= nil end
-- the buff bar's keys: buffBar* plus the sizes and counts (buffMaxDuration stays the Orbs page's)
local BUFFBAR_KEYS = { buffSize = true, buffPerRow = true, buffRows = true, buffDebuffMax = true }
local ENEMY_KEYS = { enemyList = true, enemyCasts = true,showFocus = true, showBoss = true, bossStyle = true }
local function BuffBarKey(k) return BUFFBAR_KEYS[k] == true or k:find("^buffBar") ~= nil end
-- your debuffs on the enemy list keep the debuff window's keys (dot*) beside their own (enemyDots*)
local function EnemyKey(k) return ENEMY_KEYS[k] == true or DotKey(k) or k:find("^enemyDots") ~= nil end
-- the Overview's three sub-pages share DeckUIForeverDB with everything else of the hub
local SCREEN_KEYS = { infoServer = true, infoParts = true, infoGold = true, infoBags = true, hideBagBar = true, mainMenu = true, dock = true, totemTimers = true, cdManager = true }
local TARGET_KEYS = { targetArrow = true, xivPlates = true, xivPlatesFriendly = true, xivPlatesNameOnly = true, plateSpace = true, rankMarks = true,
                      softTargetName = true, softTargetCast = true }
local WINDOW_KEYS = { styleDamageMeter = true, charPanel = true, listingWindow = true }
D.PAGE_RESET = {
    Orbs    = { db = "DeckUIForeverOrbsDB", match = function(k)
        return not (GroupKey(k) or RaidKey(k) or HotKey(k) or DotKey(k) or PlayerKey(k) or TargetKey(k) or ToTKey(k)
                    or BuffBarKey(k) or EnemyKey(k) or PadHealKey(k) or BuffCheckKey(k))
    end },
    BuffBar = { db = "DeckUIForeverOrbsDB", match = BuffBarKey },
    Enemies = { db = "DeckUIForeverOrbsDB", match = EnemyKey },
    Screen  = { db = "DeckUIForeverDB", match = function(k) return SCREEN_KEYS[k] end },
    Targets = { db = "DeckUIForeverDB", match = function(k) return TARGET_KEYS[k] end },
    Windows = { db = "DeckUIForeverDB", match = function(k) return WINDOW_KEYS[k] end },
    FramePlayer = { db = "DeckUIForeverOrbsDB", match = PlayerKey },
    FrameTarget = { db = "DeckUIForeverOrbsDB", match = TargetKey },
    FrameToT    = { db = "DeckUIForeverOrbsDB", match = ToTKey },
    DeckHeal = { db = "DeckUIForeverOrbsDB", match = PadHealKey },
    Group   = { db = "DeckUIForeverOrbsDB", match = GroupKey },
    Raid    = { db = "DeckUIForeverOrbsDB", match = RaidKey },
    Spec    = { db = "DeckUIForeverSpecDB", keep = { groupSets = true } },
    Bags    = { db = "DeckUIForeverBagsDB", keep = { trackedItems = true } },
    Quests  = { db = "DeckUIForeverQuestsDB" },
    Questing = { db = "DeckUIForeverQuestingDB", keep = { ignoredNPCs = true } },
    Nav     = { db = "DeckUIForeverNavDB", keep = { waypoints = true } },
    Week    = { db = "DeckUIForeverWeekDB", keep = { chars = true, weeklies = true, dailies = true, hidden = true, recorded = true } },
    Loot    = { db = "DeckUIForeverDB", match = function(k) return LOOT_KEYS[k] end },
}
