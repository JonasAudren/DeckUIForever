local ADDON, ns = ...
local D = DeckUIForever

-------------------------------------------------------------------
-- The consumables bar: the best of each kind in your bags
-------------------------------------------------------------------
-- Owner 2026-12-03: "ein kleines Consumable-Fenster, für Nicht-Mages
-- immer das beste Consumable einer Art, das wir im Inventar haben,
-- zeigen und als Mage ein extra Knopf zum Wasser herzaubern". Option
-- consumables (off), Bars page, moved with the page's Move.
--
-- A slot per kind - food, drink, health potion, mana potion, healthstone,
-- bandage - showing the best item of that kind in the bags, with its
-- count and cooldown; a click uses it (SecureActionButton, type "item",
-- item "item:ID"). Mages get one more slot casting Conjure Water at the
-- highest rank they know (type "spell", the rank's spell ID).
--
-- Which kind an item is and how much it gives is read from its tooltip
-- once per item ID (the client is English: "Restores 874 health over
-- 27 sec. Must remain seated while eating."): seated + health = food,
-- seated + mana = drink (an item with both counts as both), health
-- without seated = potion (named "Healthstone": healthstone), mana
-- without seated = mana potion, "Heals ... damage" = bandage. Best = the
-- most it restores among the items your level allows; on a tie a
-- conjured one first (it vanishes anyway), then the smaller stack.
--
-- Which item a slot uses and which slots show change only out of combat
-- (protected buttons); in a fight the counts and cooldowns go on, a slot
-- whose stack ran out greys, and the choice is made anew at the fight's end.
-------------------------------------------------------------------
local SIZE, GAP = 36, 3

local KINDS = {
    { key = "food",    title = "Food" },
    { key = "drink",   title = "Drink" },
    { key = "potion",  title = "Health potion" },
    { key = "mana",    title = "Mana potion" },
    { key = "stone",   title = "Healthstone" },
    { key = "bandage", title = "Bandage" },
}
-- the mage's conjuring spells, each at the highest rank known (owner
-- 2026-12-03: "conjure food nicht" - the first build had water only)
local SPELLS = { "Conjure Water", "Conjure Food" }
-- elixirs, flasks, other potions, buff food and scrolls: one slot per
-- item, as each buffs something else (owner the same day: "Tränke,
-- Flasks, Essen etc einbinden"); option consumablesBuffs
local MAX_BUFFS = 8

local row = CreateFrame("Frame", "DeckUIForeverConsumables", UIParent)
row:SetSize(SIZE, SIZE)
row.defaultPoint = { "BOTTOM", UIParent, "BOTTOM", 260, 130 }
row:SetPoint(unpack(row.defaultPoint))
row:Hide()

local function NewSlot(name)
    local b = CreateFrame("Button", name, row, "SecureActionButtonTemplate")
    b:SetSize(SIZE, SIZE)
    b:RegisterForClicks("AnyDown", "AnyUp")
    b.icon = b:CreateTexture(nil, "BACKGROUND")
    b.icon:SetAllPoints()
    b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cooldown:SetAllPoints()
    ns.StyleSlot(b)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont(D.FONT, 12, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -1, 2)
    b:HookScript("OnLeave", GameTooltip_Hide)
    b:Hide()
    return b
end

local slots = {}
for i, kind in ipairs(KINDS) do
    local b = NewSlot("DeckUIForeverConsumable" .. i)
    b:SetAttribute("type", "item")
    b.kind = kind
    b:HookScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetItemByID(self.itemID)
        GameTooltip:AddLine("Best " .. self.kind.title:lower() .. " in your bags", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    slots[i] = b
end

local spellSlots = {}
for i, name in ipairs(SPELLS) do
    local b = NewSlot(i == 1 and "DeckUIForeverConjureWater" or ("DeckUIForeverConjure" .. i))
    b:SetAttribute("type", "spell")
    b.spellName = name
    b:HookScript("OnEnter", function(self)
        if not self.spellID then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetSpellByID(self.spellID)
        GameTooltip:Show()
    end)
    spellSlots[i] = b
end

local buffSlots = {}
for i = 1, MAX_BUFFS do
    local b = NewSlot("DeckUIForeverConsumableBuff" .. i)
    b:SetAttribute("type", "item")
    b:HookScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetItemByID(self.itemID)
        GameTooltip:Show()
    end)
    buffSlots[i] = b
end

-------------------------------------------------------------------
-- What an item is: read from its tooltip, once per item ID
-------------------------------------------------------------------
local known = {}   -- itemID -> { food = n, drink = n, ... } (an empty table: none of ours)

local function Amount(text, word)
    -- "Restores 61 to 79 health", "Restores 874 health over", "Restores 1344.6 mana"
    local low, high = text:match("([%d,%.]+) to ([%d,%.]+) " .. word)
    local n = high or text:match("([%d,%.]+) " .. word)
    n = n and tonumber((n:gsub(",", "")))
    return n
end

local function Read(bag, slot, itemID)
    if known[itemID] then return known[itemID] end
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return nil end
    local classID, subClassID = select(6, C_Item.GetItemInfoInstant(itemID))
    if classID ~= (Enum.ItemClass and Enum.ItemClass.Consumable or 0) then
        known[itemID] = {}
        return known[itemID]
    end
    local data = C_TooltipInfo.GetBagItem(bag, slot)
    if not (data and data.lines) then return nil end
    local name = C_Item.GetItemNameByID(itemID) or ""
    local kinds, sawUse = {}, false
    for _, line in ipairs(data.lines) do
        local text = line.leftText
        -- "Use:" anywhere in the line: a colour code may stand before it
        if type(text) == "string" and not (issecretvalue and issecretvalue(text)) and text:find("Use:") then
            sawUse = true
            kinds.useText = text
            local seated = text:find("seated") ~= nil
            -- only what restores: an elixir's "maximum health" is no potion
            local restores = text:find("[Rr]estores") ~= nil
            local health = restores and (Amount(text, "health") or Amount(text, "life"))   -- Healthstone: "restores 1200 life"
            local mana = restores and Amount(text, "mana")
            local heals = text:match("Heals ([%d,%.]+) damage")
            if seated then
                if health then kinds.food = math.max(kinds.food or 0, health) end
                if mana then kinds.drink = math.max(kinds.drink or 0, mana) end
            else
                if health then
                    if name:find("Healthstone") then kinds.stone = health else kinds.potion = health end
                end
                if mana then kinds.mana = math.max(kinds.mana or 0, mana) end
            end
            if heals then kinds.bandage = tonumber((heals:gsub(",", ""))) end
        end
    end
    kinds.conjured = name:find("^Conjured") ~= nil
    -- a buff: an elixir, a flask, a scroll, a potion that restores nothing,
    -- food that makes you well fed (by subclass where the game sets it, else by name)
    local sub = Enum.ItemConsumableSubclass or {}
    local restored = kinds.potion or kinds.mana or kinds.stone or kinds.bandage
    if sawUse and not restored then
        if (sub.Elixir and subClassID == sub.Elixir) or (sub.Flask and subClassID == sub.Flask)
            or (sub.Scroll and subClassID == sub.Scroll)
            or name:find("Elixir") or name:find("Flask") or name:find("^Scroll of")
            or ((sub.Potion and subClassID == sub.Potion or name:find("Potion")) and not (kinds.food or kinds.drink)) then
            kinds.buff = true
        end
    end
    if kinds.useText and kinds.useText:lower():find("well fed") then kinds.buff = true end
    -- no "Use:" line: the item or its spell text may not be loaded yet - not
    -- remembered, read again at the next scan (missing while the item is unknown)
    if not sawUse then
        if not C_Item.GetItemInfo(itemID) then return nil end
        return kinds
    end
    known[itemID] = kinds
    return kinds
end

-------------------------------------------------------------------
-- The best of each kind
-------------------------------------------------------------------
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
local best = {}       -- kind key -> itemID
local buffs = {}      -- item IDs of the buffs in the bags, by name
local missing = false -- an item's tooltip was not ready

local function Better(a, b, kind)
    -- a, b: { id, value, conjured, count }
    if not b then return true end
    if a.value ~= b.value then return a.value > b.value end
    if a.conjured ~= b.conjured then return a.conjured end
    return a.count < b.count
end

local function Scan()
    wipe(best)
    wipe(buffs)
    missing = false
    local level = UnitLevel("player")
    local pick, seen = {}, {}
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id and not seen[id] then
                seen[id] = true
                local kinds = Read(bag, slot, id)
                if not kinds then
                    missing = true
                else
                    local minLevel = select(5, C_Item.GetItemInfo(id))
                    if not minLevel or minLevel <= level then
                        local count = C_Item.GetItemCount(id) or 0
                        if kinds.buff then buffs[#buffs + 1] = id end
                        for _, kind in ipairs(KINDS) do
                            local value = kinds[kind.key]
                            if value then
                                local cand = { id = id, value = value, conjured = kinds.conjured, count = count }
                                if Better(cand, pick[kind.key], kind) then pick[kind.key] = cand end
                            end
                        end
                    end
                end
            end
        end
    end
    for key, cand in pairs(pick) do best[key] = cand.id end
    -- a buff food that is also the best food stands once, in its kind's slot
    for i = #buffs, 1, -1 do
        for _, id in pairs(best) do
            if buffs[i] == id then table.remove(buffs, i) break end
        end
    end
    table.sort(buffs, function(a, b) return (C_Item.GetItemNameByID(a) or "") < (C_Item.GetItemNameByID(b) or "") end)
end

-- a conjuring spell at the highest rank in the spell book (mages only)
local function TopRank(spellName)
    local _, class = UnitClass("player")
    if class ~= "MAGE" then return nil end
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return nil end
    local bank = Enum.SpellBookSpellBank.Player
    local found, foundRank
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
            local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
            if item and item.name == spellName and item.spellID and not item.isPassive then
                local sub = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(item.spellID)
                local rank = tonumber(type(sub) == "string" and sub:match("%d+") or nil) or 0
                if not found or rank >= foundRank then found, foundRank = item.spellID, rank end
            end
        end
    end
    return found
end

-------------------------------------------------------------------
-- Drawing: counts and cooldowns, in a fight too
-------------------------------------------------------------------
local function PaintItem(b)
    if b:IsShown() and b.itemID then
        local count = C_Item.GetItemCount(b.itemID) or 0
        b.count:SetText(count > 1 and count or "")
        b.icon:SetDesaturated(count == 0)
        local start, duration, enable = C_Container.GetItemCooldown(b.itemID)
        if start and duration then CooldownFrame_Set(b.cooldown, start, duration, enable) end
    end
end

local function Paint()
    for _, b in ipairs(slots) do PaintItem(b) end
    for _, b in ipairs(buffSlots) do PaintItem(b) end
    for _, b in ipairs(spellSlots) do
        if b:IsShown() and b.spellID then
            local cd = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(b.spellID)
            if cd then CooldownFrame_Set(b.cooldown, cd.startTime, cd.duration, cd.isEnabled) end
        end
    end
end

-------------------------------------------------------------------
-- Which slots show and what they use: out of combat only
-------------------------------------------------------------------
local pending = false

function ns.ApplyConsumables()
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false
    local on = DeckUIForeverBarsDB.consumables
    if on then Scan() else wipe(best); wipe(buffs) end
    -- three groups - the best of each kind, the conjuring spells, the
    -- buffs - with a wider gap between them
    local n, x, group = 0, 0, nil
    local function Place(b, g)
        if group and g ~= group then x = x + 3 * GAP end
        group = g
        b:ClearAllPoints()
        b:SetPoint("LEFT", row, "LEFT", x, 0)
        b:Show()
        n = n + 1
        x = x + SIZE + GAP
    end
    for _, b in ipairs(slots) do
        local id = best[b.kind.key]
        b.itemID = id
        b:SetAttribute("item", id and ("item:" .. id) or nil)
        if id then
            b.icon:SetTexture(C_Item.GetItemIconByID(id))
            Place(b, "best")
        else
            b:Hide()
        end
    end
    local _, class = UnitClass("player")
    for _, b in ipairs(spellSlots) do
        local spell = on and class == "MAGE" and TopRank(b.spellName) or nil
        b.spellID = spell
        b:SetAttribute("spell", spell)
        if spell then
            b.icon:SetTexture(C_Spell.GetSpellTexture(spell))
            b.count:SetText("")
            Place(b, "spells")
        else
            b:Hide()
        end
    end
    local withBuffs = on and DeckUIForeverBarsDB.consumablesBuffs ~= false
    for i, b in ipairs(buffSlots) do
        local id = withBuffs and buffs[i] or nil
        b.itemID = id
        b:SetAttribute("item", id and ("item:" .. id) or nil)
        if id then
            b.icon:SetTexture(C_Item.GetItemIconByID(id))
            Place(b, "buffs")
        else
            b:Hide()
        end
    end
    row:SetWidth(math.max(1, x - GAP))
    row:SetScale(ns.DeviceDB().barScale or 1)
    row:SetAlpha(DeckUIForeverBarsDB.barAlpha or 1)
    RegisterStateDriver(row, "visibility",
        (on and n > 0) and "[petbattle][vehicleui][overridebar][possessbar] hide; show" or "hide")
    Paint()
end

local ev = CreateFrame("Frame")
local scanQueued = false
ev:SetScript("OnEvent", function(_, event)
    if not (DeckUIForeverBarsDB and DeckUIForeverBarsDB.consumables) then return end
    if event == "BAG_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN" then
        Paint()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if not missing then return end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then ns.ApplyConsumables() end
        return
    end
    if event ~= "BAG_UPDATE_COOLDOWN" and event ~= "SPELL_UPDATE_COOLDOWN" then
        if InCombatLockdown() then
            pending = true
            Paint()
            return
        end
        -- bag events come in bursts: one scan for the lot
        if scanQueued then return end
        scanQueued = true
        C_Timer.After(0.3, function()
            scanQueued = false
            ns.ApplyConsumables()
        end)
    end
end)

function ns.InitConsumables()
    if DeckUIForeverBarsDB.consumables == nil then DeckUIForeverBarsDB.consumables = false end
    if DeckUIForeverBarsDB.consumablesBuffs == nil then DeckUIForeverBarsDB.consumablesBuffs = true end
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "SPELLS_CHANGED",
                         "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
                         "GET_ITEM_INFO_RECEIVED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    D.MakeMovable(row, "Consumables", DeckUIForeverBarsDB)
    table.insert(ns.extraRows, row)
    ns.ApplyConsumables()
end

-- /df bars
function ns.PrintConsumables()
    local parts = {}
    for _, kind in ipairs(KINDS) do
        local id = best[kind.key]
        parts[#parts + 1] = kind.key .. " " .. (id and ((C_Item.GetItemNameByID(id) or "?") .. " (" .. id .. ")") or "-")
    end
    print(("  consumables: option %s, %s, water %s, waiting for item data %s, pending %s"):format(
        tostring(DeckUIForeverBarsDB.consumables), table.concat(parts, ", "),
        tostring(spellSlots[1].spellID) .. ", food " .. tostring(spellSlots[2].spellID), tostring(missing), tostring(pending)))
    local names = {}
    for _, id in ipairs(buffs) do names[#names + 1] = C_Item.GetItemNameByID(id) or tostring(id) end
    print(("  consumables buffs (%s, %d shown at most): %s"):format(
        DeckUIForeverBarsDB.consumablesBuffs ~= false and "on" or "off", MAX_BUFFS,
        #names > 0 and table.concat(names, ", ") or "none"))
    -- every consumable in the bags and what was read from it
    local seen, level = {}, UnitLevel("player")
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id and not seen[id] and select(6, C_Item.GetItemInfoInstant(id)) == (Enum.ItemClass and Enum.ItemClass.Consumable or 0) then
                seen[id] = true
                local kinds = Read(bag, slot, id)
                local got = {}
                for _, kind in ipairs(KINDS) do
                    if kinds and kinds[kind.key] then got[#got + 1] = kind.key .. " " .. kinds[kind.key] end
                end
                if kinds and kinds.buff then got[#got + 1] = "buff" end
                local minLevel = select(5, C_Item.GetItemInfo(id))
                print(("    %s (%d): %s; level %s%s; %s"):format(C_Item.GetItemNameByID(id) or "?", id,
                    kinds and (#got > 0 and table.concat(got, ", ") or "none of ours") or "not read yet",
                    tostring(minLevel), (minLevel and minLevel > level) and " (too high)" or "",
                    kinds and kinds.useText and ("\"" .. kinds.useText:sub(1, 70) .. "\"") or "no Use line"))
            end
        end
    end
end
