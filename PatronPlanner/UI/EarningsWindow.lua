-- Patron Planner - the earnings window (/pp earnings, the Earnings chip, or
-- Ctrl-click the minimap button): what your crafting orders made, from the
-- log in Data/Earnings.lua.
--
--  +-- Earnings ------------------------------------ [x] -+
--  | [This week] [Last week] [4 weeks] [All time]  [All]  |
--  |  Profit      Orders     Per order    Commission      |
--  |  5,230g      12         436g         3,100g          |
--  |  Rewards worth 6,900g | materials 1,670g | 9 patron  |
--  |  |  |  |  |  |  |  |  |   (last 8 weeks)            |
--  |  3 weeks in a row | best week 8,000g                 |
--  |  Highlights / Recent orders ...                      |
--  +------------------------------------------------------+

local _, ns = ...
local L, Util, Earnings = ns.L, ns.Util, ns.Earnings

local EarningsWindow = { rows = {}, scroll = 0, range = "week", all = true }
ns.EarningsWindow = EarningsWindow

local WIDTH, HEIGHT = 440, 520
local ROW = 20
local WEEKS = 8
local WEEK = 7 * 86400
local RANGES = { "week", "last", "month", "all" }

local function Button(parent, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    Util.PixelBorder(b)
    b:SetHeight(20)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER")
    b.Paint = function(self)
        if self.selected then
            self:SetBackdropColor(0.32, 0.24, 0.05, 0.95)
            self:SetPixelBorderColor(1, 0.82, 0, 0.9)
            self.Text:SetTextColor(1, 0.9, 0.5)
        elseif self.hover then
            self:SetBackdropColor(0.16, 0.15, 0.13, 0.95)
            self:SetPixelBorderColor(0.6, 0.52, 0.3, 0.9)
            self.Text:SetTextColor(1, 1, 1)
        else
            self:SetBackdropColor(0.08, 0.08, 0.09, 0.9)
            self:SetPixelBorderColor(0.3, 0.28, 0.24, 0.9)
            self.Text:SetTextColor(0.85, 0.85, 0.85)
        end
    end
    b.SetLabel = function(self, text)
        self.Text:SetText(text)
        self:SetWidth(math.max(40, math.ceil(self.Text:GetStringWidth()) + 16))
    end
    b:SetScript("OnEnter", function(self) self.hover = true self:Paint() end)
    b:SetScript("OnLeave", function(self) self.hover = false self:Paint() GameTooltip_Hide() end)
    b:SetScript("OnClick", onClick)
    b:Paint()
    return b
end
EarningsWindow.Button = Button

local function Row(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(ROW)
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(16, 16)
    row.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.Right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.Right:SetPoint("RIGHT", -4, 0)
    row.Right:SetJustifyH("RIGHT")
    row.Left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.Left:SetJustifyH("LEFT")
    row.Left:SetWordWrap(false)
    return row
end

local function Tile(parent, label)
    local tile = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    tile:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    tile:SetBackdropColor(1, 1, 1, 0.04)
    tile:SetSize((WIDTH - 20 - 18) / 4, 44)
    tile.Label = tile:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tile.Label:SetPoint("TOPLEFT", 8, -6)
    tile.Label:SetText(label)
    tile.Value = tile:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    tile.Value:SetPoint("BOTTOMLEFT", 8, 6)
    tile.Value:SetPoint("RIGHT", -6, 0)
    tile.Value:SetJustifyH("LEFT")
    tile.Value:SetWordWrap(false)
    return tile
end

function EarningsWindow:Build()
    local frame = CreateFrame("Frame", "PatronPlannerEarnings", UIParent, "BackdropTemplate")
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    Util.PixelBorder(frame)
    frame:SetBackdropColor(0.05, 0.05, 0.06, 0.97)
    frame:SetPixelBorderColor(1, 0.82, 0, 0.45)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER", 0, 0)
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    tinsert(UISpecialFrames, "PatronPlannerEarnings")
    self.frame = frame

    frame.Title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.Title:SetPoint("TOPLEFT", 12, -10)
    frame.Title:SetText(L.EARN_TITLE)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() frame:Hide() end)

    -- Range tabs and the character scope.
    self.tabs = {}
    local prev
    for _, key in ipairs(RANGES) do
        local tab = Button(frame, function()
            EarningsWindow.range = key
            EarningsWindow.scroll = 0
            EarningsWindow:Refresh()
        end)
        tab.key = key
        tab:SetLabel(L["EARN_RANGE_" .. key:upper()])
        if prev then tab:SetPoint("LEFT", prev, "RIGHT", 4, 0) else tab:SetPoint("TOPLEFT", 10, -32) end
        prev = tab
        self.tabs[#self.tabs + 1] = tab
    end
    self.scope = Button(frame, function()
        EarningsWindow.all = not EarningsWindow.all
        EarningsWindow:Refresh()
    end)
    self.scope:SetPoint("TOPRIGHT", -10, -32)
    self.scope:HookScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L.EARN_SCOPE_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)

    self.tiles = {
        profit = Tile(frame, L.EARN_TILE_PROFIT),
        count = Tile(frame, L.EARN_TILE_ORDERS),
        each = Tile(frame, L.EARN_TILE_EACH),
        gold = Tile(frame, L.EARN_TILE_GOLD),
    }
    self.tiles.profit:SetPoint("TOPLEFT", 10, -60)
    self.tiles.count:SetPoint("LEFT", self.tiles.profit, "RIGHT", 6, 0)
    self.tiles.each:SetPoint("LEFT", self.tiles.count, "RIGHT", 6, 0)
    self.tiles.gold:SetPoint("LEFT", self.tiles.each, "RIGHT", 6, 0)

    frame.Sub = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.Sub:SetPoint("TOPLEFT", 12, -112)
    frame.Sub:SetPoint("RIGHT", -12, 0)
    frame.Sub:SetJustifyH("LEFT")

    -- The last 8 weeks, this week on the right in gold.
    local chart = CreateFrame("Frame", nil, frame)
    chart:SetPoint("TOPLEFT", 12, -132)
    chart:SetPoint("RIGHT", -12, 0)
    chart:SetHeight(64)
    self.chart = chart
    local base = chart:CreateTexture(nil, "BACKGROUND")
    base:SetColorTexture(1, 1, 1, 0.15)
    base:SetPoint("BOTTOMLEFT", 0, 14)
    base:SetPoint("BOTTOMRIGHT", 0, 14)
    base:SetHeight(1)
    chart.bars = {}
    local slot = (WIDTH - 24) / WEEKS
    for i = 1, WEEKS do
        local hit = CreateFrame("Frame", nil, chart)
        hit:SetPoint("BOTTOMLEFT", (i - 1) * slot, 0)
        hit:SetSize(slot, 64)
        hit:EnableMouse(true)
        hit.Bar = hit:CreateTexture(nil, "ARTWORK")
        hit.Bar:SetPoint("BOTTOM", 0, 15)
        hit.Bar:SetWidth(slot - 10)
        hit.Label = hit:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hit.Label:SetPoint("BOTTOM", 0, 0)
        hit:SetScript("OnEnter", function(self)
            if not self.week then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L.EARN_WEEK_OF:format(date("%d %b", self.week.start)), 1, 0.82, 0)
            GameTooltip:AddDoubleLine(L.EARN_TILE_PROFIT, Util.Money(self.week.profit), 1, 1, 1, 1, 1, 1)
            GameTooltip:AddDoubleLine(L.EARN_TILE_ORDERS, tostring(self.week.count), 1, 1, 1, 1, 1, 1)
            GameTooltip:Show()
        end)
        hit:SetScript("OnLeave", GameTooltip_Hide)
        chart.bars[i] = hit
    end

    frame.Streak = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.Streak:SetPoint("TOPLEFT", 12, -202)
    frame.Streak:SetPoint("RIGHT", -12, 0)
    frame.Streak:SetJustifyH("LEFT")

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", 10, -222)
    scroll:SetPoint("BOTTOMRIGHT", -10, 10)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) EarningsWindow:ScrollTo(EarningsWindow.scroll - delta * ROW * 2) end)
    self.scrollFrame = scroll
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 20, 1)
    scroll:SetScrollChild(content)
    self.content = content

    frame.Empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    frame.Empty:SetPoint("TOPLEFT", scroll, "TOPLEFT", 4, -8)
    frame.Empty:SetPoint("RIGHT", scroll, "RIGHT", -4, 0)
    frame.Empty:SetJustifyH("LEFT")
    frame.Empty:SetText(L.EARN_EMPTY)

    frame:SetScript("OnShow", function() EarningsWindow:Refresh() end)
