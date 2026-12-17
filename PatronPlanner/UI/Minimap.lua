-- Patron Planner - the minimap button: left-click opens the options,
-- right-click the shopping list, middle-click the knowledge window,
-- Shift-click shows or hides the queue panel. Drag it around the minimap. /pp minimap hides or shows it.

local _, ns = ...
local L, Util, Queue, Shopping = ns.L, ns.Util, ns.Queue, ns.Shopping

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local ICON = "Interface\\AddOns\\PatronPlanner\\icon"
local RADIAN = math.pi / 180
local button

local function Atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 then return math.atan(y / x) + (y >= 0 and math.pi or -math.pi) end
    return y > 0 and math.pi / 2 or (y < 0 and -math.pi / 2 or 0)
end

local function Place()
    local angle = ns.db.settings.minimapAngle or 200
    local radius = (Minimap:GetWidth() / 2) + 6
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", radius * math.cos(angle * RADIAN), radius * math.sin(angle * RADIAN))
end

local function Tooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L.ADDON_TITLE)
    local count = Queue.Count()
    if count > 0 then
        local _, profit = Queue.Totals()
        GameTooltip:AddLine(L.MINIMAP_QUEUE:format(count) .. (profit and ("  " .. Util.Money(profit)) or ""), 1, 1, 1)
        local toBuy, cost = Shopping.Summary()
        if toBuy > 0 then
            GameTooltip:AddLine(L.QUEUE_TO_BUY:format(toBuy, cost and Util.Money(cost) or "?"), 1, 1, 1)
        end
    else
        GameTooltip:AddLine(L.MINIMAP_NO_QUEUE, 0.7, 0.7, 0.7)
    end
    -- The best orders waiting on your characters (as each last saw them).
    local alts, shown = ns.AltOrders and ns.AltOrders.List() or {}, 0
    for _, row in ipairs(alts) do
        if row.profit > 0 and shown < 3 then
            if shown == 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L.MINIMAP_ALTS, 1, 0.82, 0)
            end
            shown = shown + 1
            local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.class or ""]
            local best = row.professions[1]
            local craftable = 0
            for _, prof in ipairs(row.professions) do craftable = craftable + prof.craftable end
            GameTooltip:AddDoubleLine(
                L.MINIMAP_ALT_ROW:format(row.key:match("^[^%-]+") or row.key, best and best.name or "?", craftable),
                Util.Money(row.profit),
                color and color.r or 1, color and color.g or 1, color and color.b or 1, 1, 1, 1)
        end
    end
    local soon, soonProfit = 0, 0
    if ns.AltOrders then soon, soonProfit = ns.AltOrders.ExpiringSoon() end
    if soon > 0 then
        GameTooltip:AddLine(L.MINIMAP_ALTS_SOON:format(soon, Util.Money(soonProfit)), 1, 0.6, 0.3, true)
    end
    if shown > 0 then GameTooltip:AddLine(L.MINIMAP_ALTS_MORE, 0.6, 0.6, 0.6) end
    -- This week's earnings and the checklist, when there's something to say.
    local week = ns.Earnings and ns.Earnings.Summary(ns.Earnings.WeekStart(), nil, nil)
    local left = ns.Checklist and ns.Checklist.Left((UnitName("player") or "?") .. "-" .. (GetNormalizedRealmName() or "?")) or 0
    if (week and week.count > 0) or left > 0 then GameTooltip:AddLine(" ") end
    if week and week.count > 0 then
        GameTooltip:AddLine(L.MINIMAP_EARN:format(week.count, Util.Money(week.profit)), 0.35, 0.85, 0.45)
    end
    if left > 0 then GameTooltip:AddLine(L.MINIMAP_CHECK:format(left), 1, 0.7, 0.2) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L.MINIMAP_LEFT, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_RIGHT, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_MIDDLE, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_SHIFT, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_CTRL, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_ALT, 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.MINIMAP_DRAG, 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function Create()
    button = CreateFrame("Button", "PatronPlannerMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexture(ICON)
    local mask = button:CreateMaskTexture()
    mask:SetAllPoints(icon)
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    icon:AddMaskTexture(mask)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local centerX, centerY = Minimap:GetCenter()
            local cursorX, cursorY = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            ns.db.settings.minimapAngle = Atan2(cursorY / scale - centerY, cursorX / scale - centerX) / RADIAN
            Place()
        end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnClick", function(_, mouse)
        GameTooltip:Hide()
        if IsShiftKeyDown() then
            if ns.QueuePanel then ns.QueuePanel:Toggle() end
        elseif IsControlKeyDown() then
            if ns.EarningsWindow then ns.EarningsWindow:Toggle() end
        elseif IsAltKeyDown() then
            if ns.ChecklistWindow then ns.ChecklistWindow:Toggle() end
        elseif mouse == "RightButton" then
            if ns.ShoppingList then ns.ShoppingList:Toggle() end
        elseif mouse == "MiddleButton" then
            if ns.KnowledgeWindow then ns.KnowledgeWindow:Toggle() end
        elseif ns.Options and ns.Options.Open then
            ns.Options.Open()
        end
    end)
    button:SetScript("OnEnter", Tooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Place()
end

function MinimapButton.Refresh()
    if not ns.db then return end
    if ns.db.settings.minimapHidden then
        if button then button:Hide() end
        return
    end
    if not button then Create() end
    button:Show()
end

function MinimapButton.Toggle()
    ns.db.settings.minimapHidden = not ns.db.settings.minimapHidden
    MinimapButton.Refresh()
    Util.Say(ns.db.settings.minimapHidden and L.MINIMAP_HIDDEN or L.MINIMAP_SHOWN)
end
