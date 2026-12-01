local ADDON, ns = ...
local D = DeckUIForever

local device = function() return ns.DeviceDB() end
local db = function() return DeckUIForeverQuestsDB end

-- D.Slider leaves storing the value to its apply function
local function Store(key)
    return function(v)
        ns.DeviceDB()[key] = v
        ns.RequestRedraw()
    end
end

-- Moved to D.Flow 2026-10-02: explanations as tooltips. Texts shortened
-- in the menu review of 2026-11-07. Retail's scenario guide, delve and
-- hunt options are gone with guide.lua, delves.lua and hunt.lua.
D.RegisterModule("Quests", {
    title = "Quests",
    build = function(c)
        local px  = function(v) return tostring(v) end
        local pct = function(v) return math.floor(v * 100 + 0.5) .. "%" end
        local f = D.Flow(c)

        f:Hint("Drag the tracker by its edge to move it. Click a heading to fold its section; the - in the corner folds everything.")

        f:Checkbox("Final Fantasy XIV's task list", db, "xivLayout", function() ns.RequestRedraw() end,
            "No box, everything right-aligned, the objectives in light blue, a tick after the done ones.")

        f:Label("Tracker (this device)")
        f:Slider("Width", 180, 400, 10, px, device, "width", Store("width"))
        f:Slider("Size", 0.6, 1.4, 0.05, pct, device, "scale", Store("scale"))
        f:More()
        f:Slider("Text size", 9, 16, 1, px, device, "textSize", Store("textSize"))
        f:Slider("Height limit", 150, 900, 10, px, device, "maxHeight", Store("maxHeight"),
            "Taller than this, the tracker scrolls with the mouse wheel.")
    end,
})
