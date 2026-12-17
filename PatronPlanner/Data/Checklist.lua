-- Patron Planner - the weekly checklist: every character against every task.
--
-- Three rows fill themselves from what each character last saved:
--   orders     patron orders worth doing still waiting (Data/AltOrders.lua)
--   knowledge  weekly knowledge points still to earn (Data/Knowledge.lua)
--   unspent    knowledge points not spent yet
-- Your own rows are ticked by hand, once a week or once a day, and untick
-- themselves at the reset.
--
--   PatronPlannerDB.checklist = {
--     tasks  = { { id, name, daily }, ... }
--     done   = { [id] = { ["Name-Realm"] = untilTime } }
--     hidden = { ["Name-Realm"] = true }      characters left out
--     hideAuto = { [autoId] = true }          automatic rows turned off
--   }

local _, ns = ...
local L, Util = ns.L, ns.Util

local Checklist = {}
ns.Checklist = Checklist

Checklist.AUTO = { "orders", "knowledge", "unspent" }

local function Store()
    if not ns.db then return nil end
    ns.db.checklist = ns.db.checklist or {}
    local s = ns.db.checklist
    s.tasks = s.tasks or {}
    s.done = s.done or {}
    s.hidden = s.hidden or {}
    s.hideAuto = s.hideAuto or {}
    return s
end
Checklist.Store = Store

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetNormalizedRealmName() or "?")
end

-- When a weekly or daily tick runs out.
local function NextReset(daily, now)
    local fn = daily and C_DateAndTime.GetSecondsUntilDailyReset or C_DateAndTime.GetSecondsUntilWeeklyReset
    local ok, left = pcall(fn)
    left = ok and Util.Clean(left)
    if not left then left = daily and 86400 or 7 * 86400 end
    return (now or GetServerTime()) + left
end

