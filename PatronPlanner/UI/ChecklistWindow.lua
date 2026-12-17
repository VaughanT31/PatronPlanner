-- Patron Planner - the weekly checklist (/pp checklist, the Checklist
-- button in the Alts window, or Alt-click the minimap button): your
-- characters across the top, tasks down the side (Data/Checklist.lua).
--
--  +-- Weekly checklist ------------------------- [x] -+
--  |                      Zed     Alty    Bank        |
--  | Patron orders         3       v       -          |
--  | Weekly knowledge      v       4       v          |
--  | Unspent knowledge     12      v       v          |
--  | Darkmoon dailies      v       .       .          |
--  | [+ Add task] [Show hidden]             < 1/2 >   |
--  +--------------------------------------------------+

local _, ns = ...
local L, Util, Checklist = ns.L, ns.Util, ns.Checklist

local ChecklistWindow = { page = 1, heads = {}, labels = {}, cells = {} }
ns.ChecklistWindow = ChecklistWindow

local LABEL_W, COL_W, ROW_H = 150, 72, 22
local MAX_COLS = 8
local TOP = 36
local TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t"

local function Button(parent, onClick)
    return ns.EarningsWindow.Button(parent, onClick)
end

local function Menu(owner, entries)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            for _, entry in ipairs(entries) do root:CreateButton(entry[1], entry[2]) end
        end)
    elseif entries[#entries] then
        -- No menus on this client: the last entry (remove or hide) runs.
        entries[#entries][2]()
    end
end

local function ShortName(key)
    return key:match("^[^%-]+") or key
end

local function ClassColor(class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then return color.r, color.g, color.b end
    return 0.9, 0.9, 0.9
end

function ChecklistWindow:Build()
    local frame = CreateFrame("Frame", "PatronPlannerChecklist", UIParent, "BackdropTemplate")
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    Util.PixelBorder(frame)
    frame:SetBackdropColor(0.05, 0.05, 0.06, 0.97)
    frame:SetPixelBorderColor(1, 0.82, 0, 0.45)
    frame:SetSize(400, 200)
    frame:SetPoint("CENTER", 0, 80)
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    tinsert(UISpecialFrames, "PatronPlannerChecklist")
    self.frame = frame

    frame.Title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.Title:SetPoint("TOPLEFT", 12, -10)
    frame.Title:SetText(L.CHECK_TITLE)
    frame.Reset = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.Reset:SetPoint("LEFT", frame.Title, "RIGHT", 10, 0)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() frame:Hide() end)

    self.add = Button(frame, function() ChecklistWindow:AskTask() end)
    self.add:SetLabel(L.CHECK_ADD)
    self.add:SetPoint("BOTTOMLEFT", 10, 30)
    self.showAll = Button(frame, function()
        Checklist.ShowAll()
        ChecklistWindow:Refresh()
    end)
    self.showAll:SetLabel(L.CHECK_SHOW_HIDDEN)
    self.showAll:SetPoint("LEFT", self.add, "RIGHT", 6, 0)

    self.next = Button(frame, function()
        ChecklistWindow.page = ChecklistWindow.page + 1
        ChecklistWindow:Refresh()
    end)
    self.next:SetLabel(">")
    self.next:SetPoint("BOTTOMRIGHT", -10, 30)
    self.pageText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.pageText:SetPoint("RIGHT", self.next, "LEFT", -6, 0)
    self.prev = Button(frame, function()
        ChecklistWindow.page = ChecklistWindow.page - 1
        ChecklistWindow:Refresh()
    end)
    self.prev:SetLabel("<")
    self.prev:SetPoint("RIGHT", self.pageText, "LEFT", -6, 0)

    frame.Note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.Note:SetPoint("BOTTOMLEFT", 12, 10)
    frame.Note:SetPoint("BOTTOMRIGHT", -12, 10)
    frame.Note:SetJustifyH("LEFT")
    frame.Note:SetWordWrap(false)
    frame.Note:SetText(L.CHECK_NOTE)

    frame:SetScript("OnShow", function()
        -- This character's knowledge, as it is now.
        if ns.Knowledge and ns.Knowledge.Save then pcall(ns.Knowledge.Save) end
        ChecklistWindow:Refresh()
    end)
end

local function Head(self, i)
    local head = self.heads[i]
    if head then return head end
    head = CreateFrame("Button", nil, self.frame)
    head:SetSize(COL_W, ROW_H)
    head:RegisterForClicks("RightButtonUp")
    head.Text = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    head.Text:SetPoint("CENTER")
    head.Text:SetWidth(COL_W - 4)
    head.Text:SetWordWrap(false)
    head:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:AddLine(b.char.key, ClassColor(b.char.class))
        if not b.char.mine then GameTooltip:AddLine(L.CHECK_HIDE_CHAR_TIP, 0.7, 0.7, 0.7) end
        GameTooltip:Show()
    end)
    head:SetScript("OnLeave", GameTooltip_Hide)
    head:SetScript("OnClick", function(b)
        if b.char.mine then return end
        Menu(b, { { L.CHECK_HIDE_CHAR, function()
            Checklist.HideCharacter(b.char.key, true)
            ChecklistWindow:Refresh()
        end } })
    end)
    self.heads[i] = head
    return head
end

local function Label(self, i)
    local label = self.labels[i]
    if label then return label end
    label = CreateFrame("Button", nil, self.frame)
    label:SetSize(LABEL_W, ROW_H)
    label:RegisterForClicks("RightButtonUp")
    label.Text = label:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label.Text:SetPoint("LEFT", 4, 0)
    label.Text:SetWidth(LABEL_W - 8)
    label.Text:SetJustifyH("LEFT")
    label.Text:SetWordWrap(false)
    label.Stripe = label:CreateTexture(nil, "BACKGROUND")
    label.Stripe:SetColorTexture(1, 1, 1, 0.03)
    label.Stripe:SetPoint("TOPLEFT")
    label.Stripe:SetPoint("BOTTOMLEFT")
    label:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:AddLine(b.row.name, 1, 0.82, 0)
        if b.row.auto then
            GameTooltip:AddLine(L["CHECK_AUTO_" .. b.row.id:upper() .. "_TIP"], 1, 1, 1, true)
        else
            GameTooltip:AddLine(b.row.daily and L.CHECK_DAILY or L.CHECK_WEEKLY, 1, 1, 1)
        end
        GameTooltip:AddLine(L.CHECK_ROW_MENU_TIP, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    label:SetScript("OnLeave", GameTooltip_Hide)
    label:SetScript("OnClick", function(b)
        local row = b.row
        if row.auto then
            Menu(b, { { L.CHECK_HIDE_ROW, function()
                Checklist.HideAuto(row.id, true)
                ChecklistWindow:Refresh()
            end } })
        else
            Menu(b, {
                { L.CHECK_MOVE_UP, function() Checklist.MoveTask(row.id, -1) ChecklistWindow:Refresh() end },
                { L.CHECK_MOVE_DOWN, function() Checklist.MoveTask(row.id, 1) ChecklistWindow:Refresh() end },
                { L.CHECK_REMOVE, function() ChecklistWindow:AskRemove(row) end },
            })
        end
    end)
    self.labels[i] = label
    return label
end

local function Cell(self, i)
    local cell = self.cells[i]
    if cell then return cell end
    cell = CreateFrame("Button", nil, self.frame)
    cell:SetSize(COL_W, ROW_H)
    cell.Hover = cell:CreateTexture(nil, "HIGHLIGHT")
    cell.Hover:SetAllPoints()
    cell.Hover:SetColorTexture(1, 0.82, 0, 0.08)
    cell.Text = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cell.Text:SetPoint("CENTER")
    cell:SetScript("OnEnter", function(b)
        if not b.info then return end
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(ShortName(b.char.key) .. ": " .. b.row.name, ClassColor(b.char.class))
        if b.info.tip then GameTooltip:AddLine(b.info.tip, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    cell:SetScript("OnLeave", GameTooltip_Hide)
    cell:SetScript("OnClick", function(b)
        if b.row.auto then return end
        Checklist.Toggle(b.row, b.char.key)
        ChecklistWindow:Refresh()
        if b:IsMouseOver() then b:GetScript("OnEnter")(b) end
    end)
    self.cells[i] = cell
    return cell
end

function ChecklistWindow:Refresh()
    if not (self.frame and self.frame:IsShown()) then return end
    local now = GetServerTime()
    local chars = Checklist.Characters()
    local rows = Checklist.Rows()
    local pages = math.max(1, math.ceil(#chars / MAX_COLS))
    self.page = math.max(1, math.min(self.page, pages))
    local first = (self.page - 1) * MAX_COLS + 1
    local shown = {}
    for i = first, math.min(#chars, first + MAX_COLS - 1) do shown[#shown + 1] = chars[i] end

    local ok, left = pcall(C_DateAndTime.GetSecondsUntilWeeklyReset)
    left = ok and Util.Clean(left)
    self.frame.Reset:SetText(left and L.CHECK_RESETS:format(Util.TimeLeft(left)) or "")

    local width = math.max(420, LABEL_W + COL_W * #shown + 24)
    local height = TOP + ROW_H * (#rows + 1) + 70
    self.frame:SetSize(width, height)

    for i, char in ipairs(shown) do
        local head = Head(self, i)
        head.char = char
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", 12 + LABEL_W + (i - 1) * COL_W, -TOP)
        head.Text:SetText(ShortName(char.key))
        head.Text:SetTextColor(ClassColor(char.class))
        head:Show()
    end
    for i = #shown + 1, #self.heads do self.heads[i]:Hide() end

    local n = 0
    for r, row in ipairs(rows) do
        local label = Label(self, r)
        label.row = row
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", 12, -(TOP + r * ROW_H))
        label.Stripe:SetWidth(LABEL_W + COL_W * #shown)
        label.Stripe:SetShown(r % 2 == 1)
        local name = row.name
        if row.auto then
            name = name .. " " .. Util.Paint("grey", L.CHECK_AUTO_TAG)
        elseif row.daily then
            name = name .. " " .. Util.Paint("grey", L.CHECK_DAILY_TAG)
        end
        label.Text:SetText(name)
        label:Show()
        for c, char in ipairs(shown) do
            n = n + 1
            local cell = Cell(self, n)
            cell.row, cell.char = row, char
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", 12 + LABEL_W + (c - 1) * COL_W, -(TOP + r * ROW_H))
            local info = Checklist.Cell(row, char.key, now)
            cell.info = info
            if info.state == "done" then
                cell.Text:SetText(TICK)
            elseif info.state == "none" then
                cell.Text:SetText(Util.Paint("grey", "-"))
            elseif row.auto then
                cell.Text:SetText(Util.Paint("amber", info.text or "!"))
            else
                cell.Text:SetText(Util.Paint("grey", "o"))
            end
            cell:Show()
        end
    end
    for i = #rows + 1, #self.labels do self.labels[i]:Hide() end
    for i = n + 1, #self.cells do self.cells[i]:Hide() end

    self.showAll:SetShown(Checklist.AnyHidden() and true or false)
    local paged = pages > 1
    self.prev:SetShown(paged)
    self.next:SetShown(paged)
    self.pageText:SetShown(paged)
    self.pageText:SetText(("%d/%d"):format(self.page, pages))
    self.prev:SetEnabled(self.page > 1)
    self.next:SetEnabled(self.page < pages)
end

local function EditBox(popup)
    return popup and (popup.editBox or popup.EditBox or (popup.GetEditBox and popup:GetEditBox()))
end

local function AddFrom(popup, daily)
    local box = EditBox(popup)
    if box and Checklist.AddTask(box:GetText(), daily) then ChecklistWindow:Refresh() end
end

function ChecklistWindow:AskTask()
    StaticPopupDialogs.PATRONPLANNER_ADD_TASK = StaticPopupDialogs.PATRONPLANNER_ADD_TASK or {
        text = L.CHECK_ADD_ASK,
        button1 = L.CHECK_WEEKLY,
        button2 = CANCEL,
        button3 = L.CHECK_DAILY,
        hasEditBox = true,
        maxLetters = 40,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function(popup) AddFrom(popup, false) end,
        OnAlt = function(popup) AddFrom(popup, true) end,
        EditBoxOnEnterPressed = function(box)
            local popup = box:GetParent()
            AddFrom(popup, false)
            popup:Hide()
        end,
        EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    }
    StaticPopup_Show("PATRONPLANNER_ADD_TASK")
end

function ChecklistWindow:AskRemove(row)
    StaticPopupDialogs.PATRONPLANNER_REMOVE_TASK = StaticPopupDialogs.PATRONPLANNER_REMOVE_TASK or {
        text = L.CHECK_REMOVE_ASK,
        button1 = YES,
        button2 = NO,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function(_, data)
            Checklist.RemoveTask(data)
            ChecklistWindow:Refresh()
        end,
    }
    StaticPopup_Show("PATRONPLANNER_REMOVE_TASK", row.name, nil, row.id)
end

function ChecklistWindow:Toggle()
    if not self.frame then self:Build() end
    self.frame:SetShown(not self.frame:IsShown())
end