end

local function ClassName(key, class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    return color and ("|c%s%s|r"):format(color.colorStr, key) or key
end

local function ProfitText(copper, full)
    return Util.Paint((copper or 0) < 0 and "red" or "green", Util.Money(copper, full))
end

function EarningsWindow:Range(now)
    local start = Earnings.WeekStart(now)
    if self.range == "week" then return start, nil end
    if self.range == "last" then return start - WEEK, start end
    if self.range == "month" then return start - 3 * WEEK, nil end
    return nil, nil
end

function EarningsWindow:Refresh()
    if not (self.frame and self.frame:IsShown()) then return end
    local full = ns.db.settings.showCopper
    local now = GetServerTime()
    local char = (not self.all) and Earnings.CharKey() or nil
    local from, to = self:Range(now)
    local s = Earnings.Summary(from, to, char)

    for _, tab in ipairs(self.tabs) do
        tab.selected = tab.key == self.range
        tab:Paint()
    end
    self.scope:SetLabel(self.all and L.EARN_SCOPE_ALL or L.EARN_SCOPE_ME)

    self.tiles.profit.Value:SetText(ProfitText(s.profit, full))
    self.tiles.count.Value:SetText(tostring(s.count))
    self.tiles.each.Value:SetText(s.count > 0 and ProfitText(s.profit / s.count, full) or "-")
    self.tiles.gold.Value:SetText(Util.Money(s.gold, full))
    self.frame.Sub:SetText(L.EARN_SUB:format(Util.Money(s.value, full), Util.Money(s.cost, full), s.patron, s.count))

    -- Chart.
    local weeks = Earnings.Weeks(WEEKS, char, now)
    local most = 0
    for _, w in ipairs(weeks) do most = math.max(most, math.abs(w.profit)) end
    for i, hit in ipairs(self.chart.bars) do
        local w = weeks[i]
        hit.week = w
        local h = most > 0 and math.max(1, math.floor(math.abs(w.profit) / most * 46 + 0.5)) or 1
        hit.Bar:SetHeight(h)
        if w.profit < 0 then
            hit.Bar:SetColorTexture(1, 0.32, 0.32, 0.8)
        elseif i == #weeks then
            hit.Bar:SetColorTexture(1, 0.82, 0, 0.9)
        else
            hit.Bar:SetColorTexture(0.35, 0.85, 0.45, w.count > 0 and 0.7 or 0.15)
        end
        hit.Label:SetText(i == #weeks and L.EARN_THIS_WEEK or date("%d/%m", w.start))
    end

    local streak = Earnings.Streak(char, now)
    local best = Earnings.BestWeek(char, now)
    local parts = {}
    if streak > 1 then parts[#parts + 1] = Util.Paint("gold", L.EARN_STREAK:format(streak)) end
    if best and best.count > 0 then
        local isThis = best.start == Earnings.WeekStart(now)
        parts[#parts + 1] = isThis and Util.Paint("gold", L.EARN_BEST_THIS) or L.EARN_BEST:format(Util.Money(best.profit, full), date("%d %b", best.start))
    end
    self.frame.Streak:SetText(table.concat(parts, "  |  "))

    -- Highlights and the orders.
    local index, y = 0, 0
    local function Line(indent, icon, left, right)
        index = index + 1
        local row = self.rows[index]
        if not row then
            row = Row(self.content)
            self.rows[index] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", self.content, "TOPLEFT", 0, -y)
        row:SetPoint("RIGHT", self.content, "RIGHT", 0, 0)
        row.Icon:ClearAllPoints()
        row.Icon:SetPoint("LEFT", indent, 0)
        row.Icon:SetShown(icon ~= nil)
        row.Icon:SetTexture(icon or 134400)
        row.Left:ClearAllPoints()
        row.Left:SetPoint("LEFT", indent + (icon and 20 or 0), 0)
        row.Left:SetPoint("RIGHT", row.Right, "LEFT", -8, 0)
        row.Left:SetText(left)
        row.Right:SetText(right or "")
        row:Show()
        y = y + ROW
    end
    local function Heading(text)
        if y > 0 then y = y + 6 end
        Line(0, nil, Util.Paint("gold", text))
    end

    if s.count > 0 then
        Heading(L.EARN_HIGHLIGHTS)
        if s.best then
            Line(8, s.best.icon, L.EARN_BEST_ORDER:format(s.best.name or "?"), ProfitText(s.best.profit, full))
        end
        local prof = Earnings.Top(s.profs, "profit", 1)[1]
        if prof then
            Line(8, nil, L.EARN_TOP_PROF:format(prof.name, prof.count), ProfitText(prof.profit, full))
        end
        if not char then
            local chars = Earnings.Top(s.chars, "profit", 3)
            if #chars > 1 then
                for _, c in ipairs(chars) do
                    Line(8, nil, L.EARN_TOP_CHAR:format(ClassName(c.name, c.class), c.count), ProfitText(c.profit, full))
                end
            end
        end
        local item = Earnings.Top(s.items, "count", 1)[1]
        if item and item.count > 1 then
            Line(8, item.icon, L.EARN_MOST_FILLED:format(item.name, item.count))
        end
        if s.worst and (s.worst.profit or 0) < 0 then
            Line(8, s.worst.icon, L.EARN_WORST:format(s.worst.name or "?"), ProfitText(s.worst.profit, full))
        end
        local rewards = Earnings.Top(s.rewards, "count", 5)
        if #rewards > 0 then
            Heading(L.EARN_REWARDS)
            for _, r in ipairs(rewards) do Line(8, r.icon, r.name, "x" .. BreakUpLargeNumbers(r.count)) end
        end
        Heading(L.EARN_RECENT)
        for _, e in ipairs(Earnings.Recent(30, char, from, to)) do
            local left = (e.name or "?") .. "  " .. Util.Paint("grey", L.EARN_AGO:format(Util.TimeLeft(now - e.at)))
            if not char then left = left .. "  " .. Util.Paint("grey", (e.char or "?"):match("^[^%-]+") or "?") end
            Line(8, e.icon, left, ProfitText(e.profit, full))
        end
    end
    for i = index + 1, #self.rows do self.rows[i]:Hide() end
    self.content:SetHeight(math.max(1, y))
    self:ScrollTo(self.scroll)
    self.frame.Empty:SetShown(s.count == 0)
    self.frame.Empty:SetText(Earnings.Count() == 0 and L.EARN_EMPTY or L.EARN_EMPTY_RANGE)
end

function EarningsWindow:ScrollTo(offset)
    local most = math.max(0, self.content:GetHeight() - self.scrollFrame:GetHeight())
    self.scroll = math.max(0, math.min(offset or 0, most))
    self.scrollFrame:SetVerticalScroll(self.scroll)
end

function EarningsWindow:Toggle()
    if not self.frame then self:Build() end
    self.frame:SetShown(not self.frame:IsShown())
end