-- Every character Patron Planner has seen, this one first:
-- { { key, class, mine }, ... }, hidden ones left out unless `all`.
function Checklist.Characters(all)
    local store = Store()
    local seen, list, me = {}, {}, CharKey()
    local function Add(key, class)
        if not key then return end
        if seen[key] then
            if class and not seen[key].class then seen[key].class = class end
            return
        end
        local row = { key = key, class = class, mine = key == me }
        seen[key] = row
        if all or not (store and store.hidden[key]) or row.mine then list[#list + 1] = row end
    end
    Add(me, select(2, UnitClass("player")))
    local knowledge = ns.db and ns.db.knowledge and ns.db.knowledge.chars or {}
    for key, char in pairs(knowledge) do
        if next(char.profs or {}) then Add(key, char.class) end
    end
    for key, char in pairs(ns.db and ns.db.altOrders or {}) do Add(key, char.class) end
    table.sort(list, function(a, b)
        if a.mine ~= b.mine then return a.mine end
        return a.key < b.key
    end)
    return list
end

-- The rows: automatic ones not turned off, then yours.
-- { { id, name, auto, daily }, ... }
function Checklist.Rows()
    local store = Store()
    local rows = {}
    for _, id in ipairs(Checklist.AUTO) do
        if not (store and store.hideAuto[id]) then
            rows[#rows + 1] = { id = id, name = L["CHECK_AUTO_" .. id:upper()], auto = true }
        end
    end
    for _, task in ipairs(store and store.tasks or {}) do
        rows[#rows + 1] = { id = task.id, name = task.name, daily = task.daily }
    end
    return rows
end

-- An automatic row for one character:
-- { state = "done"|"todo"|"none", text, tip }
local function OrdersCell(key, now)
    local char = ns.db.altOrders and ns.db.altOrders[key]
    if not char then return { state = "none", tip = L.CHECK_NO_ORDERS_DATA } end
    local count, profit, oldest = 0, 0, nil
    for _, saved in pairs(char.professions or {}) do
        if not oldest or (saved.at or now) < oldest then oldest = saved.at end
        for _, order in ipairs(saved.orders or {}) do
            if (order.expires or 0) > now and order.craftable and (order.profit or 0) > 0 then
                count, profit = count + 1, profit + order.profit
            end
        end
    end
    local seen = L.ALTS_SEEN:format(Util.TimeLeft(now - (oldest or now)))
    if count == 0 then return { state = "done", tip = L.CHECK_ORDERS_NONE .. "\n" .. seen } end
    return { state = "todo", text = tostring(count), tip = L.CHECK_ORDERS_TIP:format(count, Util.Money(profit)) .. "\n" .. seen }
end

local function KnowledgeCell(key, now, field)
    local char = ns.db.knowledge and ns.db.knowledge.chars and ns.db.knowledge.chars[key]
    if not (char and next(char.profs or {})) then return { state = "none", tip = L.CHECK_NO_KP_DATA } end
    local newWeek = char.resetAt and now >= char.resetAt
    local total, lines = 0, {}
    for base, saved in pairs(char.profs) do
        local n
        if field == "weekly" then
            n = (newWeek and saved.weeklyTotal or saved.weeklyLeft) or 0
        else
            n = saved.unspent or 0
        end
        n = math.floor(n + 0.5)
        total = total + n
        if n > 0 then
            local info = ns.Knowledge and ns.Knowledge.PROFESSIONS[base]
            lines[#lines + 1] = ((info and info.name) or "?") .. ": " .. n
        end
    end
    table.sort(lines)
    if total == 0 then
        return { state = "done", tip = field == "weekly" and L.CHECK_KP_DONE or L.CHECK_UNSPENT_NONE }
    end
    local head = field == "weekly" and L.CHECK_KP_TIP:format(total) or L.CHECK_UNSPENT_TIP:format(total)
    return { state = "todo", text = tostring(total), tip = head .. "\n" .. table.concat(lines, "\n") }
end

function Checklist.Cell(row, key, now)
    now = now or GetServerTime()
    if row.id == "orders" then return OrdersCell(key, now) end
    if row.id == "knowledge" then return KnowledgeCell(key, now, "weekly") end
    if row.id == "unspent" then return KnowledgeCell(key, now, "unspent") end
    local store = Store()
    local untilTime = store and store.done[row.id] and store.done[row.id][key]
    if untilTime and untilTime > now then return { state = "done", tip = L.CHECK_TICKED } end
    return { state = "todo", tip = row.daily and L.CHECK_TICK_DAILY or L.CHECK_TICK_WEEKLY }
end

-- Ticks or unticks one of your rows for a character.
function Checklist.Toggle(row, key, now)
    if row.auto then return end
    local store = Store()
    now = now or GetServerTime()
    store.done[row.id] = store.done[row.id] or {}
    local untilTime = store.done[row.id][key]
    if untilTime and untilTime > now then
        store.done[row.id][key] = nil
    else
        store.done[row.id][key] = NextReset(row.daily, now)
    end
end

function Checklist.AddTask(name, daily)
    local store = Store()
    name = name and name:match("^%s*(.-)%s*$")
    if not store or not name or name == "" then return nil end
    local id = "t" .. (GetServerTime() % 100000000) .. math.random(100, 999)
    store.tasks[#store.tasks + 1] = { id = id, name = name:sub(1, 40), daily = daily or nil }
    return id
end

function Checklist.RemoveTask(id)
    local store = Store()
    for i, task in ipairs(store.tasks) do
        if task.id == id then
            table.remove(store.tasks, i)
            store.done[id] = nil
            return true
        end
    end
    return false
end

-- Moves one of your rows up (-1) or down (+1).
function Checklist.MoveTask(id, delta)
    local tasks = Store().tasks
    for i, task in ipairs(tasks) do
        if task.id == id then
            local j = i + delta
            if j >= 1 and j <= #tasks then tasks[i], tasks[j] = tasks[j], tasks[i] end
            return
        end
    end
end

function Checklist.HideAuto(id, hide)
    Store().hideAuto[id] = hide and true or nil
end

function Checklist.HideCharacter(key, hide)
    Store().hidden[key] = hide and true or nil
end

-- Anything hidden, to offer "Show hidden".
function Checklist.AnyHidden()
    local store = Store()
    return store and (next(store.hidden) ~= nil or next(store.hideAuto) ~= nil)
end

function Checklist.ShowAll()
    local store = Store()
    wipe(store.hidden)
    wipe(store.hideAuto)
end

-- How many cells still to do for this character (for the minimap line).
function Checklist.Left(key)
    local left = 0
    for _, row in ipairs(Checklist.Rows()) do
        if Checklist.Cell(row, key).state == "todo" then left = left + 1 end
    end
    return left
end
